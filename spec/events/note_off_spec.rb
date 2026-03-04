# frozen_string_literal: true

RSpec.describe Midicraft::Events::NoteOff do
  describe "#initialize" do
    it "creates with integer pitch" do
      event = described_class.new(channel: 1, pitch: 60, velocity: 64)
      expect(event.channel).to eq(1)
      expect(event.pitch).to eq(60)
      expect(event.velocity).to eq(64)
    end

    it "creates with string pitch" do
      event = described_class.new(channel: 0, pitch: "C4")
      expect(event.pitch).to eq(60)
    end

    it "raises for invalid pitch" do
      expect { described_class.new(channel: 0, pitch: 200) }
        .to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe "#to_bytes" do
    it "returns correct MIDI bytes" do
      event = described_class.new(channel: 2, pitch: 64, velocity: 0)
      expect(event.to_bytes).to eq([0x82, 64, 0])
    end
  end

  describe "#to_s" do
    it "includes note name and channel" do
      event = described_class.new(channel: 0, pitch: 60, absolute_time: 120)
      expect(event.to_s).to include("C4")
      expect(event.to_s).to include("ch=0")
    end
  end
end
