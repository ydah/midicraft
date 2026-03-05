# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class InstrumentName < MetaEvent
        attr_accessor :text

        def initialize(text: "", delta_time: 0, absolute_time: 0)
          super(meta_type: 0x04, delta_time: delta_time, absolute_time: absolute_time)
          @text = text
        end

        def data
          text.bytes
        end

        def to_s
          "#<InstrumentName #{text.inspect} t=#{absolute_time}>"
        end
      end
    end
  end
end
