# frozen_string_literal: true

require "midicraft"

seq = Midicraft.build(tempo: 120, time_signature: [4, 4]) do
  track "Melody", instrument: :acoustic_grand_piano, channel: 0 do
    note "C4", velocity: 100, duration: :quarter
    note "E4", velocity: 100, duration: :quarter
    note "G4", velocity: 100, duration: :quarter
    note "C5", velocity: 100, duration: :half
    rest :quarter
    chord ["C4", "E4", "G4"], velocity: 80, duration: :whole
  end

  track "Bass", instrument: :acoustic_bass, channel: 1 do
    note "C2", velocity: 90, duration: :half
    note "G2", velocity: 90, duration: :half
    note "C2", velocity: 90, duration: :whole
  end
end

seq.write("output.mid")
puts "Wrote output.mid (#{seq.tracks.size} tracks, #{seq.duration_ticks} ticks)"
