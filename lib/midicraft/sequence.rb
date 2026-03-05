# frozen_string_literal: true

module Midicraft
  class Sequence
    include Enumerable

    UNNAMED = "Unnamed Sequence"
    DEFAULT_TEMPO = 120.0

    NOTE_TO_LENGTH = {
      "whole" => 4.0,
      "half" => 2.0,
      "quarter" => 1.0,
      "eighth" => 0.5,
      "8th" => 0.5,
      "sixteenth" => 0.25,
      "16th" => 0.25,
      "thirty second" => 0.125,
      "thirtysecond" => 0.125,
      "32nd" => 0.125,
      "thirty_second" => 0.125,
      "sixty fourth" => 0.0625,
      "sixtyfourth" => 0.0625,
      "64th" => 0.0625,
      "sixty_fourth" => 0.0625
    }.freeze

    attr_accessor :ppqn, :reader_class, :writer_class
    attr_reader :format, :tracks

    # @param format [Integer] MIDI format number (0, 1, or 2)
    # @param ppqn [Integer] pulses per quarter note
    def initialize(format: 1, ppqn: 480)
      @format = format
      @ppqn = ppqn
      @tracks = []
      @reader_class = IO::Reader
      @writer_class = IO::Writer
    end

    # @param new_format [Integer]
    # @return [Integer]
    # @raise [Midicraft::ValidationError] when format is not 0, 1, or 2
    def format=(new_format)
      raise ValidationError, "MIDI format must be 0, 1, or 2" unless [0, 1, 2].include?(new_format)

      @format = new_format
    end

    # Create and append a track.
    #
    # @param name [String, nil]
    # @yieldparam track [Midicraft::Track]
    # @return [Midicraft::Track]
    def add_track(name: nil, &block)
      track = Track.new(self, name: name)
      @tracks << track
      block&.call(track)
      track
    end

    # Read a MIDI stream into this instance.
    #
    # @param io_or_path [String, IO]
    # @yield [current_track, total_tracks]
    # @return [Midicraft::Sequence] self
    def read(io_or_path, &progress_block)
      reader = instantiate_reader(progress_block)
      loaded = if reader.respond_to?(:read)
                 reader.read(io_or_path, &progress_block)
               elsif reader.respond_to?(:read_from)
                 with_input_io(io_or_path) { |io| reader.read_from(io) }
               else
                 raise ArgumentError, "#{reader.class} must respond to #read or #read_from"
               end

      apply_loaded_sequence!(loaded || self)
      self
    end

    # Iterates over tracks.
    #
    # @yieldparam track [Midicraft::Track]
    # @return [Enumerator, Array]
    def each(&block)
      tracks.each(&block)
    end

    # @return [Float] first tempo event BPM, default 120.0
    def tempo
      tempo_event = find_tempo_event
      tempo_event ? tempo_event.bpm : DEFAULT_TEMPO
    end
    alias bpm tempo

    # @param bpm [Numeric]
    # @return [void]
    def tempo=(bpm)
      ensure_tempo_track!
      tempo_event = find_tempo_event
      if tempo_event
        tempo_event.bpm = bpm
      else
        @tracks[0].add(Events::Meta::Tempo.from_bpm(bpm))
      end
    end

    # @return [Array<Integer>] numerator and denominator
    def time_signature
      ts_event = find_time_signature_event
      ts_event ? [ts_event.numerator, ts_event.denominator] : [4, 4]
    end

    # @param sig [Array<Integer>] numerator and denominator
    # @return [void]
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

    # @return [String, nil] sequence name
    def name
      return nil if tracks.empty?

      tracks[0].name
    end

    # @param new_name [String]
    # @return [void]
    def name=(new_name)
      ensure_tempo_track!
      tracks[0].name = new_name
    end

    # Convert pulses (ticks) to seconds with current tempo.
    #
    # @param pulses [Integer]
    # @return [Float]
    def pulses_to_seconds(pulses)
      (pulses.to_f / ppqn.to_f / tempo.to_f) * 60.0
    end

    # Return note length in quarter-note units from textual note name.
    #
    # @param name [String, Symbol]
    # @return [Float]
    def note_to_length(name)
      normalized = normalize_note_name(name)
      match = normalized.match(/\A(dotted\s+)?(.*?)(\s+triplet)?\z/)
      raise ArgumentError, "Unknown note length: #{name.inspect}" unless match

      base_name = match[2].strip
      dotted = !match[1].nil?
      triplet = !match[3].nil?

      base = NOTE_TO_LENGTH.fetch(base_name) do
        raise ArgumentError, "Unknown note length: #{name.inspect}"
      end

      length = base
      length *= 1.5 if dotted
      length *= (2.0 / 3.0) if triplet
      length
    end

    # Convert note length (quarter-note multiple) to ticks.
    #
    # @param length [Numeric]
    # @return [Integer]
    def length_to_delta(length)
      (ppqn * length.to_f).round
    end

    # Convert textual note length to ticks.
    #
    # @param name [String, Symbol]
    # @return [Integer]
    def note_to_delta(name)
      length_to_delta(note_to_length(name))
    end

    # @return [Integer] max absolute tick among all tracks
    def duration_ticks
      tracks.map do |track|
        track.events.map { |event| event.is_a?(Events::Note) ? event.end_time : event.absolute_time }.max || 0
      end.max || 0
    end

    # @return [Float] total playback duration in seconds
    def duration_seconds
      tempo_events = collect_tempo_events
      return 0 if duration_ticks == 0

      if tempo_events.empty?
        ticks_to_seconds(duration_ticks, Events::Meta::Tempo::MICROSECONDS_PER_MINUTE / 120)
      else
        calculate_duration_with_tempo_changes(tempo_events)
      end
    end

    # Returns a collection of measures calculated from time signature events.
    #
    # @return [Midicraft::Measures]
    def get_measures
      time_sigs = []
      max_pos = 0

      tracks.each do |track|
        track.each do |event|
          max_pos = event_time(event) if event_time(event) > max_pos
          time_sigs << event if event.is_a?(Events::Meta::TimeSignature)
        end
      end
      time_sigs.sort_by!(&:absolute_time)

      fake = Events::Meta::TimeSignature.new(
        numerator: 4,
        denominator: 4,
        clocks_per_click: 24,
        thirty_seconds_per_quarter: 8,
        absolute_time: max_pos
      )
      time_sigs << fake

      measure_length = ppqn * 4
      old_numer = 4
      old_denom_power = 2
      old_beats = 24

      measures = Measures.new(max_pos, ppqn)
      curr_pos = 0
      curr_meas_no = 1
      time_sigs.each do |sig|
        gap = sig.absolute_time - curr_pos
        meas_count = gap / measure_length
        meas_count += 1 if (gap % measure_length).positive?

        1.upto(meas_count) do
          measures << Measure.new(curr_meas_no, curr_pos, measure_length, old_numer, old_denom_power, old_beats)
          curr_meas_no += 1
          curr_pos += measure_length
        end

        old_numer = sig.numerator
        old_denom_power = Math.log2(sig.denominator).to_i
        old_beats = sig.clocks_per_click
        measure_length = (4 * ppqn * old_numer) / (2**old_denom_power)
      end
      measures
    end

    # @return [Midicraft::Sequence] merged format-0 copy
    def to_format0
      return dup if format == 0

      new_seq = self.class.new(format: 0, ppqn: ppqn)
      new_seq.reader_class = reader_class
      new_seq.writer_class = writer_class
      merged_track = new_seq.add_track
      tracks.each do |track|
        track.events.each { |event| merged_track.add(event.dup) }
      end
      new_seq
    end

    # @return [Midicraft::Sequence] format-1 copy
    def to_format1
      return dup if format == 1

      new_seq = self.class.new(format: 1, ppqn: ppqn)
      new_seq.reader_class = reader_class
      new_seq.writer_class = writer_class
      tracks.each do |track|
        new_track = new_seq.add_track
        track.events.each { |event| new_track.add(event.dup) }
      end
      new_seq
    end

    # @return [Midicraft::Sequence] deep copy
    def dup
      new_seq = self.class.new(format: format, ppqn: ppqn)
      new_seq.reader_class = reader_class
      new_seq.writer_class = writer_class
      tracks.each do |track|
        new_track = new_seq.add_track
        track.events.each { |event| new_track.add(event.dup) }
      end
      new_seq
    end

    # Write this sequence to a file path or IO.
    #
    # @param path_or_io [String, IO]
    # @param running_status [Boolean] enable running-status optimization
    # @param note_off_as_note_on_zero [Boolean] encode note-off as note-on velocity 0
    # @param midi_format [Integer, nil] force output format when writer supports it
    # @return [void]
    def write(path_or_io, running_status: false, note_off_as_note_on_zero: false, midi_format: nil, &progress_block)
      writer = instantiate_writer(
        progress_block: progress_block,
        running_status: running_status,
        note_off_as_note_on_zero: note_off_as_note_on_zero,
        midi_format: midi_format
      )

      if writer.respond_to?(:write)
        writer.write(path_or_io)
      elsif writer.respond_to?(:write_to)
        with_output_io(path_or_io) { |io| writer.write_to(io) }
      else
        raise ArgumentError, "#{writer.class} must respond to #write or #write_to"
      end
    end

    private

    def normalize_note_name(name)
      name.to_s.downcase.tr("-", "_").tr("_", " ").strip.gsub(/\s+/, " ")
    end

    def apply_loaded_sequence!(loaded)
      return if loaded.equal?(self)
      return unless loaded.is_a?(Sequence)

      @format = loaded.format
      @ppqn = loaded.ppqn
      @tracks = loaded.tracks
    end

    def instantiate_reader(progress_block)
      params = reader_class.instance_method(:initialize).parameters
      if accepts_positional_argument?(params)
        reader_class.new(self, &progress_block)
      else
        reader_class.new
      end
    end

    def instantiate_writer(progress_block:, running_status:, note_off_as_note_on_zero:, midi_format:)
      params = writer_class.instance_method(:initialize).parameters
      kwargs = filtered_keyword_args(
        params,
        running_status: running_status,
        note_off_as_note_on_zero: note_off_as_note_on_zero,
        midi_format: midi_format
      )
      if accepts_positional_argument?(params)
        args = [self]
        if accepts_midi_format_positionally?(params) && !midi_format.nil? && !kwargs.key?(:midi_format)
          args << midi_format
        end
        writer_class.new(*args, **kwargs, &progress_block)
      else
        writer_class.new(**kwargs, &progress_block)
      end
    end

    def accepts_positional_argument?(params)
      params.any? { |kind, _name| %i[req opt rest].include?(kind) }
    end

    def accepts_midi_format_positionally?(params)
      positional_params = params.select { |kind, _name| %i[req opt].include?(kind) }
      positional_params.length >= 2
    end

    def filtered_keyword_args(params, values)
      return values if params.any? { |kind, _name| kind == :keyrest }

      allowed = params.filter_map do |kind, name|
        name if %i[key keyreq].include?(kind)
      end
      values.select { |key, _value| allowed.include?(key) }
    end

    def with_input_io(path_or_io)
      return yield(path_or_io) unless path_or_io.is_a?(String)

      File.open(path_or_io, "rb") { |io| yield(io) }
    end

    def with_output_io(path_or_io)
      return yield(path_or_io) unless path_or_io.is_a?(String)

      File.open(path_or_io, "wb") { |io| yield(io) }
    end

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

      tempo_events.each do |tempo_event|
        if tempo_event.absolute_time > last_tick
          total_seconds += ticks_to_seconds(tempo_event.absolute_time - last_tick, current_mpq)
          last_tick = tempo_event.absolute_time
        end
        current_mpq = tempo_event.mpq
      end

      remaining = duration_ticks - last_tick
      total_seconds += ticks_to_seconds(remaining, current_mpq) if remaining > 0
      total_seconds
    end

    def ticks_to_seconds(ticks, mpq)
      (ticks.to_f / ppqn) * (mpq / 1_000_000.0)
    end

    def event_time(event)
      if event.respond_to?(:absolute_time)
        event.absolute_time
      elsif event.respond_to?(:start_time)
        event.start_time
      else
        0
      end
    end
  end
end
