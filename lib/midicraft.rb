# frozen_string_literal: true

require_relative "midicraft/version"
require_relative "midicraft/errors"
require_relative "midicraft/note_util"
require_relative "midicraft/duration"
require_relative "midicraft/constants/gm"
require_relative "midicraft/constants/cc"
require_relative "midicraft/events/event"
require_relative "midicraft/events/note_on"
require_relative "midicraft/events/note_off"
require_relative "midicraft/events/note"
require_relative "midicraft/events/control_change"
require_relative "midicraft/events/program_change"
require_relative "midicraft/events/pitch_bend"
require_relative "midicraft/events/channel_pressure"
require_relative "midicraft/events/key_pressure"
require_relative "midicraft/events/sys_ex"
require_relative "midicraft/events/realtime"
require_relative "midicraft/events/meta/meta_event"
require_relative "midicraft/events/meta/tempo"
require_relative "midicraft/events/meta/time_signature"
require_relative "midicraft/events/meta/key_signature"
require_relative "midicraft/events/meta/text"
require_relative "midicraft/events/meta/track_name"
require_relative "midicraft/events/meta/marker"
require_relative "midicraft/events/meta/cue_point"
require_relative "midicraft/events/meta/lyric"
require_relative "midicraft/events/meta/end_of_track"
require_relative "midicraft/note_collection"
require_relative "midicraft/track"
require_relative "midicraft/sequence"
require_relative "midicraft/io/reader"
require_relative "midicraft/io/writer"
require_relative "midicraft/dsl/sequence_builder"
require_relative "midicraft/dsl/track_builder"

module Midicraft
  module_function

  def read(path_or_io, &progress_block)
    IO::Reader.new.read(path_or_io, &progress_block)
  end

  def build(tempo: 120, ppqn: 480, time_signature: [4, 4], &block)
    sequence = Sequence.new(format: 1, ppqn: ppqn)

    tempo_track = sequence.add_track
    tempo_track.add(Events::Meta::Tempo.from_bpm(tempo))
    tempo_track.add(Events::Meta::TimeSignature.new(
                      numerator: time_signature[0],
                      denominator: time_signature[1]
                    ))

    builder = DSL::SequenceBuilder.new(sequence)
    builder.instance_eval(&block)

    sequence
  end

  def note_number(name)
    NoteUtil.name_to_number(name)
  end

  def note_name(number)
    NoteUtil.number_to_name(number)
  end
end
