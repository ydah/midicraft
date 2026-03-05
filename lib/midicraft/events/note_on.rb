# frozen_string_literal: true

module Midicraft
  module Events
    class NoteOn < Event
      attr_accessor :channel, :pitch, :velocity, :off

      def initialize(channel:, pitch:, velocity: 100, delta_time: 0, absolute_time: 0)
        super(delta_time: delta_time, absolute_time: absolute_time)
        @channel = channel
        @pitch = resolve_pitch(pitch)
        @velocity = velocity
      end

      def to_bytes
        status = 0x90 | (channel & 0x0F)
        [status, pitch, velocity]
      end

      def to_s
        name = NoteUtil.number_to_name(pitch)
        "#<NoteOn ch=#{channel} #{name}(#{pitch}) vel=#{velocity} t=#{absolute_time}>"
      end

      def dup
        self.class.new(
          channel: channel,
          pitch: pitch,
          velocity: velocity,
          delta_time: delta_time,
          absolute_time: absolute_time
        )
      end

      private

      def resolve_pitch(value)
        case value
        when Integer
          NoteUtil.validate_midi_number!(value)
          value
        when String, Symbol
          NoteUtil.name_to_number(value)
        else
          raise InvalidNoteError, "Invalid pitch: #{value.inspect}"
        end
      end
    end
  end
end
