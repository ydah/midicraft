# frozen_string_literal: true

module Midicraft
  module Events
    class ChannelPressure < Event
      attr_accessor :channel, :pressure

      def initialize(channel:, pressure:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = channel
        @pressure = pressure
      end

      def to_bytes
        status = 0xD0 | (channel & 0x0F)
        [status, pressure]
      end

      def to_s
        "#<ChannelPressure ch=#{channel} pressure=#{pressure} t=#{absolute_time}>"
      end
    end
  end
end
