# frozen_string_literal: true

RSpec.describe Midicraft::DSL::SequenceBuilder do
  describe "Midicraft.build" do
    it "creates a sequence with tempo and time signature" do
      seq = Midicraft.build(tempo: 140, time_signature: [3, 4]) do
        track "Melody", channel: 0 do
          note "C4", duration: :quarter
        end
      end
      expect(seq.tempo).to be_within(0.1).of(140.0)
      expect(seq.time_signature).to eq([3, 4])
    end

    it "creates tracks with names" do
      seq = Midicraft.build do
        track "Lead", channel: 0 do
          note "C4", duration: :quarter
        end
        track "Bass", channel: 1 do
          note "C2", duration: :half
        end
      end
      expect(seq.tracks.size).to eq(3)
      expect(seq.tracks[1].name).to eq("Lead")
      expect(seq.tracks[2].name).to eq("Bass")
    end

    it "sets instruments" do
      seq = Midicraft.build do
        track "Piano", instrument: :acoustic_grand_piano, channel: 0 do
          note "C4", duration: :quarter
        end
      end
      expect(seq.tracks[1].instrument).to eq(:acoustic_grand_piano)
    end

    it "handles notes, chords, and rests" do
      seq = Midicraft.build do
        track "Test", channel: 0 do
          note "C4", velocity: 100, duration: :quarter
          rest :quarter
          chord ["C4", "E4", "G4"], velocity: 80, duration: :half
        end
      end
      track = seq.tracks[1]
      notes = track.notes
      expect(notes.size).to eq(4)
      expect(notes[0].start_time).to eq(0)
      expect(notes[1].start_time).to eq(960)
    end

    it "supports repeat" do
      seq = Midicraft.build do
        track "Test", channel: 0 do
          repeat 3 do
            note "C4", duration: :quarter
          end
        end
      end
      expect(seq.tracks[1].notes.size).to eq(3)
    end

    it "round-trips through write and read" do
      seq = Midicraft.build(tempo: 120) do
        track "Melody", instrument: :acoustic_grand_piano, channel: 0 do
          note "C4", velocity: 100, duration: :quarter
          note "E4", velocity: 100, duration: :quarter
        end
      end

      output = StringIO.new(String.new, "w+b")
      seq.write(output)
      output.rewind

      seq2 = Midicraft.read(output)
      expect(seq2.format).to eq(1)
      expect(seq2.ppqn).to eq(480)
      note_events = seq2.tracks[1].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
      expect(note_events.size).to eq(2)
    end
  end
end
