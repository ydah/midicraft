# frozen_string_literal: true

module Midicraft
  module IO
    # Sequence-building reader implemented on top of callback APIs.
    class SeqReader < MIDIFile
      attr_reader :sequence

      def initialize(sequence = nil, &block)
        super()
        @sequence = sequence || Sequence.new
        @update_block = block
        @track = nil
        @pending = []
        @chan_mask = 0
        @ntrks = 0
      end

      def read(io_or_path, &block)
        @update_block = block if block
        super(io_or_path)
        @sequence
      end

      def read_from(io)
        super(io)
        @sequence
      end

      def header(format, ntrks, division)
        @sequence.format = format
        @sequence.ppqn = division
        @sequence.tracks.clear

        @ntrks = ntrks
        @update_block&.call(nil, @ntrks, 0)
      end

      def start_track(_bytes_to_be_read = nil)
        @track = Track.new(@sequence)
        @sequence.tracks << @track
        @pending = []
        @chan_mask = 0
      end

      def end_track
        @pending.each { |on| make_note_off(on, 64) }
        @pending = nil

        @track.ensure_track_end_meta_event
        @track.channels_used = @chan_mask

        @update_block&.call(@track, @ntrks, @sequence.tracks.length)
      end

      def note_on(chan, note, vel)
        if vel == 0
          note_off(chan, note, 64)
          return
        end

        on = Events::NoteOn.new(
          channel: chan,
          pitch: note,
          velocity: vel,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        @track.events << on
        @pending << on
        track_uses_channel(chan)
      end

      def note_off(chan, note, vel)
        note_on_event = nil

        @pending.each_with_index do |on, index|
          next unless on.pitch == note && on.channel == chan

          @pending.delete_at(index)
          note_on_event = on
          break
        end

        if note_on_event
          make_note_off(note_on_event, vel)
        else
          off = Events::NoteOff.new(
            channel: chan,
            pitch: note,
            velocity: vel,
            delta_time: @curr_ticks,
            absolute_time: @ticks_so_far
          )
          @track.events << off
        end
      end

      def pressure(chan, note, press)
        @track.events << Events::PolyPressure.new(
          channel: chan,
          pitch: note,
          pressure: press,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        track_uses_channel(chan)
      end

      def controller(chan, control, value)
        @track.events << Events::ControlChange.new(
          channel: chan,
          number: control,
          value: value,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        track_uses_channel(chan)
      end

      def pitch_bend(chan, lsb, msb)
        @track.events << Events::PitchBend.new(
          channel: chan,
          value: (msb << 7) + lsb,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        track_uses_channel(chan)
      end

      def program(chan, program)
        @track.events << Events::ProgramChange.new(
          channel: chan,
          program: program,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        track_uses_channel(chan)
      end

      def chan_pressure(chan, press)
        @track.events << Events::ChannelPressure.new(
          channel: chan,
          pressure: press,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        track_uses_channel(chan)
      end

      def sysex(msg)
        @track.events << Events::SysEx.new(data: msg, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def song_pointer(pointer)
        @track.events << Events::SongPointer.new(pointer: pointer, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def song_select(song)
        @track.events << Events::SongSelect.new(song: song, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def tune_request
        @track.events << Events::TuneRequest.new(delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def realtime(status)
        @track.events << Events::Realtime.new(type: status, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def eot
        @track.events << Events::Meta::EndOfTrack.new(delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def meta_misc(type, msg)
        @track.events << Events::Meta::MetaEvent.new(
          meta_type: type,
          data: msg,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
      end

      def text(type, msg)
        text = msg.pack("C*")

        case type
        when 0x01
          @track.events << Events::Meta::Text.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        when 0x03
          @track.events << Events::Meta::TrackName.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        when 0x04
          @track.events << Events::Meta::InstrumentName.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        when 0x05
          @track.events << Events::Meta::Lyric.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        when 0x06
          @track.events << Events::Meta::Marker.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        when 0x07
          @track.events << Events::Meta::CuePoint.new(text: text, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
        else
          @track.events << Events::Meta::MetaEvent.new(
            meta_type: type,
            data: msg,
            delta_time: @curr_ticks,
            absolute_time: @ticks_so_far
          )
        end
      end

      def time_signature(numer, denom, clocks, qnotes)
        @track.events << Events::Meta::TimeSignature.new(
          numerator: numer,
          denominator: 2**denom,
          clocks_per_click: clocks,
          thirty_seconds_per_quarter: qnotes,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
      end

      def tempo(microsecs)
        @track.events << Events::Meta::Tempo.new(mpq: microsecs, delta_time: @curr_ticks, absolute_time: @ticks_so_far)
      end

      def key_signature(sharpflat, is_minor)
        key = sharpflat > 127 ? sharpflat - 256 : sharpflat
        scale = is_minor ? :minor : :major

        @track.events << Events::Meta::KeySignature.new(
          key: key,
          scale: scale,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
      end

      def track_uses_channel(chan)
        @chan_mask |= (1 << chan)
      end

      private

      def make_note_off(note_on, vel)
        note_off = Events::NoteOff.new(
          channel: note_on.channel,
          pitch: note_on.pitch,
          velocity: vel,
          delta_time: @curr_ticks,
          absolute_time: @ticks_so_far
        )
        @track.events << note_off
        note_on.off = note_off
        note_off.on = note_on
      end
    end
  end
end
