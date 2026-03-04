# frozen_string_literal: true

module Midicraft
  module DSL
    class SequenceBuilder
      def initialize(sequence)
        @sequence = sequence
      end

      def track(name = nil, instrument: nil, channel: nil, &block)
        track = @sequence.add_track(name: name)
        track.channel = channel
        track.instrument = instrument if instrument

        if block
          builder = TrackBuilder.new(track, ppqn: @sequence.ppqn)
          builder.instance_eval(&block)
        end

        track
      end
    end
  end
end
