# frozen_string_literal: true

module Midicraft
  class Track
    include Enumerable

    attr_accessor :channel
    attr_reader :events, :sequence

    def initialize(sequence, name: nil, channel: nil)
      @sequence = sequence
      @channel = channel
      @events = []
      self.name = name if name
    end

    def each(&block)
      events.each(&block)
    end

    def notes
      note_events = events.select { |e| e.is_a?(Events::Note) }
      NoteCollection.new(note_events)
    end

    def add(event)
      @events << event
      @events.sort_by! { |e| e.is_a?(Events::Note) ? e.start_time : e.absolute_time }
      event
    end
    alias << add

    def remove(event)
      @events.delete(event)
    end

    def name
      name_event = events.find { |e| e.is_a?(Events::Meta::TrackName) }
      name_event&.text
    end

    def name=(new_name)
      existing = events.find { |e| e.is_a?(Events::Meta::TrackName) }
      if existing
        existing.text = new_name
      else
        @events.unshift(Events::Meta::TrackName.new(text: new_name, absolute_time: 0))
      end
    end

    def instrument
      pc = events.find { |e| e.is_a?(Events::ProgramChange) }
      return nil unless pc

      Constants::GM::PATCH_NAMES[pc.program]
    end

    def instrument=(name_or_number)
      program = case name_or_number
                when Integer then name_or_number
                when Symbol, String then Constants::GM.program_number(name_or_number.to_sym)
                else raise ArgumentError, "Invalid instrument: #{name_or_number.inspect}"
                end

      existing = events.find { |e| e.is_a?(Events::ProgramChange) }
      if existing
        existing.program = program
      else
        ch = channel || 0
        add(Events::ProgramChange.new(channel: ch, program: program, absolute_time: 0))
      end
    end

    def merge(other_track)
      other_track.events.each { |e| add(e.dup) }
      self
    end

    def recalc_times
      abs = 0
      events.each do |event|
        abs += event.delta_time
        event.absolute_time = abs
      end
    end

    def recalc_deltas
      prev_abs = 0
      events.sort_by! { |e| e.is_a?(Events::Note) ? e.start_time : e.absolute_time }
      events.each do |event|
        next if event.is_a?(Events::Note)

        event.delta_time = event.absolute_time - prev_abs
        prev_abs = event.absolute_time
      end
    end

    def transform(&block)
      new_track = dup
      block.call(new_track)
      new_track
    end

    def dup
      new_track = self.class.new(sequence, channel: channel)
      events.each { |e| new_track.add(e.dup) }
      new_track
    end
  end
end
