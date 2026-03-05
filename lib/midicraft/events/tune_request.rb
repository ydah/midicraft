# frozen_string_literal: true

module Midicraft
  module Events
    class TuneRequest < Event
      def initialize(delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
      end

      def to_bytes
        [0xF6]
      end

      def to_s
        "#<TuneRequest t=#{absolute_time}>"
      end
    end
  end
end
