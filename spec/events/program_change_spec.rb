# frozen_string_literal: true

RSpec.describe Midicraft::Events::ProgramChange do
  describe "#initialize" do
    it "accepts program number" do
      event = described_class.new(channel: 0, program: 10)
      expect(event.program).to eq(10)
    end

    it "accepts GM patch symbol" do
      event = described_class.new(channel: 0, program: :acoustic_grand_piano)
      expect(event.program).to eq(0)
    end

    it "raises for out-of-range program number" do
      expect { described_class.new(channel: 0, program: 128) }
        .to raise_error(Midicraft::ValidationError)
    end

    it "raises for out-of-range channel" do
      expect { described_class.new(channel: -1, program: 0) }
        .to raise_error(Midicraft::ValidationError)
    end
  end

  describe "#to_bytes" do
    it "returns correct MIDI bytes" do
      event = described_class.new(channel: 2, program: 5)
      expect(event.to_bytes).to eq([0xC2, 5])
    end
  end
end
