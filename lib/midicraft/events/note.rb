# frozen_string_literal: true

module Midicraft
  module Events
    class Note
      attr_accessor :pitch, :velocity, :channel, :duration, :start_time

      def initialize(pitch, velocity: 100, channel: 0, duration: 480, start_time: 0)
        @pitch = resolve_pitch(pitch)
        @velocity = velocity
        @channel = channel
        @duration = duration
        @start_time = start_time
      end

      def name
        NoteUtil.number_to_name(pitch)
      end

      def octave
        (pitch / 12) - 1
      end

      def transpose(semitones)
        dup.tap { |n| n.transpose!(semitones) }
      end

      def transpose!(semitones)
        new_pitch = pitch + semitones
        NoteUtil.validate_midi_number!(new_pitch)
        @pitch = new_pitch
        self
      end

      def end_time
        start_time + duration
      end

      def to_note_on
        NoteOn.new(
          channel: channel,
          pitch: pitch,
          velocity: velocity,
          absolute_time: start_time
        )
      end

      def to_note_off
        NoteOff.new(
          channel: channel,
          pitch: pitch,
          velocity: 0,
          absolute_time: end_time
        )
      end

      def to_s
        "#<Note #{name}(#{pitch}) ch=#{channel} vel=#{velocity} dur=#{duration} t=#{start_time}>"
      end

      def dup
        self.class.new(
          pitch,
          velocity: velocity,
          channel: channel,
          duration: duration,
          start_time: start_time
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
