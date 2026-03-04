# frozen_string_literal: true

RSpec.describe Midicraft::Duration do
  let(:ppqn) { 480 }

  describe ".resolve" do
    context "with Integer (tick value)" do
      it "returns the integer as-is" do
        expect(described_class.resolve(240, ppqn)).to eq(240)
      end

      it "returns 0 for zero" do
        expect(described_class.resolve(0, ppqn)).to eq(0)
      end
    end

    context "with Float (quarter note multiplier)" do
      it "converts 1.0 to ppqn (quarter note)" do
        expect(described_class.resolve(1.0, ppqn)).to eq(480)
      end

      it "converts 0.5 to half ppqn (eighth note)" do
        expect(described_class.resolve(0.5, ppqn)).to eq(240)
      end

      it "converts 4.0 to whole note" do
        expect(described_class.resolve(4.0, ppqn)).to eq(1920)
      end

      it "converts 2.0 to half note" do
        expect(described_class.resolve(2.0, ppqn)).to eq(960)
      end
    end

    context "with Symbol (note name)" do
      it "resolves :whole to 1920 ticks" do
        expect(described_class.resolve(:whole, ppqn)).to eq(1920)
      end

      it "resolves :half to 960 ticks" do
        expect(described_class.resolve(:half, ppqn)).to eq(960)
      end

      it "resolves :quarter to 480 ticks" do
        expect(described_class.resolve(:quarter, ppqn)).to eq(480)
      end

      it "resolves :eighth to 240 ticks" do
        expect(described_class.resolve(:eighth, ppqn)).to eq(240)
      end

      it "resolves :sixteenth to 120 ticks" do
        expect(described_class.resolve(:sixteenth, ppqn)).to eq(120)
      end

      it "resolves :thirty_second to 60 ticks" do
        expect(described_class.resolve(:thirty_second, ppqn)).to eq(60)
      end

      it "resolves :dotted_quarter to 720 ticks" do
        expect(described_class.resolve(:dotted_quarter, ppqn)).to eq(720)
      end

      it "resolves :dotted_eighth to 360 ticks" do
        expect(described_class.resolve(:dotted_eighth, ppqn)).to eq(360)
      end

      it "resolves :quarter_triplet to 320 ticks" do
        expect(described_class.resolve(:quarter_triplet, ppqn)).to eq(320)
      end

      it "resolves :eighth_triplet to 160 ticks" do
        expect(described_class.resolve(:eighth_triplet, ppqn)).to eq(160)
      end

      it "raises ArgumentError for unknown symbol" do
        expect { described_class.resolve(:unknown, ppqn) }.to raise_error(ArgumentError)
      end
    end

    context "with String (shorthand notation)" do
      it 'resolves "4n" to 480 ticks (quarter)' do
        expect(described_class.resolve("4n", ppqn)).to eq(480)
      end

      it 'resolves "8n" to 240 ticks (eighth)' do
        expect(described_class.resolve("8n", ppqn)).to eq(240)
      end

      it 'resolves "16n" to 120 ticks (sixteenth)' do
        expect(described_class.resolve("16n", ppqn)).to eq(120)
      end

      it 'resolves "1n" to 1920 ticks (whole)' do
        expect(described_class.resolve("1n", ppqn)).to eq(1920)
      end

      it 'resolves "4n." to 720 ticks (dotted quarter)' do
        expect(described_class.resolve("4n.", ppqn)).to eq(720)
      end

      it 'resolves "4nt" to 320 ticks (quarter triplet)' do
        expect(described_class.resolve("4nt", ppqn)).to eq(320)
      end

      it "raises ArgumentError for unknown string" do
        expect { described_class.resolve("xyz", ppqn) }.to raise_error(ArgumentError)
      end
    end

    context "with unsupported type" do
      it "raises ArgumentError" do
        expect { described_class.resolve([], ppqn) }.to raise_error(ArgumentError)
      end
    end

    context "with different ppqn" do
      it "correctly scales for ppqn=96" do
        expect(described_class.resolve(:quarter, 96)).to eq(96)
      end

      it "correctly scales for ppqn=960" do
        expect(described_class.resolve(:eighth, 960)).to eq(480)
      end
    end
  end
end
