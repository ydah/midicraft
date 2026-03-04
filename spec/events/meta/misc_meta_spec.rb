# frozen_string_literal: true

RSpec.describe "Midicraft::Events::Meta misc events" do
  describe Midicraft::Events::Meta::KeySignature do
    it "serializes major and minor key signatures" do
      major = described_class.new(key: 2, scale: :major)
      minor = described_class.new(key: -3, scale: :minor)

      expect(major.data).to eq([2, 0])
      expect(minor.data).to eq([253, 1])
      expect(major.to_s).to include("major")
    end
  end

  describe Midicraft::Events::Meta::Text do
    it "stores text bytes and string form" do
      event = described_class.new(text: "hello", absolute_time: 10)
      expect(event.data).to eq("hello".bytes)
      expect(event.to_s).to include("hello")
    end
  end

  describe Midicraft::Events::Meta::Marker do
    it "stores marker text bytes and string form" do
      event = described_class.new(text: "A")
      expect(event.data).to eq([65])
      expect(event.to_s).to include("Marker")
    end
  end

  describe Midicraft::Events::Meta::CuePoint do
    it "stores cue point text bytes and string form" do
      event = described_class.new(text: "Cue")
      expect(event.data).to eq("Cue".bytes)
      expect(event.to_s).to include("CuePoint")
    end
  end

  describe Midicraft::Events::Meta::Lyric do
    it "stores lyric text bytes and string form" do
      event = described_class.new(text: "la")
      expect(event.data).to eq("la".bytes)
      expect(event.to_s).to include("Lyric")
    end
  end
end
