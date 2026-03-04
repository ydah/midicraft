# frozen_string_literal: true

RSpec.describe Midicraft::Constants::CC do
  describe "named constants" do
    it "defines VOLUME, PAN, and EXPRESSION constants" do
      expect(described_class::VOLUME).to eq(7)
      expect(described_class::PAN).to eq(10)
      expect(described_class::EXPRESSION).to eq(11)
    end
  end

  describe ".number_for" do
    it "resolves symbol to CC number" do
      expect(described_class.number_for(:sustain)).to eq(64)
    end
  end

  describe ".name_for" do
    it "resolves CC number to symbol" do
      expect(described_class.name_for(64)).to eq(:sustain)
    end
  end
end
