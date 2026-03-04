# frozen_string_literal: true

module Midicraft
  class Sequence
    attr_accessor :ppqn
    attr_reader :format, :tracks

    def initialize(format: 1, ppqn: 480)
      @format = format
      @ppqn = ppqn
      @tracks = []
    end

    def format=(new_format)
      raise ValidationError, "MIDI format must be 0, 1, or 2" unless [0, 1, 2].include?(new_format)

      @format = new_format
    end

    def add_track(name: nil, &block)
      track = Track.new(self, name: name)
      @tracks << track
      block&.call(track)
      track
    end

    def read(io_or_path, &progress_block)
      loaded = IO::Reader.new.read(io_or_path, &progress_block)
      @format = loaded.format
      @ppqn = loaded.ppqn
      @tracks = loaded.tracks
      self
    end

    def tempo
      tempo_event = find_tempo_event
      tempo_event ? tempo_event.bpm : 120.0
    end

    def tempo=(bpm)
      ensure_tempo_track!
      tempo_event = find_tempo_event
      if tempo_event
        tempo_event.bpm = bpm
      else
        @tracks[0].add(Events::Meta::Tempo.from_bpm(bpm))
      end
    end

    def time_signature
      ts_event = find_time_signature_event
      ts_event ? [ts_event.numerator, ts_event.denominator] : [4, 4]
    end

    def time_signature=(sig)
      ensure_tempo_track!
      ts_event = find_time_signature_event
      if ts_event
        ts_event.numerator = sig[0]
        ts_event.denominator = sig[1]
      else
        @tracks[0].add(Events::Meta::TimeSignature.new(numerator: sig[0], denominator: sig[1]))
      end
    end

    def name
      return nil if tracks.empty?

      tracks[0].name
    end

    def name=(new_name)
      ensure_tempo_track!
      tracks[0].name = new_name
    end

    def duration_ticks
      tracks.map do |t|
        t.events.map { |e| e.is_a?(Events::Note) ? e.end_time : e.absolute_time }.max || 0
      end.max || 0
    end

    def duration_seconds
      tempo_events = collect_tempo_events
      return 0 if duration_ticks == 0

      if tempo_events.empty?
        ticks_to_seconds(duration_ticks, Events::Meta::Tempo::MICROSECONDS_PER_MINUTE / 120)
      else
        calculate_duration_with_tempo_changes(tempo_events)
      end
    end

    def to_format0
      return dup if format == 0

      new_seq = self.class.new(format: 0, ppqn: ppqn)
      merged_track = new_seq.add_track
      tracks.each do |track|
        track.events.each { |e| merged_track.add(e.dup) }
      end
      new_seq
    end

    def to_format1
      return dup if format == 1

      new_seq = self.class.new(format: 1, ppqn: ppqn)
      tracks.each do |track|
        new_track = new_seq.add_track
        track.events.each { |e| new_track.add(e.dup) }
      end
      new_seq
    end

    def dup
      new_seq = self.class.new(format: format, ppqn: ppqn)
      tracks.each do |track|
        new_track = new_seq.add_track
        track.events.each { |e| new_track.add(e.dup) }
      end
      new_seq
    end

    def write(path_or_io, running_status: false, note_off_as_note_on_zero: false)
      IO::Writer.new(
        self,
        running_status: running_status,
        note_off_as_note_on_zero: note_off_as_note_on_zero
      ).write(path_or_io)
    end

    private

    def ensure_tempo_track!
      @tracks.unshift(Track.new(self)) if @tracks.empty?
    end

    def find_tempo_event
      tracks.each do |track|
        track.events.each do |event|
          return event if event.is_a?(Events::Meta::Tempo)
        end
      end
      nil
    end

    def find_time_signature_event
      tracks.each do |track|
        track.events.each do |event|
          return event if event.is_a?(Events::Meta::TimeSignature)
        end
      end
      nil
    end

    def collect_tempo_events
      events = []
      tracks.each do |track|
        track.events.each do |event|
          events << event if event.is_a?(Events::Meta::Tempo)
        end
      end
      events.sort_by(&:absolute_time)
    end

    def calculate_duration_with_tempo_changes(tempo_events)
      total_seconds = 0.0
      last_tick = 0
      current_mpq = tempo_events.first.mpq

      tempo_events.each do |te|
        if te.absolute_time > last_tick
          total_seconds += ticks_to_seconds(te.absolute_time - last_tick, current_mpq)
          last_tick = te.absolute_time
        end
        current_mpq = te.mpq
      end

      remaining = duration_ticks - last_tick
      total_seconds += ticks_to_seconds(remaining, current_mpq) if remaining > 0
      total_seconds
    end

    def ticks_to_seconds(ticks, mpq)
      (ticks.to_f / ppqn) * (mpq / 1_000_000.0)
    end
  end
end
