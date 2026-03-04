# frozen_string_literal: true

module Midicraft
  module Events
    class SysEx < Event
      attr_accessor :data

      def initialize(data:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @data = data
      end

      def to_bytes
        [0xF0, *data, 0xF7]
      end

      def to_s
        "#<SysEx data=#{data.length} bytes t=#{absolute_time}>"
      end
    end
  end
end
