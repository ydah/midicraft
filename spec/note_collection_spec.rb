# frozen_string_literal: true

RSpec.describe Midicraft::NoteCollection do
  let(:notes) do
    [
      Midicraft::Events::Note.new(60, velocity: 100, channel: 0, start_time: 0, duration: 480),
      Midicraft::Events::Note.new(64, velocity: 80, channel: 0, start_time: 480, duration: 480),
      Midicraft::Events::Note.new(67, velocity: 90, channel: 1, start_time: 960, duration: 480)
    ]
  end
  let(:collection) { described_class.new(notes) }

  describe "#each" do
    it "iterates over all notes" do
      pitches = collection.map(&:pitch)
      expect(pitches).to eq([60, 64, 67])
    end
  end

  describe "#size" do
    it "returns the number of notes" do
      expect(collection.size).to eq(3)
    end
  end

  describe "#transpose" do
    it "returns a new collection transposed up" do
      transposed = collection.transpose(12)
      expect(transposed.map(&:pitch)).to eq([72, 76, 79])
      expect(collection.map(&:pitch)).to eq([60, 64, 67])
    end
  end

  describe "#transpose!" do
    it "mutates notes in place" do
      collection.transpose!(7)
      expect(collection.map(&:pitch)).to eq([67, 71, 74])
    end
  end

  describe "#quantize" do
    it "quantizes start times to grid" do
      off_notes = [
        Midicraft::Events::Note.new(60, start_time: 10),
        Midicraft::Events::Note.new(64, start_time: 250),
        Midicraft::Events::Note.new(67, start_time: 470)
      ]
      coll = described_class.new(off_notes)
      quantized = coll.quantize(:quarter, ppqn: 480)
      expect(quantized.map(&:start_time)).to eq([0, 480, 480])
      expect(off_notes.map(&:start_time)).to eq([10, 250, 470])
    end
  end

  describe "#quantize!" do
    it "quantizes in place" do
      off_notes = [
        Midicraft::Events::Note.new(60, start_time: 235)
      ]
      coll = described_class.new(off_notes)
      coll.quantize!(:eighth, ppqn: 480)
      expect(off_notes[0].start_time).to eq(240)
    end
  end

  describe "#velocity_scale" do
    it "scales velocities non-destructively" do
      scaled = collection.velocity_scale(0.5)
      expect(scaled.map(&:velocity)).to eq([50, 40, 45])
      expect(collection.map(&:velocity)).to eq([100, 80, 90])
    end

    it "clamps to 0-127 range" do
      scaled = collection.velocity_scale(2.0)
      expect(scaled.map(&:velocity).all? { |v| v <= 127 }).to be true
    end
  end

  describe "#velocity_scale!" do
    it "scales velocities in place" do
      collection.velocity_scale!(0.5)
      expect(collection.map(&:velocity)).to eq([50, 40, 45])
    end
  end

  describe "#filter" do
    it "returns filtered collection" do
      filtered = collection.filter { |n| n.velocity >= 90 }
      expect(filtered.size).to eq(2)
    end
  end

  describe "#in_range" do
    it "filters by pitch range with integers" do
      result = collection.in_range(60, 64)
      expect(result.map(&:pitch)).to eq([60, 64])
    end

    it "filters by pitch range with note names" do
      result = collection.in_range("C4", "E4")
      expect(result.map(&:pitch)).to eq([60, 64])
    end
  end

  describe "#on_channel" do
    it "filters by channel" do
      result = collection.on_channel(0)
      expect(result.size).to eq(2)
    end
  end

  describe "#select" do
    it "returns a NoteCollection" do
      result = collection.select { |n| n.pitch > 60 }
      expect(result).to be_a(described_class)
      expect(result.size).to eq(2)
    end
  end

  describe "#to_a" do
    it "returns an array copy" do
      arr = collection.to_a
      expect(arr).to be_an(Array)
      expect(arr.length).to eq(3)
    end
  end
end
