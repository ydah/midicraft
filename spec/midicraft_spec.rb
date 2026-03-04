# frozen_string_literal: true

RSpec.describe Midicraft do
  it "has a version number" do
    expect(Midicraft::VERSION).not_to be_nil
  end

  describe ".read" do
    it "reads from an IO object" do
      io = fixture_io(build_minimal_format1_midi)
      seq = Midicraft.read(io)
      expect(seq).to be_a(Midicraft::Sequence)
      expect(seq.tracks.size).to eq(2)
    end

    it "reads from a file path" do
      tmpfile = File.join(Dir.tmpdir, "midicraft_read_test_#{Process.pid}.mid")
      begin
        File.binwrite(tmpfile, build_minimal_format1_midi)
        seq = Midicraft.read(tmpfile)
        expect(seq.format).to eq(1)
        expect(seq.ppqn).to eq(480)
      ensure
        File.delete(tmpfile) if File.exist?(tmpfile)
      end
    end

    it "supports progress callback" do
      io = fixture_io(build_minimal_format1_midi)
      progress = []
      Midicraft.read(io) { |current, total| progress << [current, total] }
      expect(progress).to eq([[1, 2], [2, 2]])
    end
  end

  describe ".build" do
    it "creates a complete MIDI sequence" do
      seq = Midicraft.build(tempo: 120, time_signature: [4, 4]) do
        track "Melody", instrument: :acoustic_grand_piano, channel: 0 do
          note "C4", velocity: 100, duration: :quarter
          note "E4", velocity: 100, duration: :quarter
          note "G4", velocity: 100, duration: :quarter
          note "C5", velocity: 100, duration: :half
        end
      end

      expect(seq.format).to eq(1)
      expect(seq.tracks.size).to eq(2)
      expect(seq.tracks[1].notes.size).to eq(4)
    end

    it "end-to-end: build -> write -> read" do
      seq = Midicraft.build(tempo: 120) do
        track "Piano", instrument: :acoustic_grand_piano, channel: 0 do
          note "C4", velocity: 100, duration: :quarter
          note "E4", velocity: 80, duration: :quarter
          rest :quarter
          chord ["C4", "E4", "G4"], velocity: 90, duration: :whole
        end
      end

      output = StringIO.new(String.new, "w+b")
      seq.write(output)
      output.rewind

      seq2 = Midicraft.read(output)
      expect(seq2.format).to eq(1)
      expect(seq2.ppqn).to eq(480)
      note_ons = seq2.tracks[1].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
      expect(note_ons.size).to eq(5)
    end
  end

  describe ".note_number" do
    it "delegates to NoteUtil.name_to_number" do
      expect(Midicraft.note_number("C4")).to eq(60)
    end
  end

  describe ".note_name" do
    it "delegates to NoteUtil.number_to_name" do
      expect(Midicraft.note_name(60)).to eq("C4")
    end
  end
end
