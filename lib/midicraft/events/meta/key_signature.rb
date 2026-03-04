# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class KeySignature < MetaEvent
        attr_accessor :key, :scale

        def initialize(key: 0, scale: :major, delta_time: 0, absolute_time: 0)
          super(meta_type: 0x59, delta_time: delta_time, absolute_time: absolute_time)
          @key = key
          @scale = scale
        end

        def data
          sf = key < 0 ? key + 256 : key
          mi = scale == :minor ? 1 : 0
          [sf, mi]
        end

        def to_s
          "#<KeySignature key=#{key} scale=#{scale} t=#{absolute_time}>"
        end
      end
    end
  end
end
