# frozen_string_literal: true

module Midicraft
  module IO
    class Writer
      def initialize(sequence, running_status: false, note_off_as_note_on_zero: false, midi_format: nil)
        @sequence = sequence_for_writing(sequence, midi_format)
        @running_status = running_status
        @note_off_as_note_on_zero = note_off_as_note_on_zero
      end

      def write(io_or_path)
        if io_or_path.is_a?(String)
          File.open(io_or_path, "wb") { |f| write_to_io(f) }
        else
          write_to_io(io_or_path)
        end
      end

      private

      def sequence_for_writing(sequence, midi_format)
        return sequence if midi_format.nil? || midi_format == sequence.format

        case midi_format
        when 0
          sequence.to_format0
        when 1
          sequence.to_format1
        else
          converted = sequence.dup
          converted.format = midi_format
          converted
        end
      end

      def write_to_io(io)
        tracks = tracks_for_writing
        write_header(io, tracks)
        tracks.each do |track|
          write_track(io, track)
        end
      end

      def write_header(io, tracks)
        io.write("MThd")
        io.write([6].pack("N"))
        io.write([@sequence.format].pack("n"))
        io.write([tracks.size].pack("n"))
        io.write([@sequence.ppqn].pack("n"))
      end

      def write_track(io, track)
        track_data = build_track_data(track)
        io.write("MTrk")
        io.write([track_data.length].pack("N"))
        io.write(track_data)
      end

      def build_track_data(track)
        events = expand_events(track)
        events.sort_by!(&:absolute_time)
        ensure_end_of_track!(events, track)
        recalc_deltas!(events)

        bytes = []
        running_status = nil
        events.each do |event|
          bytes.concat(encode_vlq(event.delta_time))
          event_bytes, running_status = serialize_event_bytes(event, running_status)
          bytes.concat(event_bytes)
        end
        bytes.pack("C*")
      end

      def expand_events(track)
        expanded = []
        track.events.each do |event|
          case event
          when Events::Note
            expanded << event.to_note_on
            expanded << transform_note_off(event.to_note_off)
          when Events::NoteOff
            expanded << transform_note_off(event)
          when Events::Meta::EndOfTrack
            next
          else
            expanded << event.dup
          end
        end
        expanded
      end

      def ensure_end_of_track!(events, _track)
        max_time = events.map(&:absolute_time).max || 0
        events << Events::Meta::EndOfTrack.new(absolute_time: max_time)
      end

      def tracks_for_writing
        return @sequence.tracks unless @sequence.format == 1

        return [build_tempo_track] if @sequence.tracks.empty?

        tracks = @sequence.tracks.map(&:dup)
        if contains_channel_or_note_events?(tracks.first)
          [build_tempo_track, *tracks]
        else
          ensure_tempo_track_events!(tracks.first)
          tracks
        end
      end

      def contains_channel_or_note_events?(track)
        track.events.any? do |event|
          event.is_a?(Events::Note) || channel_status_byte?(status_byte_for(event))
        end
      end

      def ensure_tempo_track_events!(track)
        has_tempo = track.events.any? { |event| event.is_a?(Events::Meta::Tempo) }
        has_time_signature = track.events.any? { |event| event.is_a?(Events::Meta::TimeSignature) }

        track.add(Events::Meta::Tempo.from_bpm(@sequence.tempo)) unless has_tempo

        return if has_time_signature

        numerator, denominator = @sequence.time_signature
        track.add(Events::Meta::TimeSignature.new(numerator: numerator, denominator: denominator))
      end

      def build_tempo_track
        track = Track.new(@sequence)
        track.add(Events::Meta::Tempo.from_bpm(@sequence.tempo))
        numerator, denominator = @sequence.time_signature
        track.add(Events::Meta::TimeSignature.new(numerator: numerator, denominator: denominator))
        track
      end

      def transform_note_off(event)
        note_off = event.dup
        return note_off unless @note_off_as_note_on_zero

        Events::NoteOn.new(
          channel: note_off.channel,
          pitch: note_off.pitch,
          velocity: 0,
          absolute_time: note_off.absolute_time,
          delta_time: note_off.delta_time
        )
      end

      def serialize_event_bytes(event, running_status)
        bytes = event_bytes(event)
        status = bytes.first
        next_running_status = channel_status_byte?(status) ? status : nil

        if @running_status && channel_status_byte?(status) && running_status == status
          [bytes.drop(1), next_running_status]
        else
          [bytes, next_running_status]
        end
      end

      def event_bytes(event)
        if event.is_a?(Events::Meta::MetaEvent)
          data = event.data
          [0xFF, event.meta_type, *encode_vlq(data.length), *data]
        elsif event.is_a?(Events::SysEx)
          [0xF0, *encode_vlq(event.data.length), *event.data]
        else
          event.to_bytes
        end
      end

      def status_byte_for(event)
        event.to_bytes.first
      end

      def channel_status_byte?(status)
        status.is_a?(Integer) && status.between?(0x80, 0xEF)
      end

      def recalc_deltas!(events)
        prev_abs = 0
        events.each do |event|
          event.delta_time = event.absolute_time - prev_abs
          prev_abs = event.absolute_time
        end
      end

      def encode_vlq(value)
        return [0] if value == 0

        bytes = []
        bytes.unshift(value & 0x7F)
        value >>= 7

        while value > 0
          bytes.unshift((value & 0x7F) | 0x80)
          value >>= 7
        end

        bytes
      end
    end
  end
end
