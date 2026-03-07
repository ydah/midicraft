# frozen_string_literal: true

RSpec.describe Midicraft::Track do
  let(:sequence) { Midicraft::Sequence.new }
  let(:track) { described_class.new(sequence) }

  describe "#name / #name=" do
    it "sets and gets the track name" do
      track.name = "Melody"
      expect(track.name).to eq("Melody")
    end

    it "returns nil when no name set" do
      expect(track.name).to be_nil
    end

    it "updates existing name" do
      track.name = "First"
      track.name = "Second"
      expect(track.name).to eq("Second")
      name_events = track.events.select { |e| e.is_a?(Midicraft::Events::Meta::TrackName) }
      expect(name_events.size).to eq(1)
    end
  end

  describe "#add / #<<" do
    it "adds events sorted by absolute_time" do
      e1 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 480)
      e2 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, absolute_time: 0)
      track.add(e1)
      track << e2
      expect(track.events.map(&:absolute_time)).to eq([0, 480])
    end
  end

  describe "#remove" do
    it "removes an event" do
      event = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60)
      track.add(event)
      track.remove(event)
      expect(track.events).to be_empty
    end
  end

  describe "#each" do
    it "iterates over events" do
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 60))
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 64))
      pitches = track.map { |e| e.pitch }
      expect(pitches).to eq([60, 64])
    end
  end

  describe "#notes" do
    it "returns NoteCollection of Note events only" do
      track.add(Midicraft::Events::Note.new(60, start_time: 0))
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 64))
      track.add(Midicraft::Events::Note.new(67, start_time: 480))
      expect(track.notes).to be_a(Midicraft::NoteCollection)
      expect(track.notes.size).to eq(2)
    end
  end

  describe "#instrument / #instrument=" do
    it "sets instrument by symbol" do
      track.instrument = :acoustic_grand_piano
      expect(track.instrument).to eq(:acoustic_grand_piano)
    end

    it "sets instrument by number" do
      track.instrument = 25
      expect(track.instrument).to eq(:acoustic_guitar_steel)
    end

    it "stores instrument name when string is not a GM patch key" do
      track.instrument = "Lead Vox"
      expect(track.instrument_name).to eq("Lead Vox")
      expect(track.instrument).to eq("Lead Vox")
    end
  end

  describe "#merge" do
    it "merges events from another track" do
      other = described_class.new(sequence)
      track.add(Midicraft::Events::Note.new(60, start_time: 0))
      other.add(Midicraft::Events::Note.new(64, start_time: 480))
      track.merge(other)
      expect(track.notes.size).to eq(2)
    end
  end

  describe "#delete_event" do
    it "removes event and preserves next delta_time" do
      e1 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, delta_time: 120, absolute_time: 120)
      e2 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, delta_time: 240, absolute_time: 360)
      track.instance_variable_get(:@events).push(e1, e2)

      track.delete_event(e1, false)
      expect(track.events).to eq([e2])
      expect(e2.delta_time).to eq(360)
    end
  end

  describe "#ensure_track_end_meta_event" do
    it "keeps one EndOfTrack at the end" do
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 120))
      track.add(Midicraft::Events::Meta::EndOfTrack.new(absolute_time: 0))
      track.add(Midicraft::Events::Meta::EndOfTrack.new(absolute_time: 120))

      track.ensure_track_end_meta_event

      eots = track.events.select { |e| e.is_a?(Midicraft::Events::Meta::EndOfTrack) }
      expect(eots.size).to eq(1)
      expect(track.events.last).to be_a(Midicraft::Events::Meta::EndOfTrack)
    end
  end

  describe "#merge_event_lists" do
    it "returns a sorted merged list" do
      e1 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 480)
      e2 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, absolute_time: 0)
      merged = track.merge_event_lists([e1], [e2])
      expect(merged.map(&:absolute_time)).to eq([0, 480])
    end
  end

  describe "#recalc_times" do
    it "calculates absolute times from delta times" do
      e1 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, delta_time: 0, absolute_time: 0)
      e2 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, delta_time: 480, absolute_time: 0)
      track.instance_variable_get(:@events).push(e1, e2)
      track.recalc_times
      expect(e2.absolute_time).to eq(480)
    end
  end

  describe "#recalc_deltas" do
    it "calculates delta times from absolute times" do
      e1 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 0)
      e2 = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, absolute_time: 480)
      track.add(e1)
      track.add(e2)
      track.recalc_deltas
      expect(e2.delta_time).to eq(480)
    end
  end

  describe "#quantize" do
    it "quantizes absolute_time based events" do
      event = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 250)
      track.add(event)
      track.quantize("eighth")
      expect(event.absolute_time).to eq(240)
    end
  end

  describe "#transpose!" do
    it "transposes note-bearing events in place" do
      note = Midicraft::Events::Note.new(60, start_time: 0)
      note_on = Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, absolute_time: 120)
      note_off = Midicraft::Events::NoteOff.new(channel: 0, pitch: 64, absolute_time: 240)

      track.add(note)
      track.add(note_on)
      track.add(note_off)

      track.transpose!(12)

      expect(note.pitch).to eq(72)
      expect(note_on.pitch).to eq(76)
      expect(note_off.pitch).to eq(76)
    end

    it "does not partially update when any pitch would leave MIDI range" do
      note_on = Midicraft::Events::NoteOn.new(channel: 0, pitch: 120, absolute_time: 0)
      note_off = Midicraft::Events::NoteOff.new(channel: 0, pitch: 120, absolute_time: 120)

      track.add(note_on)
      track.add(note_off)

      expect { track.transpose!(12) }.to raise_error(Midicraft::InvalidNoteError)
      expect(note_on.pitch).to eq(120)
      expect(note_off.pitch).to eq(120)
    end
  end

  describe "#transform" do
    it "returns a new track from block" do
      track.add(Midicraft::Events::Note.new(60, start_time: 0))
      new_track = track.transform do |t|
        t.notes.transpose!(12)
      end
      expect(new_track.notes.first.pitch).to eq(72)
      expect(track.notes.first.pitch).to eq(60)
    end
  end

  describe "#dup" do
    it "creates a deep copy" do
      track.add(Midicraft::Events::Note.new(60, start_time: 0))
      copy = track.dup
      copy.notes.transpose!(12)
      expect(track.notes.first.pitch).to eq(60)
    end
  end
end
