# frozen_string_literal: true

RSpec.describe Midicraft::Events::NoteOn do
  describe "#initialize" do
    it "creates with integer pitch" do
      event = described_class.new(channel: 0, pitch: 60, velocity: 100)
      expect(event.pitch).to eq(60)
      expect(event.channel).to eq(0)
      expect(event.velocity).to eq(100)
    end

    it "creates with string pitch" do
      event = described_class.new(channel: 0, pitch: "C4")
      expect(event.pitch).to eq(60)
    end

    it "creates with symbol pitch" do
      event = described_class.new(channel: 0, pitch: :c4)
      expect(event.pitch).to eq(60)
    end

    it "raises for invalid pitch" do
      expect { described_class.new(channel: 0, pitch: 128) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe "#to_bytes" do
    it "returns correct MIDI bytes for channel 0" do
      event = described_class.new(channel: 0, pitch: 60, velocity: 100)
      expect(event.to_bytes).to eq([0x90, 60, 100])
    end

    it "returns correct MIDI bytes for channel 9" do
      event = described_class.new(channel: 9, pitch: 36, velocity: 127)
      expect(event.to_bytes).to eq([0x99, 36, 127])
    end
  end

  describe "Comparable" do
    it "compares by absolute_time" do
      a = described_class.new(channel: 0, pitch: 60, absolute_time: 0)
      b = described_class.new(channel: 0, pitch: 60, absolute_time: 480)
      expect(a).to be < b
    end
  end
end
