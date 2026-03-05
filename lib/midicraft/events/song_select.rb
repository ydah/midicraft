# frozen_string_literal: true

module Midicraft
  module Events
    class SongSelect < Event
      attr_accessor :song

      def initialize(song: 0, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @song = song
      end

      def to_bytes
        [0xF3, song & 0x7F]
      end

      def to_s
        "#<SongSelect song=#{song} t=#{absolute_time}>"
      end
    end
  end
end
