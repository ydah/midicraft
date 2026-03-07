# frozen_string_literal: true

module Midicraft
  class Track
    include Enumerable

    attr_accessor :channel, :channels_used
    attr_reader :events, :sequence

    # @param sequence [Midicraft::Sequence]
    # @param name [String, nil]
    # @param channel [Integer, nil]
    def initialize(sequence, name: nil, channel: nil)
      @sequence = sequence
      @channel = channel
      @events = []
      @channels_used = 0
      self.name = name if name
    end

    # @yieldparam event [Object]
    # @return [Enumerator, Array]
    def each(&block)
      events.each(&block)
    end

    # @return [Midicraft::NoteCollection]
    def notes
      note_events = events.select { |event| event.is_a?(Events::Note) }
      NoteCollection.new(note_events)
    end

    # @param event [Object]
    # @return [Object] inserted event
    def add(event)
      @events << event
      sort_events!(@events)
      event
    end
    alias << add

    # @param event [Object]
    # @return [Object, nil]
    def remove(event)
      @events.delete(event)
    end

    # If `event` exists in @events, deletes it, updates the delta time of
    # the event after it (when available), and calls `recalc_times` by default.
    def delete_event(event, call_recalc_times = true)
      index = @events.index(event)
      return unless index

      next_event = @events[index + 1]
      if next_event && event.respond_to?(:delta_time) && next_event.respond_to?(:delta_time)
        next_event.delta_time += event.delta_time
      end

      @events.delete_at(index)
      recalc_times if call_recalc_times
    end

    # @return [String, nil]
    def name
      name_event = events.find { |event| event.is_a?(Events::Meta::TrackName) }
      name_event&.text
    end

    # @param new_name [String]
    # @return [void]
    def name=(new_name)
      existing = events.find { |event| event.is_a?(Events::Meta::TrackName) }
      if existing
        existing.text = new_name
      else
        @events.unshift(Events::Meta::TrackName.new(text: new_name, absolute_time: 0))
      end
    end

    # @return [String, nil]
    def instrument_name
      event = events.find { |entry| entry.is_a?(Events::Meta::InstrumentName) }
      event&.text
    end

    # @param value [String]
    # @return [void]
    def instrument_name=(value)
      existing = events.find { |entry| entry.is_a?(Events::Meta::InstrumentName) }
      if existing
        existing.text = value
      else
        @events.unshift(Events::Meta::InstrumentName.new(text: value, absolute_time: 0))
      end
    end

    # @return [Symbol, String, nil]
    def instrument
      program_event = events.find { |event| event.is_a?(Events::ProgramChange) }
      return Constants::GM::PATCH_NAMES[program_event.program] if program_event

      instrument_name
    end

    # @param name_or_number [Symbol, String, Integer]
    # @return [void]
    def instrument=(name_or_number)
      case name_or_number
      when Integer
        set_program_event!(name_or_number)
      when Symbol
        set_program_event!(Constants::GM.program_number(name_or_number))
      when String
        maybe_program = parse_program_from_string(name_or_number)
        if maybe_program.nil?
          self.instrument_name = name_or_number
        else
          set_program_event!(maybe_program)
        end
      else
        raise ArgumentError, "Invalid instrument: #{name_or_number.inspect}"
      end
    end

    # Makes sure that there is one and only one EndOfTrack event at the end.
    def ensure_track_end_meta_event
      track_ends = @events.select { |event| event.is_a?(Events::Meta::EndOfTrack) }
      has_end_at_tail = !@events.empty? && track_ends[-1] == @events.last

      return if track_ends.length == 1 && has_end_at_tail

      track_ends.pop if has_end_at_tail
      track_ends.each { |track_end| delete_event(track_end, false) }
      return if has_end_at_tail

      @events << Events::Meta::EndOfTrack.new(absolute_time: max_event_time)
    end

    # @param other_track [Midicraft::Track, Array<Object>]
    # @return [Midicraft::Track] self
    def merge(other_track)
      merged = if other_track.is_a?(Track)
                 merge_event_lists(@events, other_track.events)
               else
                 merge_event_lists(@events, other_track)
               end
      @events = merged
      ensure_track_end_meta_event
      self
    end

    # Merges two event arrays together and returns a new array.
    def merge_event_lists(list1, list2)
      first = list1.map(&:dup)
      second = Array(list2).map(&:dup)

      recalc_times(0, first) if needs_time_recalc?(first)
      recalc_times(0, second) if needs_time_recalc?(second)

      merged = first + second
      recalc_delta_from_times(0, merged)
      merged
    end

    # Transpose note-bearing events by semitones.
    def transpose!(semitones)
      pitch_updates = @events.filter_map do |event|
        next unless event.respond_to?(:pitch) && event.respond_to?(:pitch=)

        new_pitch = event.pitch + semitones
        NoteUtil.validate_midi_number!(new_pitch)
        [event, new_pitch]
      end

      pitch_updates.each do |event, new_pitch|
        event.pitch = new_pitch
      end

      self
    end

    # Quantize all events to the nearest boundary.
    #
    # +length_or_note+ can be a note name (e.g. "sixteenth") or a quarter
    # note multiple (e.g. 0.25).
    def quantize(length_or_note)
      delta = case length_or_note
              when String, Symbol
                @sequence.note_to_delta(length_or_note)
              else
                @sequence.length_to_delta(length_or_note.to_f)
              end

      @events.each { |event| quantize_event!(event, delta) }
      recalc_delta_from_times
      self
    end

    # Recalculate absolute times from delta times.
    #
    # @return [void]
    def recalc_times(starting_at = 0, list = @events)
      return if list.empty?

      time = if starting_at.zero?
               0
             else
               event_time(list[starting_at - 1])
             end

      list[starting_at..].each do |event|
        if event.respond_to?(:delta_time) && event.respond_to?(:absolute_time=)
          time += event.delta_time
          event.absolute_time = time
        elsif event.respond_to?(:start_time=)
          event.start_time = time
        end
      end
    end

    # Recalculate delta_time from absolute_time/start_time, sorting first.
    def recalc_delta_from_times(starting_at = 0, list = @events)
      prev_time = 0
      list[starting_at..] = stable_sort_events(list[starting_at..])

      list[starting_at..].each do |event|
        time = event_time(event)
        if event.respond_to?(:delta_time=)
          event.delta_time = time - prev_time
          prev_time = time
        end
      end
    end

    # Recalculate delta times from absolute times.
    #
    # @return [void]
    def recalc_deltas
      recalc_delta_from_times
    end

    alias sort recalc_delta_from_times

    # Apply a non-destructive transformation and return a copied track.
    #
    # @yieldparam track [Midicraft::Track]
    # @return [Midicraft::Track]
    def transform(&block)
      new_track = dup
      block.call(new_track)
      new_track
    end

    # @return [Midicraft::Track]
    def dup
      new_track = self.class.new(sequence, channel: channel)
      new_track.channels_used = channels_used
      events.each { |event| new_track.add(event.dup) }
      new_track
    end

    private

    def parse_program_from_string(value)
      symbol = normalize_patch_name(value)
      Constants::GM::PATCHES[symbol]
    end

    def normalize_patch_name(value)
      value.to_s.downcase.gsub(/[()]/, "").gsub(/[^a-z0-9]+/, "_").gsub(/\A_+|_+\z/, "").to_sym
    end

    def set_program_event!(program)
      existing = events.find { |event| event.is_a?(Events::ProgramChange) }
      if existing
        existing.program = program
      else
        ch = channel || 0
        add(Events::ProgramChange.new(channel: ch, program: program, absolute_time: 0))
      end
    end

    def quantize_event!(event, boundary)
      if event.respond_to?(:start_time) && event.respond_to?(:start_time=)
        event.start_time = ((event.start_time.to_f / boundary).round * boundary)
      elsif event.respond_to?(:absolute_time) && event.respond_to?(:absolute_time=)
        event.absolute_time = ((event.absolute_time.to_f / boundary).round * boundary)
      end
    end

    def max_event_time
      @events.map { |event| event_time(event) }.max || 0
    end

    def event_time(event)
      if event.respond_to?(:start_time)
        event.start_time
      elsif event.respond_to?(:absolute_time)
        event.absolute_time
      else
        0
      end
    end

    def stable_sort_events(list)
      list.each_with_index.sort_by { |event, index| [event_time(event), index] }.map(&:first)
    end

    def sort_events!(list)
      sorted = stable_sort_events(list)
      list.replace(sorted)
    end

    def needs_time_recalc?(list)
      return false if list.empty?
      return false unless list.all? { |event| event.respond_to?(:absolute_time) && event.respond_to?(:delta_time) }
      return false unless list.all? { |event| event.absolute_time.to_i.zero? }

      list.any? { |event| event.delta_time.to_i != 0 }
    end
  end
end
