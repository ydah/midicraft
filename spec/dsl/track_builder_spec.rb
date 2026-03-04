# frozen_string_literal: true

RSpec.describe Midicraft::DSL::TrackBuilder do
  let(:sequence) { Midicraft::Sequence.new(ppqn: 480) }
  let(:track) { Midicraft::Track.new(sequence, channel: 0) }
  let(:builder) { described_class.new(track, ppqn: 480) }

  describe "#note" do
    it "adds a Note event and advances cursor" do
      builder.note("C4", velocity: 100, duration: :quarter)
      builder.note("E4", velocity: 100, duration: :quarter)
      notes = track.notes
      expect(notes.size).to eq(2)
      expect(notes[0].start_time).to eq(0)
      expect(notes[1].start_time).to eq(480)
    end

    it "uses default velocity" do
      builder.note("C4", duration: :quarter)
      expect(track.notes.first.velocity).to eq(100)
    end
  end

  describe "#chord" do
    it "adds multiple notes at the same start_time" do
      builder.chord(["C4", "E4", "G4"], velocity: 80, duration: :half)
      notes = track.notes
      expect(notes.size).to eq(3)
      expect(notes.map(&:start_time).uniq).to eq([0])
      expect(notes.map(&:pitch)).to eq([60, 64, 67])
    end

    it "advances cursor by duration" do
      builder.chord(["C4", "E4"], duration: :half)
      builder.note("G4", duration: :quarter)
      expect(track.notes.to_a.last.start_time).to eq(960)
    end
  end

  describe "#rest" do
    it "advances cursor without adding events" do
      builder.rest(:quarter)
      builder.note("C4", duration: :quarter)
      expect(track.notes.first.start_time).to eq(480)
    end
  end

  describe "#control" do
    it "adds a ControlChange event" do
      builder.control(:volume, 100)
      cc = track.events.find { |e| e.is_a?(Midicraft::Events::ControlChange) }
      expect(cc).not_to be_nil
      expect(cc.number).to eq(7)
      expect(cc.value).to eq(100)
    end
  end

  describe "#pitch_bend" do
    it "adds a PitchBend event" do
      builder.pitch_bend(8192)
      pb = track.events.find { |e| e.is_a?(Midicraft::Events::PitchBend) }
      expect(pb).not_to be_nil
      expect(pb.value).to eq(8192)
    end
  end

  describe "#program" do
    it "adds a ProgramChange event" do
      builder.program(:acoustic_grand_piano)
      pc = track.events.find { |e| e.is_a?(Midicraft::Events::ProgramChange) }
      expect(pc).not_to be_nil
      expect(pc.program).to eq(0)
    end
  end

  describe "#repeat" do
    it "repeats block n times" do
      builder.repeat(4) do
        note "C4", duration: :eighth
      end
      expect(track.notes.size).to eq(4)
      expect(track.notes.map(&:start_time)).to eq([0, 240, 480, 720])
    end
  end

  describe "#at_tick" do
    it "moves cursor to absolute tick position" do
      builder.note("C4", duration: :quarter)
      builder.at_tick(1920) do
        note "G4", duration: :quarter
      end
      builder.note("E4", duration: :quarter)
      notes = track.notes
      expect(notes.map(&:start_time)).to include(0, 480, 1920)
    end

    it "restores cursor after block" do
      builder.at_tick(1920) do
        note "G4", duration: :quarter
      end
      builder.note("C4", duration: :quarter)
      expect(track.notes.find { |n| n.pitch == 60 }.start_time).to eq(0)
    end
  end

  describe "#velocity" do
    it "changes default velocity within block" do
      builder.velocity(50) do
        note "C4", duration: :quarter
      end
      builder.note "E4", duration: :quarter
      notes = track.notes
      expect(notes[0].velocity).to eq(50)
      expect(notes[1].velocity).to eq(100)
    end
  end
end
