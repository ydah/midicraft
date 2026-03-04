# frozen_string_literal: true

module MidiFixtureHelper
  module_function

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

  def build_header(format: 0, num_tracks: 1, ppqn: 480)
    "MThd" + [6].pack("N") + [format, num_tracks, ppqn].pack("nnn")
  end

  def build_track(events_bytes)
    data = events_bytes.pack("C*")
    "MTrk" + [data.length].pack("N") + data
  end

  def tempo_event(bpm, delta: 0)
    mpq = 60_000_000 / bpm
    vlq = encode_vlq(delta)
    vlq + [0xFF, 0x51, 0x03, (mpq >> 16) & 0xFF, (mpq >> 8) & 0xFF, mpq & 0xFF]
  end

  def time_signature_event(num, denom_power, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0xFF, 0x58, 0x04, num, denom_power, 24, 8]
  end

  def track_name_event(name, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0xFF, 0x03, name.length] + name.bytes
  end

  def note_on(channel, pitch, velocity, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0x90 | channel, pitch, velocity]
  end

  def note_off(channel, pitch, velocity: 0, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0x80 | channel, pitch, velocity]
  end

  def program_change(channel, program, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0xC0 | channel, program]
  end

  def control_change(channel, number, value, delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0xB0 | channel, number, value]
  end

  def end_of_track(delta: 0)
    vlq = encode_vlq(delta)
    vlq + [0xFF, 0x2F, 0x00]
  end

  def build_minimal_format0_midi(bpm: 120)
    header = build_header(format: 0, num_tracks: 1, ppqn: 480)
    track_bytes = tempo_event(bpm) +
                  note_on(0, 60, 100, delta: 0) +
                  note_off(0, 60, delta: 480) +
                  end_of_track(delta: 0)
    track = build_track(track_bytes)
    header + track
  end

  def build_minimal_format1_midi(bpm: 120)
    header = build_header(format: 1, num_tracks: 2, ppqn: 480)

    tempo_track_bytes = tempo_event(bpm) +
                        time_signature_event(4, 2) +
                        end_of_track(delta: 0)
    tempo_track = build_track(tempo_track_bytes)

    music_track_bytes = track_name_event("Piano") +
                        program_change(0, 0) +
                        note_on(0, 60, 100, delta: 0) +
                        note_off(0, 60, delta: 480) +
                        note_on(0, 64, 100, delta: 0) +
                        note_off(0, 64, delta: 480) +
                        end_of_track(delta: 0)
    music_track = build_track(music_track_bytes)

    header + tempo_track + music_track
  end

  def build_invalid_midi
    "NOT_MIDI_DATA_AT_ALL"
  end

  def fixture_io(binary_string)
    StringIO.new(binary_string, "rb")
  end
end
