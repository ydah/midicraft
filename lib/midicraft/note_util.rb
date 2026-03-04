# frozen_string_literal: true

module Midicraft
  module NoteUtil
    NOTE_NAMES = %w[C C# D D# E F F# G G# A A# B].freeze
    FLAT_NOTE_NAMES = %w[C Db D Eb E F Gb G Ab A Bb B].freeze

    NAME_TO_SEMITONE = {
      "C" => 0, "D" => 2, "E" => 4, "F" => 5, "G" => 7, "A" => 9, "B" => 11
    }.freeze

    ACCIDENTAL_OFFSET = {
      "" => 0, "#" => 1, "##" => 2, "b" => -1, "bb" => -2
    }.freeze

    NOTE_PATTERN = /\A([A-Ga-g])(##?|bb?)?\s*(-1|[0-9])\z/

    A4_MIDI_NUMBER = 69
    A4_FREQUENCY = 440.0
    MIDI_NOTE_MIN = 0
    MIDI_NOTE_MAX = 127

    module_function

    def name_to_number(name)
      name = name.to_s
      match = NOTE_PATTERN.match(name)
      raise InvalidNoteError, "Invalid note name: #{name.inspect}" unless match

      letter = match[1].upcase
      accidental = match[2] || ""
      octave = match[3].to_i

      if octave == -1 && (letter != "C" || accidental != "")
        raise InvalidNoteError, "Invalid note name: #{name.inspect}"
      end

      semitone = NAME_TO_SEMITONE.fetch(letter)
      offset = ACCIDENTAL_OFFSET.fetch(accidental) do
        raise InvalidNoteError, "Invalid accidental: #{accidental.inspect}"
      end

      number = (octave + 1) * 12 + semitone + offset

      unless number.between?(MIDI_NOTE_MIN, MIDI_NOTE_MAX)
        raise InvalidNoteError, "Note #{name} is out of MIDI range (#{MIDI_NOTE_MIN}-#{MIDI_NOTE_MAX})"
      end

      number
    end

    def number_to_name(number, flat: false)
      validate_midi_number!(number)
      names = flat ? FLAT_NOTE_NAMES : NOTE_NAMES
      octave = (number / 12) - 1
      note_index = number % 12
      "#{names[note_index]}#{octave}"
    end

    def frequency(note)
      number = note.is_a?(Integer) ? note : name_to_number(note)
      validate_midi_number!(number)
      A4_FREQUENCY * (2.0**((number - A4_MIDI_NUMBER) / 12.0))
    end

    def from_frequency(hz)
      raise InvalidNoteError, "Frequency must be positive, got #{hz}" unless hz.is_a?(Numeric) && hz > 0

      number = (A4_MIDI_NUMBER + 12.0 * Math.log2(hz / A4_FREQUENCY)).round

      unless number.between?(MIDI_NOTE_MIN, MIDI_NOTE_MAX)
        raise InvalidNoteError, "Frequency #{hz} Hz is out of MIDI range"
      end

      number
    end

    def validate_midi_number!(number)
      return if number.is_a?(Integer) && number.between?(MIDI_NOTE_MIN, MIDI_NOTE_MAX)

      raise InvalidNoteError, "MIDI note number must be an integer between #{MIDI_NOTE_MIN} and #{MIDI_NOTE_MAX}, got #{number.inspect}"
    end
  end
end
