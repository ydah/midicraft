# frozen_string_literal: true

module Midicraft
  module IO
    class Writer
      def initialize(sequence)
        @sequence = sequence
      end

      def write(io_or_path)
        if io_or_path.is_a?(String)
          File.open(io_or_path, "wb") { |f| write_to_io(f) }
        else
          write_to_io(io_or_path)
        end
      end

      private

      def write_to_io(io)
        write_header(io)
        @sequence.tracks.each do |track|
          write_track(io, track)
        end
      end

      def write_header(io)
        io.write("MThd")
        io.write([6].pack("N"))
        io.write([@sequence.format].pack("n"))
        io.write([@sequence.tracks.size].pack("n"))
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
        events.each do |event|
          bytes.concat(encode_vlq(event.delta_time))
          bytes.concat(event.to_bytes)
        end
        bytes.pack("C*")
      end

      def expand_events(track)
        expanded = []
        track.events.each do |event|
          case event
          when Events::Note
            expanded << event.to_note_on
            expanded << event.to_note_off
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
