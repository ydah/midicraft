# frozen_string_literal: true

RSpec.describe Midicraft::IO::MIDIFile do
  describe "callback dispatch" do
    it "invokes overridden callbacks while reading" do
      recorder_class = Class.new(described_class) do
        attr_reader :calls

        def initialize
          super()
          @calls = []
        end

        def header(format, ntrks, division)
          @calls << [:header, format, ntrks, division]
        end

        def start_track(_bytes = nil)
          @calls << [:start_track]
        end

        def note_on(chan, note, vel)
          @calls << [:note_on, chan, note, vel]
        end

        def end_track
          @calls << [:end_track]
        end
      end

      reader = recorder_class.new
      reader.read(fixture_io(build_minimal_format0_midi))

      expect(reader.calls.any? { |call| call.first == :header }).to be(true)
      expect(reader.calls.any? { |call| call.first == :note_on }).to be(true)
      expect(reader.calls.count { |call| call.first == :start_track }).to eq(1)
      expect(reader.calls.count { |call| call.first == :end_track }).to eq(1)
    end
  end

  describe Midicraft::IO::SeqReader do
    it "builds a sequence from callbacks" do
      reader = described_class.new
      seq = reader.read(fixture_io(build_minimal_format1_midi))

      expect(seq).to be_a(Midicraft::Sequence)
      expect(seq.format).to eq(1)
      expect(seq.tracks.size).to eq(2)
    end

    it "works as Sequence.reader_class" do
      seq = Midicraft::Sequence.new
      seq.reader_class = described_class

      seq.read(fixture_io(build_minimal_format1_midi))
      expect(seq.tracks.size).to eq(2)
      expect(seq.tracks[1].events.any? { |e| e.is_a?(Midicraft::Events::NoteOn) }).to be(true)
    end
  end

  describe Midicraft::IO::SeqWriter do
    it "writes MIDI and emits progress callbacks" do
      seq = Midicraft::IO::Reader.new.read(fixture_io(build_minimal_format1_midi))
      updates = []

      output = StringIO.new(String.new, "w+b")
      described_class.new(seq) do |track, total, index|
        updates << [track.nil? ? :start : :track, total, index]
      end.write(output)

      output.rewind
      expect(output.read(4)).to eq("MThd")
      expect(updates.first).to eq([:start, seq.tracks.size, 0])
      expect(updates.last[2]).to eq(seq.tracks.size)
    end
  end
end
