# frozen_string_literal: true

module Midicraft
  module DSL
    class TrackBuilder
      def initialize(track, ppqn:)
        @track = track
        @ppqn = ppqn
        @cursor = 0
        @default_velocity = 100
      end

      def note(pitch, velocity: nil, duration: :quarter)
        vel = velocity || @default_velocity
        dur = Duration.resolve(duration, @ppqn)
        n = Events::Note.new(pitch, velocity: vel, channel: @track.channel || 0,
                                    duration: dur, start_time: @cursor)
        @track.add(n)
        @cursor += dur
      end

      def chord(pitches, velocity: nil, duration: :quarter)
        vel = velocity || @default_velocity
        dur = Duration.resolve(duration, @ppqn)
        pitches.each do |pitch|
          n = Events::Note.new(pitch, velocity: vel, channel: @track.channel || 0,
                                      duration: dur, start_time: @cursor)
          @track.add(n)
        end
        @cursor += dur
      end

      def rest(duration)
        @cursor += Duration.resolve(duration, @ppqn)
      end

      def control(name, value)
        cc = Events::ControlChange.new(
          channel: @track.channel || 0,
          number: name,
          value: value,
          absolute_time: @cursor
        )
        @track.add(cc)
      end

      def pitch_bend(value)
        pb = Events::PitchBend.new(
          channel: @track.channel || 0,
          value: value,
          absolute_time: @cursor
        )
        @track.add(pb)
      end

      def program(name_or_number)
        pc = Events::ProgramChange.new(
          channel: @track.channel || 0,
          program: name_or_number,
          absolute_time: @cursor
        )
        @track.add(pc)
      end

      def repeat(times, &block)
        times.times do
          instance_eval(&block)
        end
      end

      def at_tick(tick, &block)
        saved = @cursor
        @cursor = tick
        instance_eval(&block)
        @cursor = saved
      end

      def at_bar(bar, beat: 1, &block)
        ts = find_time_signature
        numerator = ts ? ts[0] : 4
        denominator = ts ? ts[1] : 4
        beats_per_bar = numerator * (4.0 / denominator)
        ticks_per_beat = @ppqn * (4.0 / denominator)
        tick = ((bar - 1) * beats_per_bar * @ppqn * (4.0 / denominator) / (4.0 / denominator)).to_i
        tick = ((bar - 1) * numerator + (beat - 1)) * ticks_per_beat
        at_tick(tick.to_i, &block)
      end

      def velocity(v, &block)
        saved = @default_velocity
        @default_velocity = v
        instance_eval(&block)
        @default_velocity = saved
      end

      private

      def find_time_signature
        @track.sequence&.time_signature
      end
    end
  end
end
