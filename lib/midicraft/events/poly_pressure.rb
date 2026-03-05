# frozen_string_literal: true

module Midicraft
  module Events
    class PolyPressure < KeyPressure
      def initialize(channel:, pitch:, pressure:, delta_time: 0, absolute_time: 0)
        super(
          channel: channel,
          pitch: pitch,
          pressure: pressure,
          delta_time: delta_time,
          absolute_time: absolute_time
        )
      end
    end
  end
end
