# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class TimeSignature < MetaEvent
        attr_accessor :numerator, :denominator, :clocks_per_click, :thirty_seconds_per_quarter

        def initialize(
          numerator: 4,
          denominator: 4,
          clocks_per_click: 24,
          thirty_seconds_per_quarter: 8,
          delta_time: 0,
          absolute_time: 0
        )
          super(meta_type: 0x58, delta_time: delta_time, absolute_time: absolute_time)
          @numerator = numerator
          @denominator = denominator
          @clocks_per_click = clocks_per_click
          @thirty_seconds_per_quarter = thirty_seconds_per_quarter
        end

        def denominator_power
          Math.log2(denominator).to_i
        end

        def data
          [numerator, denominator_power, clocks_per_click, thirty_seconds_per_quarter]
        end

        def to_s
          "#<TimeSignature #{numerator}/#{denominator} t=#{absolute_time}>"
        end
      end
    end
  end
end
