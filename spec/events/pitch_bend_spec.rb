# frozen_string_literal: true

RSpec.describe Midicraft::Events::PitchBend do
  describe "#initialize" do
    it "accepts value within 14-bit range" do
      event = described_class.new(channel: 0, value: 16_383)
      expect(event.value).to eq(16_383)
    end

    it "raises for value above 16383" do
      expect { described_class.new(channel: 0, value: 16_384) }
        .to raise_error(Midicraft::ValidationError)
    end

    it "raises for value below 0" do
      expect { described_class.new(channel: 0, value: -1) }
        .to raise_error(Midicraft::ValidationError)
    end

    it "raises for out-of-range channel" do
      expect { described_class.new(channel: 20, value: 8192) }
        .to raise_error(Midicraft::ValidationError)
    end
  end

  describe "#to_bytes" do
    it "encodes value into LSB and MSB" do
      event = described_class.new(channel: 0, value: 8192)
      expect(event.to_bytes).to eq([0xE0, 0x00, 0x40])
    end
  end
end
