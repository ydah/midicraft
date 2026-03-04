# frozen_string_literal: true

module Midicraft
  class NoteCollection
    include Enumerable

    attr_reader :notes

    def initialize(notes = [])
      @notes = notes
    end

    def each(&block)
      notes.each(&block)
    end

    def size
      notes.size
    end
    alias length size

    def [](index)
      notes[index]
    end

    def transpose(semitones)
      self.class.new(notes.map { |n| n.transpose(semitones) })
    end

    def transpose!(semitones)
      notes.each { |n| n.transpose!(semitones) }
      self
    end

    def quantize(grid, ppqn: 480)
      self.class.new(notes.map do |n|
        dup_note = n.dup
        grid_ticks = Duration.resolve(grid, ppqn)
        dup_note.start_time = ((dup_note.start_time.to_f / grid_ticks).round * grid_ticks)
        dup_note
      end)
    end

    def quantize!(grid, ppqn: 480)
      grid_ticks = Duration.resolve(grid, ppqn)
      notes.each do |n|
        n.start_time = ((n.start_time.to_f / grid_ticks).round * grid_ticks)
      end
      self
    end

    def velocity_scale(factor)
      self.class.new(notes.map do |n|
        dup_note = n.dup
        dup_note.velocity = (dup_note.velocity * factor).round.clamp(0, 127)
        dup_note
      end)
    end

    def velocity_scale!(factor)
      notes.each do |n|
        n.velocity = (n.velocity * factor).round.clamp(0, 127)
      end
      self
    end

    def humanize(timing: 10, velocity: 10)
      self.class.new(notes.map do |n|
        dup_note = n.dup
        dup_note.start_time = [0, dup_note.start_time + rand(-timing..timing)].max
        vel = dup_note.velocity + rand(-velocity..velocity)
        dup_note.velocity = vel.clamp(0, 127)
        dup_note
      end)
    end

    def legato(overlap: 0)
      sorted = notes.sort_by(&:start_time)
      self.class.new(sorted.each_cons(2).map do |current, following|
        dup_note = current.dup
        dup_note.duration = following.start_time - current.start_time + overlap
        dup_note
      end + [sorted.last&.dup].compact)
    end

    def filter(&block)
      self.class.new(notes.select(&block))
    end

    def in_range(low, high)
      low_num = resolve_pitch(low)
      high_num = resolve_pitch(high)
      filter { |n| n.pitch.between?(low_num, high_num) }
    end

    def on_channel(ch)
      filter { |n| n.channel == ch }
    end

    def to_a
      notes.dup
    end

    def select(&block)
      self.class.new(notes.select(&block))
    end

    private

    def resolve_pitch(value)
      case value
      when Integer then value
      when String, Symbol then NoteUtil.name_to_number(value)
      else raise InvalidNoteError, "Invalid pitch: #{value.inspect}"
      end
    end
  end
end
