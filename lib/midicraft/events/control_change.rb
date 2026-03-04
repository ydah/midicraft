# frozen_string_literal: true

module Midicraft
  module Events
    class ControlChange < Event
      attr_accessor :channel, :number, :value

      def initialize(channel:, number:, value:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = channel
        @number = resolve_cc_number(number)
        @value = value
      end

      def to_bytes
        status = 0xB0 | (channel & 0x0F)
        [status, number, self.value]
      end

      def to_s
        "#<ControlChange ch=#{channel} cc=#{number} val=#{value} t=#{absolute_time}>"
      end

      private

      def resolve_cc_number(num)
        case num
        when Integer
          num
        when Symbol, String
          Constants::CC.number_for(num.to_sym)
        else
          raise ArgumentError, "Invalid CC number: #{num.inspect}"
        end
      end
    end
  end
end
