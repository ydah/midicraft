# frozen_string_literal: true

RSpec.describe Midicraft::NoteUtil do
  describe ".name_to_number" do
    it "converts C4 to 60" do
      expect(described_class.name_to_number("C4")).to eq(60)
    end

    it "converts C#4 to 61" do
      expect(described_class.name_to_number("C#4")).to eq(61)
    end

    it "converts Db3 to 49" do
      expect(described_class.name_to_number("Db3")).to eq(49)
    end

    it "converts A4 to 69" do
      expect(described_class.name_to_number("A4")).to eq(69)
    end

    it "converts C-1 to 0 (lowest MIDI note)" do
      expect(described_class.name_to_number("C-1")).to eq(0)
    end

    it "converts G9 to 127 (highest MIDI note)" do
      expect(described_class.name_to_number("G9")).to eq(127)
    end

    it "converts E4 to 64" do
      expect(described_class.name_to_number("E4")).to eq(64)
    end

    it "converts F#2 to 42" do
      expect(described_class.name_to_number("F#2")).to eq(42)
    end

    it "converts Bb4 to 70" do
      expect(described_class.name_to_number("Bb4")).to eq(70)
    end

    it "handles double sharp C##4 as 62" do
      expect(described_class.name_to_number("C##4")).to eq(62)
    end

    it "handles double flat Dbb4 as 60" do
      expect(described_class.name_to_number("Dbb4")).to eq(60)
    end

    it "handles lowercase note names" do
      expect(described_class.name_to_number("c4")).to eq(60)
    end

    it "raises InvalidNoteError for out-of-range notes above 127" do
      expect { described_class.name_to_number("G#9") }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises InvalidNoteError for invalid note name" do
      expect { described_class.name_to_number("X4") }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises InvalidNoteError for empty string" do
      expect { described_class.name_to_number("") }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises InvalidNoteError for nonsense input" do
      expect { described_class.name_to_number("hello") }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises InvalidNoteError for B-1" do
      expect { described_class.name_to_number("B-1") }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "converts B0 to 23" do
      expect(described_class.name_to_number("B0")).to eq(23)
    end

    it "converts A0 to 21 (piano lowest)" do
      expect(described_class.name_to_number("A0")).to eq(21)
    end

    it "converts C8 to 108 (piano highest)" do
      expect(described_class.name_to_number("C8")).to eq(108)
    end

    it "converts Gb5 to 78" do
      expect(described_class.name_to_number("Gb5")).to eq(78)
    end
  end

  describe ".number_to_name" do
    it "converts 60 to C4" do
      expect(described_class.number_to_name(60)).to eq("C4")
    end

    it "converts 61 to C#4 with default sharp notation" do
      expect(described_class.number_to_name(61)).to eq("C#4")
    end

    it "converts 61 to Db4 with flat option" do
      expect(described_class.number_to_name(61, flat: true)).to eq("Db4")
    end

    it "converts 0 to C-1" do
      expect(described_class.number_to_name(0)).to eq("C-1")
    end

    it "converts 127 to G9" do
      expect(described_class.number_to_name(127)).to eq("G9")
    end

    it "converts 69 to A4" do
      expect(described_class.number_to_name(69)).to eq("A4")
    end

    it "raises InvalidNoteError for negative number" do
      expect { described_class.number_to_name(-1) }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises InvalidNoteError for number above 127" do
      expect { described_class.number_to_name(128) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe ".frequency" do
    it "returns 440.0 for A4 (MIDI 69)" do
      expect(described_class.frequency(69)).to be_within(0.01).of(440.0)
    end

    it "returns ~261.63 for C4 (MIDI 60)" do
      expect(described_class.frequency(60)).to be_within(0.01).of(261.63)
    end

    it "accepts note name string" do
      expect(described_class.frequency("A4")).to be_within(0.01).of(440.0)
    end

    it "raises for out-of-range number" do
      expect { described_class.frequency(128) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end

  describe ".from_frequency" do
    it "returns 69 for 440 Hz" do
      expect(described_class.from_frequency(440.0)).to eq(69)
    end

    it "returns 60 for ~261.63 Hz" do
      expect(described_class.from_frequency(261.63)).to eq(60)
    end

    it "rounds to nearest MIDI note" do
      expect(described_class.from_frequency(442.0)).to eq(69)
    end

    it "raises for zero frequency" do
      expect { described_class.from_frequency(0) }.to raise_error(Midicraft::InvalidNoteError)
    end

    it "raises for negative frequency" do
      expect { described_class.from_frequency(-100) }.to raise_error(Midicraft::InvalidNoteError)
    end
  end
end
