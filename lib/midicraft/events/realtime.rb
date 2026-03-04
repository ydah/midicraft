# frozen_string_literal: true

module Midicraft
  module Events
    class Realtime < Event
      attr_accessor :type

      def initialize(type:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @type = type
      end

      def to_bytes
        [type]
      end

      def to_s
        "#<Realtime type=0x#{type.to_s(16).upcase} t=#{absolute_time}>"
      end
    end
  end
end
