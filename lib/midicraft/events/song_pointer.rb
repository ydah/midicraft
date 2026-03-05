# frozen_string_literal: true

module Midicraft
  module Events
    class SongPointer < Event
      attr_accessor :pointer

      def initialize(pointer: 0, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @pointer = pointer
      end

      def to_bytes
        [0xF2, pointer & 0x7F, (pointer >> 7) & 0x7F]
      end

      def to_s
        "#<SongPointer pointer=#{pointer} t=#{absolute_time}>"
      end
    end
  end
end
