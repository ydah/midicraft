# frozen_string_literal: true

RSpec.describe Midicraft::Events::Meta::Tempo do
  describe ".from_bpm" do
    it "creates tempo from BPM" do
      tempo = described_class.from_bpm(120)
      expect(tempo.bpm).to eq(120.0)
    end
  end

  describe "#bpm" do
    it "returns BPM from mpq" do
      tempo = described_class.new(mpq: 500_000)
      expect(tempo.bpm).to eq(120.0)
    end
  end

  describe "#bpm=" do
    it "updates mpq from BPM" do
      tempo = described_class.new
      tempo.bpm = 140
      expect(tempo.mpq).to eq(60_000_000 / 140)
    end
  end

  describe "#data" do
    it "returns 3-byte microseconds per quarter" do
      tempo = described_class.new(mpq: 500_000)
      expect(tempo.data).to eq([0x07, 0xA1, 0x20])
    end
  end

  describe "#to_bytes" do
    it "includes meta event header" do
      tempo = described_class.new(mpq: 500_000)
      bytes = tempo.to_bytes
      expect(bytes[0]).to eq(0xFF)
      expect(bytes[1]).to eq(0x51)
      expect(bytes[2]).to eq(3)
    end
  end

  describe "#meta_type" do
    it "is 0x51" do
      expect(described_class.new.meta_type).to eq(0x51)
    end
  end
end
