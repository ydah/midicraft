# frozen_string_literal: true

module Midicraft
  module Events
    class ProgramChange < Event
      attr_accessor :channel, :program

      def initialize(channel:, program:, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = validate_channel!(channel)
        @program = validate_program!(resolve_program(program))
      end

      def to_bytes
        status = 0xC0 | (channel & 0x0F)
        [status, program]
      end

      def to_s
        "#<ProgramChange ch=#{channel} prog=#{program} t=#{absolute_time}>"
      end

      private

      def validate_channel!(value)
        return value if value.is_a?(Integer) && value.between?(0, 15)

        raise ValidationError, "MIDI channel must be between 0 and 15, got #{value.inspect}"
      end

      def validate_program!(value)
        return value if value.is_a?(Integer) && value.between?(0, 127)

        raise ValidationError, "Program number must be between 0 and 127, got #{value.inspect}"
      end

      def resolve_program(prog)
        case prog
        when Integer
          prog
        when Symbol, String
          Constants::GM.program_number(prog.to_sym)
        else
          raise ArgumentError, "Invalid program: #{prog.inspect}"
        end
      end
    end
  end
end
