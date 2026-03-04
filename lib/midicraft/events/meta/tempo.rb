# frozen_string_literal: true

module Midicraft
  module Events
    module Meta
      class Tempo < MetaEvent
        MICROSECONDS_PER_MINUTE = 60_000_000

        attr_accessor :mpq

        def initialize(mpq: MICROSECONDS_PER_MINUTE / 120, delta_time: 0, absolute_time: 0)
          super(meta_type: 0x51, delta_time: delta_time, absolute_time: absolute_time)
          @mpq = mpq
        end

        def self.from_bpm(bpm)
          new(mpq: (MICROSECONDS_PER_MINUTE.to_f / bpm).round)
        end

        def bpm
          MICROSECONDS_PER_MINUTE.to_f / mpq
        end

        def bpm=(new_bpm)
          @mpq = (MICROSECONDS_PER_MINUTE.to_f / new_bpm).round
        end

        def data
          [(mpq >> 16) & 0xFF, (mpq >> 8) & 0xFF, mpq & 0xFF]
        end

        def to_s
          "#<Tempo bpm=#{bpm.round(2)} mpq=#{mpq} t=#{absolute_time}>"
        end
      end
    end
  end
end
