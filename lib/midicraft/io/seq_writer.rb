# frozen_string_literal: true

module Midicraft
  module IO
    # Sequence writer with optional progress callback compatible with midilib.
    class SeqWriter
      def initialize(sequence, midi_format = nil, running_status: false, note_off_as_note_on_zero: false, &block)
        @sequence = sequence
        @midi_format = midi_format
        @running_status = running_status
        @note_off_as_note_on_zero = note_off_as_note_on_zero
        @update_block = block
      end

      def write(io_or_path)
        if io_or_path.is_a?(String)
          File.open(io_or_path, "wb") { |io| write_to(io) }
        else
          write_to(io_or_path)
        end
      end

      def write_to(io)
        tracks = tracks_for_callback
        @update_block&.call(nil, tracks.length, 0)

        Writer.new(
          @sequence,
          running_status: @running_status,
          note_off_as_note_on_zero: @note_off_as_note_on_zero,
          midi_format: @midi_format
        ).send(:write_to_io, io)

        tracks.each_with_index do |track, index|
          @update_block&.call(track, tracks.length, index + 1)
        end
      end

      private

      def tracks_for_callback
        sequence = case @midi_format
                   when 0 then @sequence.to_format0
                   when 1 then @sequence.to_format1
                   else @sequence
                   end
        sequence.tracks
      end
    end
  end
end
