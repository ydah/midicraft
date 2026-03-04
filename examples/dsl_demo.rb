# frozen_string_literal: true

require "midicraft"

seq = Midicraft.build(tempo: 140, ppqn: 480, time_signature: [4, 4]) do
  track "Lead", instrument: :electric_guitar_clean, channel: 0 do
    # Basic notes
    note "C4", velocity: 100, duration: :quarter
    note "E4", velocity: 100, duration: :quarter

    # Chord
    chord ["C4", "E4", "G4"], velocity: 80, duration: :half

    # Rest
    rest :quarter

    # Control change
    control :volume, 100
    control :pan, 64

    # Repeat pattern
    repeat 4 do
      note "C4", duration: :eighth
      note "E4", duration: :eighth
    end

    # Absolute position
    at_tick 1920 do
      note "G4", duration: :quarter
    end

    # Velocity block
    velocity 60 do
      note "A4", duration: :quarter
      note "B4", duration: :quarter
    end
  end

  track "Bass", instrument: :acoustic_bass, channel: 1 do
    repeat 4 do
      note "C2", velocity: 90, duration: :half
      note "G2", velocity: 90, duration: :half
    end
  end
end

seq.write("dsl_demo.mid")
puts "Wrote dsl_demo.mid"
puts "  Tracks: #{seq.tracks.size}"
puts "  Duration: #{seq.duration_seconds.round(2)} seconds"
