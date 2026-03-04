# frozen_string_literal: true

RSpec.describe Midicraft::Sequence do
  let(:seq) { described_class.new }

  describe "#initialize" do
    it "defaults to format 1 with ppqn 480" do
      expect(seq.format).to eq(1)
      expect(seq.ppqn).to eq(480)
    end
  end

  describe "#format=" do
    it "sets valid format" do
      seq.format = 0
      expect(seq.format).to eq(0)
    end

    it "raises for invalid format" do
      expect { seq.format = 3 }.to raise_error(Midicraft::ValidationError)
    end
  end

  describe "#add_track" do
    it "adds a new track" do
      track = seq.add_track(name: "Test")
      expect(seq.tracks.size).to eq(1)
      expect(track.name).to eq("Test")
    end

    it "yields the track to a block" do
      seq.add_track do |t|
        t.add(Midicraft::Events::Note.new(60))
      end
      expect(seq.tracks[0].events.size).to eq(1)
    end
  end

  describe "#read" do
    it "loads data into the existing sequence instance" do
      io = fixture_io(build_minimal_format1_midi)
      result = seq.read(io)

      expect(result).to equal(seq)
      expect(seq.format).to eq(1)
      expect(seq.ppqn).to eq(480)
      expect(seq.tracks.size).to eq(2)
    end

    it "forwards progress callback" do
      io = fixture_io(build_minimal_format1_midi)
      progress = []

      seq.read(io) { |current, total| progress << [current, total] }
      expect(progress).to eq([[1, 2], [2, 2]])
    end
  end

  describe "#tempo / #tempo=" do
    it "defaults to 120 BPM" do
      expect(seq.tempo).to eq(120.0)
    end

    it "sets tempo with auto-created tempo track" do
      seq.tempo = 140
      expect(seq.tempo).to be_within(0.1).of(140.0)
      expect(seq.tracks.size).to eq(1)
    end
  end

  describe "#time_signature / #time_signature=" do
    it "defaults to [4, 4]" do
      expect(seq.time_signature).to eq([4, 4])
    end

    it "sets time signature" do
      seq.time_signature = [3, 4]
      expect(seq.time_signature).to eq([3, 4])
    end
  end

  describe "#name / #name=" do
    it "sets and gets name via tempo track" do
      seq.name = "My Song"
      expect(seq.name).to eq("My Song")
    end
  end

  describe "#duration_ticks" do
    it "returns 0 for empty sequence" do
      expect(seq.duration_ticks).to eq(0)
    end

    it "returns max absolute_time across tracks" do
      track = seq.add_track
      track.add(Midicraft::Events::Note.new(60, start_time: 1920, duration: 480))
      expect(seq.duration_ticks).to eq(2400)
    end
  end

  describe "#duration_seconds" do
    it "calculates seconds from tempo" do
      seq.tempo = 120
      track = seq.add_track
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 960))
      expect(seq.duration_seconds).to be_within(0.01).of(1.0)
    end
  end

  describe "#to_format0" do
    it "merges tracks into a single track" do
      t1 = seq.add_track
      t1.add(Midicraft::Events::Note.new(60, start_time: 0))
      t2 = seq.add_track
      t2.add(Midicraft::Events::Note.new(64, start_time: 480))
      f0 = seq.to_format0
      expect(f0.format).to eq(0)
      expect(f0.tracks.size).to eq(1)
      expect(f0.tracks[0].events.size).to eq(2)
    end
  end

  describe "#to_format1" do
    it "returns a format 1 copy" do
      seq.format = 0
      track = seq.add_track
      track.add(Midicraft::Events::Note.new(60))
      f1 = seq.to_format1
      expect(f1.format).to eq(1)
    end
  end

  describe "#dup" do
    it "creates a deep copy" do
      track = seq.add_track(name: "Test")
      track.add(Midicraft::Events::Note.new(60))
      copy = seq.dup
      copy.tracks[0].notes.transpose!(12)
      expect(seq.tracks[0].notes.first.pitch).to eq(60)
    end
  end

  describe "#write" do
    it "supports writer optimization options" do
      seq.format = 0
      track = seq.add_track
      track.add(Midicraft::Events::Note.new(60, duration: 480, start_time: 0))

      output = StringIO.new(String.new, "w+b")
      seq.write(output, running_status: true, note_off_as_note_on_zero: true)
      output.rewind

      reread = Midicraft::IO::Reader.new.read(output)
      note_ons = reread.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
      note_offs = reread.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOff) }
      expect(note_ons.size).to eq(1)
      expect(note_offs.size).to eq(1)
    end
  end
end
