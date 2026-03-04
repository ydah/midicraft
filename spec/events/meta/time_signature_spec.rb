# frozen_string_literal: true

RSpec.describe Midicraft::Events::Meta::TimeSignature do
  describe "#initialize" do
    it "defaults to 4/4" do
      ts = described_class.new
      expect(ts.numerator).to eq(4)
      expect(ts.denominator).to eq(4)
    end

    it "accepts custom values" do
      ts = described_class.new(numerator: 3, denominator: 8)
      expect(ts.numerator).to eq(3)
      expect(ts.denominator).to eq(8)
    end
  end

  describe "#denominator_power" do
    it "returns log2 of denominator" do
      expect(described_class.new(denominator: 4).denominator_power).to eq(2)
      expect(described_class.new(denominator: 8).denominator_power).to eq(3)
      expect(described_class.new(denominator: 2).denominator_power).to eq(1)
    end
  end

  describe "#data" do
    it "returns correct 4-byte data for 4/4" do
      ts = described_class.new
      expect(ts.data).to eq([4, 2, 24, 8])
    end

    it "returns correct data for 3/8" do
      ts = described_class.new(numerator: 3, denominator: 8)
      expect(ts.data).to eq([3, 3, 24, 8])
    end
  end

  describe "#meta_type" do
    it "is 0x58" do
      expect(described_class.new.meta_type).to eq(0x58)
    end
  end

  describe "#to_s" do
    it "includes time signature fraction" do
      ts = described_class.new(numerator: 6, denominator: 8)
      expect(ts.to_s).to include("6/8")
    end
  end
end
