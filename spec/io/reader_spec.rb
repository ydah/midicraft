# frozen_string_literal: true

RSpec.describe Midicraft::IO::Reader do
  let(:reader) { described_class.new }

  describe "#read" do
    context "with Format 0 MIDI" do
      it "reads header correctly" do
        io = fixture_io(build_minimal_format0_midi)
        seq = reader.read(io)
        expect(seq.format).to eq(0)
        expect(seq.ppqn).to eq(480)
        expect(seq.tracks.size).to eq(1)
      end

      it "reads tempo event" do
        io = fixture_io(build_minimal_format0_midi(bpm: 140))
        seq = reader.read(io)
        tempo = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::Meta::Tempo) }
        expect(tempo).not_to be_nil
        expect(tempo.bpm).to be_within(0.1).of(140.0)
      end

      it "reads NoteOn and NoteOff events" do
        io = fixture_io(build_minimal_format0_midi)
        seq = reader.read(io)
        events = seq.tracks[0].events
        note_ons = events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
        note_offs = events.select { |e| e.is_a?(Midicraft::Events::NoteOff) }
        expect(note_ons.size).to eq(1)
        expect(note_offs.size).to eq(1)
        expect(note_ons[0].pitch).to eq(60)
        expect(note_ons[0].velocity).to eq(100)
      end

      it "reads EndOfTrack" do
        io = fixture_io(build_minimal_format0_midi)
        seq = reader.read(io)
        eot = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::Meta::EndOfTrack) }
        expect(eot).not_to be_nil
      end
    end

    context "with Format 1 MIDI" do
      it "reads multiple tracks" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)
        expect(seq.format).to eq(1)
        expect(seq.tracks.size).to eq(2)
      end

      it "reads track name" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)
        expect(seq.tracks[1].name).to eq("Piano")
      end

      it "reads time signature" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)
        ts = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::Meta::TimeSignature) }
        expect(ts).not_to be_nil
        expect(ts.numerator).to eq(4)
        expect(ts.denominator).to eq(4)
      end

      it "reads program change" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)
        pc = seq.tracks[1].events.find { |e| e.is_a?(Midicraft::Events::ProgramChange) }
        expect(pc).not_to be_nil
        expect(pc.program).to eq(0)
      end

      it "calculates correct absolute times" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)
        note_events = seq.tracks[1].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
        expect(note_events[0].absolute_time).to eq(0)
        expect(note_events[1].absolute_time).to eq(480)
      end
    end

    context "with Running Status" do
      it "handles running status for consecutive same-status events" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = [
          0x00, 0x90, 60, 100,        # NoteOn ch0 C4 vel100
          0x00, 64, 100,              # Running status: NoteOn ch0 E4 vel100
          0x83, 0x60, 60, 0,          # Running status: NoteOn ch0 C4 vel0 (= NoteOff), delta=480
          0x00, 64, 0,                # Running status: NoteOn ch0 E4 vel0
          0x00, 0xFF, 0x2F, 0x00      # EndOfTrack
        ]
        track = build_track(track_bytes)
        io = fixture_io(header + track)
        seq = reader.read(io)
        note_ons = seq.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
        note_offs = seq.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOff) }
        expect(note_ons.size).to eq(2)
        expect(note_offs.size).to eq(2)
      end
    end

    context "with note pairing" do
      it "links NoteOn and NoteOff events" do
        io = fixture_io(build_minimal_format0_midi)
        seq = reader.read(io)
        on = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::NoteOn) }
        off = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::NoteOff) }

        expect(on.off).to eq(off)
        expect(off.on).to eq(on)
      end

      it "auto-closes dangling note-on at track end" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = note_on(0, 60, 100, delta: 0) + end_of_track(delta: 0)
        io = fixture_io(header + build_track(track_bytes))

        seq = reader.read(io)
        note_ons = seq.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
        note_offs = seq.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOff) }

        expect(note_ons.size).to eq(1)
        expect(note_offs.size).to eq(1)
        expect(note_ons.first.off).to eq(note_offs.first)
      end
    end

    context "with extra event types" do
      it "parses instrument name meta event (0x04)" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = [
          0x00, 0xFF, 0x04, 0x05, *"Piano".bytes,
          0x00, 0xFF, 0x2F, 0x00
        ]
        io = fixture_io(header + build_track(track_bytes))

        seq = reader.read(io)
        inst = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::Meta::InstrumentName) }
        expect(inst).not_to be_nil
        expect(inst.text).to eq("Piano")
      end

      it "parses system common and realtime statuses" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = [
          0x00, 0xF2, 0x01, 0x00,
          0x00, 0xF3, 0x05,
          0x00, 0xF6,
          0x00, 0xF8,
          0x00, 0xFF, 0x2F, 0x00
        ]
        io = fixture_io(header + build_track(track_bytes))

        seq = reader.read(io)
        events = seq.tracks[0].events
        expect(events.any? { |e| e.is_a?(Midicraft::Events::SongPointer) }).to be(true)
        expect(events.any? { |e| e.is_a?(Midicraft::Events::SongSelect) }).to be(true)
        expect(events.any? { |e| e.is_a?(Midicraft::Events::TuneRequest) }).to be(true)
        expect(events.any? { |e| e.is_a?(Midicraft::Events::Clock) }).to be(true)
      end
    end

    context "with invalid data" do
      it "raises ParseError for non-MIDI data" do
        io = fixture_io(build_invalid_midi)
        expect { reader.read(io) }.to raise_error(Midicraft::ParseError)
      end

      it "raises ParseError for truncated header" do
        io = fixture_io("MThd\x00")
        expect { reader.read(io) }.to raise_error(Midicraft::ParseError)
      end

      it "warns and best-effort reads when track chunk size is longer than actual data" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = note_on(0, 60, 100, delta: 0) +
                      note_off(0, 60, delta: 480) +
                      end_of_track(delta: 0)
        track_data = track_bytes.pack("C*")
        broken_track = "MTrk" + [track_data.length + 4].pack("N") + track_data
        io = fixture_io(header + broken_track)

        seq = nil
        expect { seq = reader.read(io) }
          .to output(/Track chunk shorter than declared size/).to_stderr
        note_ons = seq.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
        expect(note_ons.size).to eq(1)
      end

      it "warns for non-standard MThd chunk size and continues reading" do
        header = "MThd" + [8].pack("N") + [0, 1, 480].pack("nnn") + "\x00\x00"
        track = build_track(note_on(0, 60, 100, delta: 0) + note_off(0, 60, delta: 480) + end_of_track(delta: 0))
        io = fixture_io(header + track)

        seq = nil
        expect { seq = reader.read(io) }.to output(/Non-standard MThd chunk size/).to_stderr
        expect(seq.tracks.size).to eq(1)
      end
    end

    context "with progress callback" do
      it "calls progress block for each track" do
        io = fixture_io(build_minimal_format1_midi)
        progress = []
        reader.read(io) { |current, total| progress << [current, total] }
        expect(progress).to eq([[1, 2], [2, 2]])
      end
    end

    context "with VLQ encoding" do
      it "decodes single-byte VLQ" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = note_on(0, 60, 100, delta: 0) +
                      note_off(0, 60, delta: 127) +
                      end_of_track(delta: 0)
        track = build_track(track_bytes)
        io = fixture_io(header + track)
        seq = reader.read(io)
        note_off_event = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::NoteOff) }
        expect(note_off_event.absolute_time).to eq(127)
      end

      it "decodes multi-byte VLQ" do
        header = build_header(format: 0, num_tracks: 1, ppqn: 480)
        track_bytes = note_on(0, 60, 100, delta: 0) +
                      note_off(0, 60, delta: 480) +
                      end_of_track(delta: 0)
        track = build_track(track_bytes)
        io = fixture_io(header + track)
        seq = reader.read(io)
        note_off_event = seq.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::NoteOff) }
        expect(note_off_event.absolute_time).to eq(480)
      end
    end

    context "round-trip" do
      it "reads what was written and matches" do
        io = fixture_io(build_minimal_format1_midi)
        seq = reader.read(io)

        output = StringIO.new(String.new, "w+b")
        Midicraft::IO::Writer.new(seq).write(output)
        output.rewind

        seq2 = described_class.new.read(output)
        expect(seq2.format).to eq(seq.format)
        expect(seq2.ppqn).to eq(seq.ppqn)
        expect(seq2.tracks.size).to eq(seq.tracks.size)
      end
    end
  end
end
