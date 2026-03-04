# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class MetaEvent < Event
        attr_accessor :meta_type, :data

        def initialize(meta_type:, data: [], delta_time: 0, absolute_time: 0)
          super(delta_time: delta_time, absolute_time: absolute_time)
          @meta_type = meta_type
          @data = data
        end

        def to_bytes
          [0xFF, meta_type, data.length, *data]
        end

        def to_s
          "#<MetaEvent type=0x#{meta_type.to_s(16).upcase} data=#{data.length} bytes t=#{absolute_time}>"
        end
      end
    end
  end
end
