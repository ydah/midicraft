# frozen_string_literal: true

RSpec.describe Midicraft::Events::ControlChange do
  describe "#initialize" do
    it "accepts integer CC number" do
      cc = described_class.new(channel: 0, number: 7, value: 100)
      expect(cc.number).to eq(7)
      expect(cc.value).to eq(100)
    end

    it "accepts symbol CC name" do
      cc = described_class.new(channel: 0, number: :volume, value: 100)
      expect(cc.number).to eq(7)
    end

    it "raises for unknown CC name" do
      expect { described_class.new(channel: 0, number: :unknown_cc, value: 0) }
        .to raise_error(ArgumentError)
    end

    it "raises for out-of-range CC number" do
      expect { described_class.new(channel: 0, number: 128, value: 0) }
        .to raise_error(Midicraft::ValidationError)
    end

    it "raises for out-of-range CC value" do
      expect { described_class.new(channel: 0, number: 7, value: 200) }
        .to raise_error(Midicraft::ValidationError)
    end

    it "raises for out-of-range channel" do
      expect { described_class.new(channel: 16, number: 7, value: 100) }
        .to raise_error(Midicraft::ValidationError)
    end
  end

  describe "#to_bytes" do
    it "returns correct MIDI bytes" do
      cc = described_class.new(channel: 0, number: 10, value: 64)
      expect(cc.to_bytes).to eq([0xB0, 10, 64])
    end

    it "encodes channel correctly" do
      cc = described_class.new(channel: 5, number: 7, value: 100)
      expect(cc.to_bytes).to eq([0xB5, 7, 100])
    end
  end
end
