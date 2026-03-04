# frozen_string_literal: true

module Midicraft
  module Events
    class KeyPressure < Event
      attr_accessor :channel, :pitch, :pressure

      def initialize(channel:, pitch:, pressure:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = channel
        @pitch = pitch
        @pressure = pressure
      end

      def to_bytes
        status = 0xA0 | (channel & 0x0F)
        [status, pitch, pressure]
      end

      def to_s
        "#<KeyPressure ch=#{channel} pitch=#{pitch} pressure=#{pressure} t=#{absolute_time}>"
      end
    end
  end
end
