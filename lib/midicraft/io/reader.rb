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

        num_tracks.times do |i|
          track = read_track(io, sequence)
          sequence.tracks << track
          progress_block&.call(i + 1, num_tracks)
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
          warn_malformed("MThd extra data truncated (expected #{expected} bytes)") if extra.nil? || extra.bytesize < expected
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
        parse_track_events(track_data, track, sequence)
        track
      end

      def parse_track_events(data, track, sequence)
        pos = 0
        absolute_time = 0
        @running_status = nil

        while pos < data.length
          delta, bytes_read = read_vlq(data, pos)
          pos += bytes_read
          absolute_time += delta

          break if pos >= data.length

          event, bytes_consumed = parse_event(data, pos, absolute_time, delta, sequence)
          pos += bytes_consumed

          if event
            track.instance_variable_get(:@events) << event
          end
        end
      end

      def parse_event(data, pos, absolute_time, delta_time, _sequence)
        status_byte = data.getbyte(pos)

        if status_byte == 0xFF
          parse_meta_event(data, pos, absolute_time, delta_time)
        elsif status_byte == 0xF0 || status_byte == 0xF7
          parse_sysex(data, pos, absolute_time, delta_time)
        elsif status_byte >= 0x80
          @running_status = status_byte
          parse_channel_event(data, pos + 1, status_byte, absolute_time, delta_time)
        elsif @running_status
          parse_channel_event(data, pos, @running_status, absolute_time, delta_time)
        else
          raise ParseError, "Unexpected byte 0x#{status_byte.to_s(16).upcase} at position #{pos}"
        end
      end

      def parse_channel_event(data, pos, status, absolute_time, delta_time)
        type = status & 0xF0
        channel = status & 0x0F

        case type
        when 0x90
          pitch = data.getbyte(pos)
          velocity = data.getbyte(pos + 1)
          event = if velocity == 0
                    Events::NoteOff.new(channel: channel, pitch: pitch, velocity: 0,
                                        absolute_time: absolute_time, delta_time: delta_time)
                  else
                    Events::NoteOn.new(channel: channel, pitch: pitch, velocity: velocity,
                                       absolute_time: absolute_time, delta_time: delta_time)
                  end
          consumed = (status == data.getbyte(pos - 1) && status >= 0x80) ? 2 : 3
          consumed = pos_consumed(data, pos, status)
          [event, consumed]
        when 0x80
          pitch = data.getbyte(pos)
          velocity = data.getbyte(pos + 1)
          event = Events::NoteOff.new(channel: channel, pitch: pitch, velocity: velocity,
                                      absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed(data, pos, status)]
        when 0xA0
          pitch = data.getbyte(pos)
          pressure = data.getbyte(pos + 1)
          event = Events::KeyPressure.new(channel: channel, pitch: pitch, pressure: pressure,
                                          absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed(data, pos, status)]
        when 0xB0
          number = data.getbyte(pos)
          value = data.getbyte(pos + 1)
          event = Events::ControlChange.new(channel: channel, number: number, value: value,
                                            absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed(data, pos, status)]
        when 0xC0
          program = data.getbyte(pos)
          event = Events::ProgramChange.new(channel: channel, program: program,
                                            absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed_single(data, pos, status)]
        when 0xD0
          pressure = data.getbyte(pos)
          event = Events::ChannelPressure.new(channel: channel, pressure: pressure,
                                              absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed_single(data, pos, status)]
        when 0xE0
          lsb = data.getbyte(pos)
          msb = data.getbyte(pos + 1)
          value = (msb << 7) | lsb
          event = Events::PitchBend.new(channel: channel, value: value,
                                        absolute_time: absolute_time, delta_time: delta_time)
          [event, pos_consumed(data, pos, status)]
        else
          raise ParseError, "Unknown channel event type: 0x#{type.to_s(16).upcase}"
        end
      end

      def pos_consumed(data, pos, status)
        if pos >= 1 && data.getbyte(pos - 1) == status
          3
        else
          2
        end
      end

      def pos_consumed_single(data, pos, status)
        if pos >= 1 && data.getbyte(pos - 1) == status
          2
        else
          1
        end
      end

      def parse_meta_event(data, pos, absolute_time, delta_time)
        meta_type = data.getbyte(pos + 1)
        length, vlq_bytes = read_vlq(data, pos + 2)
        meta_data_start = pos + 2 + vlq_bytes
        meta_data = data.byteslice(meta_data_start, length)&.bytes || []

        event = build_meta_event(meta_type, meta_data, absolute_time, delta_time)
        [event, 2 + vlq_bytes + length]
      end

      def build_meta_event(meta_type, meta_data, absolute_time, delta_time)
        case meta_type
        when 0x00
          Events::Meta::MetaEvent.new(meta_type: meta_type, data: meta_data,
                                      absolute_time: absolute_time, delta_time: delta_time)
        when 0x01
          Events::Meta::Text.new(text: meta_data.pack("C*"),
                                 absolute_time: absolute_time, delta_time: delta_time)
        when 0x02
          Events::Meta::MetaEvent.new(meta_type: meta_type, data: meta_data,
                                      absolute_time: absolute_time, delta_time: delta_time)
        when 0x03
          Events::Meta::TrackName.new(text: meta_data.pack("C*"),
                                      absolute_time: absolute_time, delta_time: delta_time)
        when 0x04
          Events::Meta::MetaEvent.new(meta_type: meta_type, data: meta_data,
                                      absolute_time: absolute_time, delta_time: delta_time)
        when 0x05
          Events::Meta::Lyric.new(text: meta_data.pack("C*"),
                                  absolute_time: absolute_time, delta_time: delta_time)
        when 0x06
          Events::Meta::Marker.new(text: meta_data.pack("C*"),
                                   absolute_time: absolute_time, delta_time: delta_time)
        when 0x07
          Events::Meta::CuePoint.new(text: meta_data.pack("C*"),
                                     absolute_time: absolute_time, delta_time: delta_time)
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
          Events::Meta::KeySignature.new(key: key, scale: scale,
                                         absolute_time: absolute_time, delta_time: delta_time)
        else
          Events::Meta::MetaEvent.new(meta_type: meta_type, data: meta_data,
                                      absolute_time: absolute_time, delta_time: delta_time)
        end
      end

      def parse_sysex(data, pos, absolute_time, delta_time)
        length, vlq_bytes = read_vlq(data, pos + 1)
        sysex_data = data.byteslice(pos + 1 + vlq_bytes, length)&.bytes || []
        event = Events::SysEx.new(data: sysex_data, absolute_time: absolute_time, delta_time: delta_time)
        [event, 1 + vlq_bytes + length]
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
