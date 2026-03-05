# frozen_string_literal: true

module Midicraft
  module IO
    # Callback-oriented MIDI reader compatible with the midilib style APIs.
    #
    # This class reads a MIDI file through Midicraft::IO::Reader and calls
    # callback methods for each parsed event. Override callbacks in subclasses.
    class MIDIFile
      attr_accessor :curr_ticks, :ticks_so_far, :bytes_to_be_read, :no_merge, :skip_init,
                    :raw_var_num_data, :raw_data, :raw_time_stamp_data

      def initialize
        @no_merge = false
        @skip_init = true
        @curr_ticks = 0
        @ticks_so_far = 0
        @bytes_to_be_read = 0
        @raw_var_num_data = []
        @raw_data = []
        @raw_time_stamp_data = []
      end

      def read(io_or_path)
        io = resolve_io(io_or_path)
        begin
          read_from(io)
        ensure
          io.close if io_or_path.is_a?(String)
        end
      end

      def read_from(io)
        seq = Reader.new.read(io)
        header(seq.format, seq.tracks.size, seq.ppqn)

        seq.tracks.each do |track|
          start_track(track.events.size)
          emit_track_events(track)
          end_track
        end

        seq
      end

      def header(format, ntrks, division); end

      def start_track(_bytes_to_be_read = nil); end

      def end_track; end

      def note_on(_chan, _note, _vel); end

      def note_off(_chan, _note, _vel); end

      def pressure(_chan, _note, _press); end

      def controller(_chan, _control, _value); end

      def pitch_bend(_chan, _lsb, _msb); end

      def program(_chan, _program); end

      def chan_pressure(_chan, _press); end

      def sysex(_msg); end

      def song_pointer(_pointer); end

      def song_select(_song); end

      def tune_request; end

      def realtime(_status); end

      def meta_misc(_type, _msg); end

      def sequence_number(_num); end

      def text(_type, _msg); end

      def eot; end

      def time_signature(_numer, _denom, _clocks, _qnotes); end

      def smpte(_hour, _min, _sec, _frame, _fract); end

      def tempo(_microsecs); end

      def key_signature(_sharpflat, _is_minor); end

      def arbitrary(_msg); end

      private

      def resolve_io(io_or_path)
        return io_or_path unless io_or_path.is_a?(String)

        File.open(io_or_path, "rb")
      end

      def emit_track_events(track)
        prev_time = 0
        @ticks_so_far = 0

        track.events.sort_by { |event| event_time(event) }.each do |event|
          event_abs = event_time(event)
          @curr_ticks = event_abs - prev_time
          @ticks_so_far = event_abs
          prev_time = event_abs
          @raw_var_num_data = []
          @raw_time_stamp_data = []

          dispatch_event(event)
        end
      end

      def dispatch_event(event)
        @raw_data = event_bytes_for_callback(event)

        case event
        when Events::NoteOn
          note_on(event.channel, event.pitch, event.velocity)
        when Events::NoteOff
          note_off(event.channel, event.pitch, event.velocity)
        when Events::KeyPressure
          pressure(event.channel, event.pitch, event.pressure)
        when Events::ControlChange
          controller(event.channel, event.number, event.value)
        when Events::ProgramChange
          program(event.channel, event.program)
        when Events::ChannelPressure
          chan_pressure(event.channel, event.pressure)
        when Events::PitchBend
          pitch_bend(event.channel, event.value & 0x7F, (event.value >> 7) & 0x7F)
        when Events::SysEx
          sysex(event.data)
        when Events::SongPointer
          song_pointer(event.pointer)
        when Events::SongSelect
          song_select(event.song)
        when Events::TuneRequest
          tune_request
        when Events::Realtime
          realtime(event.type)
        when Events::Meta::EndOfTrack
          eot
        when Events::Meta::Tempo
          tempo(event.mpq)
        when Events::Meta::TimeSignature
          time_signature(
            event.numerator,
            Math.log2(event.denominator).to_i,
            event.clocks_per_click,
            event.thirty_seconds_per_quarter
          )
        when Events::Meta::KeySignature
          key_signature(event.key, event.scale == :minor)
        when Events::Meta::TrackName
          text(0x03, event.text.bytes)
        when Events::Meta::InstrumentName
          text(0x04, event.text.bytes)
        when Events::Meta::Text
          text(0x01, event.text.bytes)
        when Events::Meta::Lyric
          text(0x05, event.text.bytes)
        when Events::Meta::Marker
          text(0x06, event.text.bytes)
        when Events::Meta::CuePoint
          text(0x07, event.text.bytes)
        when Events::Meta::MetaEvent
          dispatch_generic_meta_event(event)
        else
          arbitrary(@raw_data)
        end
      end

      def dispatch_generic_meta_event(event)
        case event.meta_type
        when 0x00
          sequence_number(((event.data[0] || 0) << 8) + (event.data[1] || 0))
        when 0x02
          text(0x02, event.data)
        when 0x08..0x0F
          text(event.meta_type, event.data)
        when 0x54
          smpte(event.data[0], event.data[1], event.data[2], event.data[3], event.data[4])
        when 0x7F
          meta_misc(event.meta_type, event.data)
        else
          meta_misc(event.meta_type, event.data)
        end
      end

      def event_bytes_for_callback(event)
        case event
        when Events::Meta::MetaEvent
          data = event.data
          [0xFF, event.meta_type, *encode_vlq(data.length), *data]
        when Events::SysEx
          [0xF0, *encode_vlq(event.data.length), *event.data]
        else
          event.to_bytes
        end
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

      def encode_vlq(value)
        return [0] if value == 0

        bytes = []
        bytes.unshift(value & 0x7F)
        value >>= 7

        while value > 0
          bytes.unshift((value & 0x7F) | 0x80)
          value >>= 7
        end

        bytes
      end
    end
  end
end
