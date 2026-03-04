# frozen_string_literal: true

RSpec.describe Midicraft::Events::Note do
  describe "#initialize" do
    it "accepts integer pitch" do
      note = described_class.new(60)
      expect(note.pitch).to eq(60)
    end

    it "accepts string pitch" do
      note = described_class.new("C4")
      expect(note.pitch).to eq(60)
    end

    it "accepts symbol pitch" do
      note = described_class.new(:c4)
      expect(note.pitch).to eq(60)
    end

    it "sets default values" do
      note = described_class.new(60)
      expect(note.velocity).to eq(100)
      expect(note.channel).to eq(0)
      expect(note.duration).to eq(480)
      expect(note.start_time).to eq(0)
    end

    it "raises for invalid pitch" do
      expect { described_class.new(128) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe "#name" do
    it "returns human-readable note name" do
      expect(described_class.new(60).name).to eq("C4")
    end
  end

  describe "#octave" do
    it "returns the octave number" do
      expect(described_class.new(60).octave).to eq(4)
    end
  end

  describe "#transpose" do
    it "returns a new note transposed by semitones" do
      note = described_class.new(60)
      transposed = note.transpose(12)
      expect(transposed.pitch).to eq(72)
      expect(note.pitch).to eq(60)
    end

    it "raises for out-of-range result" do
      note = described_class.new(120)
      expect { note.transpose(10) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe "#transpose!" do
    it "mutates the note in-place" do
      note = described_class.new(60)
      note.transpose!(7)
      expect(note.pitch).to eq(67)
    end
  end

  describe "#end_time" do
    it "returns start_time + duration" do
      note = described_class.new(60, start_time: 100, duration: 480)
      expect(note.end_time).to eq(580)
    end
  end

  describe "#to_note_on" do
    it "returns a NoteOn event" do
      note = described_class.new(60, velocity: 100, channel: 1, start_time: 480)
      on = note.to_note_on
      expect(on).to be_a(Midicraft::Events::NoteOn)
      expect(on.pitch).to eq(60)
      expect(on.velocity).to eq(100)
      expect(on.channel).to eq(1)
      expect(on.absolute_time).to eq(480)
    end
  end

  describe "#to_note_off" do
    it "returns a NoteOff event at end_time" do
      note = described_class.new(60, channel: 1, start_time: 480, duration: 240)
      off = note.to_note_off
      expect(off).to be_a(Midicraft::Events::NoteOff)
      expect(off.pitch).to eq(60)
      expect(off.channel).to eq(1)
      expect(off.absolute_time).to eq(720)
    end
  end

  describe "#dup" do
    it "creates a deep copy" do
      note = described_class.new(60, velocity: 80, channel: 2)
      copy = note.dup
      copy.transpose!(12)
      expect(note.pitch).to eq(60)
      expect(copy.pitch).to eq(72)
    end
  end
end
