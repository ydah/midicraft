# frozen_string_literal: true

module Midicraft
  class Measure
    attr_reader :numerator, :denominator, :start, :end, :measure_number, :metronome_ticks

    # @param meas_no [Integer]
    # @param start_time [Integer]
    # @param duration [Integer]
    # @param numer [Integer]
    # @param denom [Integer] denominator power (2 means /4)
    # @param met_ticks [Integer]
    def initialize(meas_no, start_time, duration, numer, denom, met_ticks)
      @measure_number = meas_no
      @start = start_time
      @end = start_time + duration - 1
      @numerator = numer
      @denominator = denom
      @metronome_ticks = met_ticks
    end

    def to_s
      time_sig = "#{@numerator}/#{2**@denominator}"
      met = @metronome_ticks.to_f / 24
      "measure #{@measure_number}  #{@start}-#{@end}  #{time_sig}   #{met} qs metronome"
    end

    def contains_event?(event)
      time = if event.respond_to?(:absolute_time)
               event.absolute_time
             elsif event.respond_to?(:start_time)
               event.start_time
             else
               return false
             end
      time >= @start && time <= @end
    end
  end

  class Measures < Array
    attr_reader :max_time, :ppqn

    def initialize(max_time, ppqn)
      super(0)
      @max_time = max_time
      @ppqn = ppqn
    end

    def measure_for_event(event)
      detect { |measure| measure.contains_event?(event) }
    end

    def to_mbt(event)
      measure = measure_for_event(event)
      return nil unless measure

      time = event.respond_to?(:absolute_time) ? event.absolute_time : event.start_time
      beat = (time.to_f - measure.start.to_f) / @ppqn
      beat *= 24 / measure.metronome_ticks
      format("%d:%02d:%03d", measure.measure_number, beat.to_i + 1, (beat - beat.to_i) * @ppqn)
    end
  end
end
