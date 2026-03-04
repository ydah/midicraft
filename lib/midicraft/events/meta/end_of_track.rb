# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class EndOfTrack < MetaEvent
        def initialize(delta_time: 0, absolute_time: 0)
          super(meta_type: 0x2F, data: [], delta_time: delta_time, absolute_time: absolute_time)
        end

        def data
          []
        end

        def to_s
          "#<EndOfTrack t=#{absolute_time}>"
        end
      end
    end
  end
end
