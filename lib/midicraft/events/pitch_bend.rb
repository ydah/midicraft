# frozen_string_literal: true

module Midicraft
  module Events
    class PitchBend < Event
      attr_accessor :channel, :value

      def initialize(channel:, value: 8192, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = channel
        @value = value
      end

      def to_bytes
        status = 0xE0 | (channel & 0x0F)
        lsb = value & 0x7F
        msb = (value >> 7) & 0x7F
        [status, lsb, msb]
      end

      def to_s
        "#<PitchBend ch=#{channel} val=#{value} t=#{absolute_time}>"
      end
    end
  end
end
