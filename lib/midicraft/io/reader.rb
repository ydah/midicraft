# frozen_string_literal: true

module Midicraft
  module IO
    class Reader
      def initialize
        @running_status = nil
      end

      def read(io_or_path, &progress_block)
        io = resolve_io(io_or_path)
        begin
          read_from_io(io, &progress_block)
        ensure
          io.close if io_or_path.is_a?(String)
        end
      end

      private

      def resolve_io(io_or_path)
        if io_or_path.is_a?(String)
          File.open(io_or_path, "rb")
        else
          io_or_path
        end
      end

      def read_from_io(io, &progress_block)
        format, num_tracks, ppqn = read_header(io)
        sequence = Sequence.new(format: format, ppqn: ppqn)

        num_tracks.times do |index|
          track = read_track(io, sequence)
          sequence.tracks << track
          progress_block&.call(index + 1, num_tracks)
        end

        sequence
      end

      def read_header(io)
        chunk_id = io.read(4)
        raise ParseError, "Not a MIDI file: missing MThd header" unless chunk_id == "MThd"

        chunk_size = read_uint32(io)
        raise ParseError, "Invalid MThd chunk size: #{chunk_size}" unless chunk_size >= 6
        warn_malformed("Non-standard MThd chunk size: #{chunk_size}") if chunk_size != 6

        format = read_uint16(io)
        num_tracks = read_uint16(io)
        division = read_uint16(io)

        if (division & 0x8000) != 0
          raise ParseError, "SMPTE time division is not supported"
        end

        if chunk_size > 6
          extra = io.read(chunk_size - 6)
          expected = chunk_size - 6
          if extra.nil? || extra.bytesize < expected
            warn_malformed("MThd extra data truncated (expected #{expected} bytes)")
          end
        end

        [format, num_tracks, division]
      end

      def read_track(io, sequence)
        chunk_id = io.read(4)
        raise ParseError, "Expected MTrk chunk, got #{chunk_id.inspect}" unless chunk_id == "MTrk"

        chunk_size = read_uint32(io)
        track_data = io.read(chunk_size) || "".b
        if track_data.length < chunk_size
          warn_malformed("Track chunk shorter than declared size (declared=#{chunk_size}, actual=#{track_data.length})")
        end

        track = Track.new(sequence)
        parse_track_events(track_data, track)
        track
      end

      def parse_track_events(data, track)
        pos = 0
        absolute_time = 0
        @running_status = nil
        pending_notes = Hash.new { |hash, key| hash[key] = [] }

        while pos < data.length
          delta, delta_bytes = read_vlq(data, pos)
          pos += delta_bytes
          absolute_time += delta
          break if pos >= data.length

          event, bytes_consumed = parse_event(data, pos, absolute_time, delta)
          pos += bytes_consumed
          next unless event

          link_note_events!(event, pending_notes)
          mark_channel_usage!(track, event)
          track.instance_variable_get(:@events) << event
        end

        close_pending_notes!(track, pending_notes, absolute_time)
        track.ensure_track_end_meta_event
      end

      def parse_event(data, pos, absolute_time, delta_time)
        status_byte = data.getbyte(pos)

        if status_byte == 0xFF
          @running_status = nil
          parse_meta_event(data, pos, absolute_time, delta_time)
        elsif status_byte == 0xF0 || status_byte == 0xF7
          @running_status = nil
          parse_sysex(data, pos, absolute_time, delta_time)
        elsif realtime_status?(status_byte)
          parse_realtime(data, pos, absolute_time, delta_time)
        elsif system_common_status?(status_byte)
          @running_status = nil
          parse_system_common(data, pos, status_byte, absolute_time, delta_time)
        elsif status_byte >= 0x80
          @running_status = status_byte
          parse_channel_event(data, pos + 1, status_byte, absolute_time, delta_time, running_status: false)
        elsif @running_status
          parse_channel_event(data, pos, @running_status, absolute_time, delta_time, running_status: true)
        else
          raise ParseError, "Unexpected byte 0x#{status_byte.to_s(16).upcase} at position #{pos}"
        end
      end

      def parse_channel_event(data, pos, status, absolute_time, delta_time, running_status:)
        type = status & 0xF0
        channel = status & 0x0F

        case type
        when 0x90
          pitch = read_data_byte(data, pos, "note pitch")
          velocity = read_data_byte(data, pos + 1, "note velocity")
          event = if velocity == 0
                    Events::NoteOff.new(
                      channel: channel,
                      pitch: pitch,
                      velocity: 0,
                      absolute_time: absolute_time,
                      delta_time: delta_time
                    )
                  else
                    Events::NoteOn.new(
                      channel: channel,
                      pitch: pitch,
                      velocity: velocity,
                      absolute_time: absolute_time,
                      delta_time: delta_time
                    )
                  end
          [event, data_bytes_consumed(2, running_status)]
        when 0x80
          pitch = read_data_byte(data, pos, "note pitch")
          velocity = read_data_byte(data, pos + 1, "note velocity")
          event = Events::NoteOff.new(
            channel: channel,
            pitch: pitch,
            velocity: velocity,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(2, running_status)]
        when 0xA0
          pitch = read_data_byte(data, pos, "poly pressure pitch")
          pressure = read_data_byte(data, pos + 1, "poly pressure value")
          event = Events::PolyPressure.new(
            channel: channel,
            pitch: pitch,
            pressure: pressure,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(2, running_status)]
        when 0xB0
          number = read_data_byte(data, pos, "control change number")
          value = read_data_byte(data, pos + 1, "control change value")
          event = Events::ControlChange.new(
            channel: channel,
            number: number,
            value: value,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(2, running_status)]
        when 0xC0
          program = read_data_byte(data, pos, "program change")
          event = Events::ProgramChange.new(
            channel: channel,
            program: program,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(1, running_status)]
        when 0xD0
          pressure = read_data_byte(data, pos, "channel pressure")
          event = Events::ChannelPressure.new(
            channel: channel,
            pressure: pressure,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(1, running_status)]
        when 0xE0
          lsb = read_data_byte(data, pos, "pitch bend LSB")
          msb = read_data_byte(data, pos + 1, "pitch bend MSB")
          value = (msb << 7) | lsb
          event = Events::PitchBend.new(
            channel: channel,
            value: value,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
          [event, data_bytes_consumed(2, running_status)]
        else
          raise ParseError, "Unknown channel event type: 0x#{type.to_s(16).upcase}"
        end
      end

      def parse_system_common(data, pos, status, absolute_time, delta_time)
        case status
        when 0xF2
          lsb = read_data_byte(data, pos + 1, "song pointer LSB")
          msb = read_data_byte(data, pos + 2, "song pointer MSB")
          pointer = (msb << 7) | lsb
          event = Events::SongPointer.new(pointer: pointer, absolute_time: absolute_time, delta_time: delta_time)
          [event, 3]
        when 0xF3
          song = read_data_byte(data, pos + 1, "song select")
          event = Events::SongSelect.new(song: song, absolute_time: absolute_time, delta_time: delta_time)
          [event, 2]
        when 0xF6
          event = Events::TuneRequest.new(absolute_time: absolute_time, delta_time: delta_time)
          [event, 1]
        else
          raise ParseError, "Unsupported system common status: 0x#{status.to_s(16).upcase}"
        end
      end

      def parse_realtime(data, pos, absolute_time, delta_time)
        status = data.getbyte(pos)
        event = case status
                when 0xF8 then Events::Clock.new(absolute_time: absolute_time, delta_time: delta_time)
                when 0xFA then Events::Start.new(absolute_time: absolute_time, delta_time: delta_time)
                when 0xFB then Events::Continue.new(absolute_time: absolute_time, delta_time: delta_time)
                when 0xFC then Events::Stop.new(absolute_time: absolute_time, delta_time: delta_time)
                when 0xFE then Events::ActiveSense.new(absolute_time: absolute_time, delta_time: delta_time)
                else
                  Events::Realtime.new(type: status, absolute_time: absolute_time, delta_time: delta_time)
                end
        [event, 1]
      end

      def parse_meta_event(data, pos, absolute_time, delta_time)
        meta_type = read_data_byte(data, pos + 1, "meta type")
        length, vlq_bytes = read_vlq(data, pos + 2)
        meta_data_start = pos + 2 + vlq_bytes
        meta_data = data.byteslice(meta_data_start, length)&.bytes || []

        event = build_meta_event(meta_type, meta_data, absolute_time, delta_time)
        [event, 2 + vlq_bytes + length]
      end

      def build_meta_event(meta_type, meta_data, absolute_time, delta_time)
        case meta_type
        when 0x01
          Events::Meta::Text.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x03
          Events::Meta::TrackName.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x04
          Events::Meta::InstrumentName.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x05
          Events::Meta::Lyric.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x06
          Events::Meta::Marker.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x07
          Events::Meta::CuePoint.new(text: meta_data.pack("C*"), absolute_time: absolute_time, delta_time: delta_time)
        when 0x2F
          Events::Meta::EndOfTrack.new(absolute_time: absolute_time, delta_time: delta_time)
        when 0x51
          mpq = (meta_data[0] << 16) | (meta_data[1] << 8) | meta_data[2]
          Events::Meta::Tempo.new(mpq: mpq, absolute_time: absolute_time, delta_time: delta_time)
        when 0x58
          denominator = 2**meta_data[1]
          Events::Meta::TimeSignature.new(
            numerator: meta_data[0],
            denominator: denominator,
            clocks_per_click: meta_data[2] || 24,
            thirty_seconds_per_quarter: meta_data[3] || 8,
            absolute_time: absolute_time,
            delta_time: delta_time
          )
        when 0x59
          key = meta_data[0] > 127 ? meta_data[0] - 256 : meta_data[0]
          scale = meta_data[1] == 1 ? :minor : :major
          Events::Meta::KeySignature.new(key: key, scale: scale, absolute_time: absolute_time, delta_time: delta_time)
        else
          Events::Meta::MetaEvent.new(meta_type: meta_type, data: meta_data, absolute_time: absolute_time, delta_time: delta_time)
        end
      end

      def parse_sysex(data, pos, absolute_time, delta_time)
        length, vlq_bytes = read_vlq(data, pos + 1)
        sysex_data = data.byteslice(pos + 1 + vlq_bytes, length)&.bytes || []
        event = Events::SysEx.new(data: sysex_data, absolute_time: absolute_time, delta_time: delta_time)
        [event, 1 + vlq_bytes + length]
      end

      def close_pending_notes!(track, pending_notes, absolute_time)
        pending_notes.each_value do |note_ons|
          note_ons.each do |note_on|
            note_off = Events::NoteOff.new(
              channel: note_on.channel,
              pitch: note_on.pitch,
              velocity: 64,
              absolute_time: absolute_time,
              delta_time: 0
            )
            note_on.off = note_off
            note_off.on = note_on
            track.instance_variable_get(:@events) << note_off
          end
        end
      end

      def mark_channel_usage!(track, event)
        return unless event.respond_to?(:channel)

        track.channels_used |= (1 << event.channel)
      end

      def link_note_events!(event, pending_notes)
        case event
        when Events::NoteOn
          pending_notes[[event.channel, event.pitch]] << event
        when Events::NoteOff
          queue = pending_notes[[event.channel, event.pitch]]
          note_on = queue.shift
          return unless note_on

          note_on.off = event
          event.on = note_on
        end
      end

      def realtime_status?(status)
        status && status >= 0xF8 && status <= 0xFE
      end

      def system_common_status?(status)
        [0xF2, 0xF3, 0xF6].include?(status)
      end

      def data_bytes_consumed(num_data_bytes, running_status)
        num_data_bytes + (running_status ? 0 : 1)
      end

      def read_data_byte(data, pos, label)
        byte = data.getbyte(pos)
        raise ParseError, "Unexpected end of data while reading #{label}" if byte.nil?

        byte
      end

      def read_vlq(data, pos)
        value = 0
        bytes_read = 0

        loop do
          raise ParseError, "Unexpected end of data while reading VLQ" if pos >= data.length

          byte = data.getbyte(pos)
          value = (value << 7) | (byte & 0x7F)
          pos += 1
          bytes_read += 1

          break unless (byte & 0x80) != 0
        end

        [value, bytes_read]
      end

      def read_uint32(io)
        data = io.read(4)
        raise ParseError, "Unexpected end of file" unless data&.length == 4

        data.unpack1("N")
      end

      def read_uint16(io)
        data = io.read(2)
        raise ParseError, "Unexpected end of file" unless data&.length == 2

        data.unpack1("n")
      end

      def warn_malformed(message)
        warn("[midicraft] #{message}")
      end
    end
  end
end
