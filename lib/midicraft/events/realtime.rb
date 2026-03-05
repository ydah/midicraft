# frozen_string_literal: true

module Midicraft
  module Events
    class Realtime < Event
      attr_accessor :type

      def initialize(type:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @type = type
      end

      def to_bytes
        [type]
      end

      def to_s
        "#<Realtime type=0x#{type.to_s(16).upcase} t=#{absolute_time}>"
      end
    end

    class Clock < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xF8, delta_time: delta_time, absolute_time: absolute_time)
      end
    end

    class Start < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xFA, delta_time: delta_time, absolute_time: absolute_time)
      end
    end

    class Continue < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xFB, delta_time: delta_time, absolute_time: absolute_time)
      end
    end

    class Stop < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xFC, delta_time: delta_time, absolute_time: absolute_time)
      end
    end

    class ActiveSense < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xFE, delta_time: delta_time, absolute_time: absolute_time)
      end
    end

    class SystemReset < Realtime
      def initialize(delta_time: 0, absolute_time: 0)
        super(type: 0xFF, delta_time: delta_time, absolute_time: absolute_time)
      end
    end
  end
end
