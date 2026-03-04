# frozen_string_literal: true

RSpec.describe Midicraft::IO::Writer do
  describe "#write" do
    it "writes a valid MIDI header" do
      seq = Midicraft::Sequence.new(format: 1, ppqn: 480)
      seq.add_track
      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind
      expect(output.read(4)).to eq("MThd")
      expect(output.read(4).unpack1("N")).to eq(6)
      expect(output.read(2).unpack1("n")).to eq(1)
      expect(output.read(2).unpack1("n")).to eq(1)
      expect(output.read(2).unpack1("n")).to eq(480)
    end

    it "writes MTrk chunks" do
      seq = Midicraft::Sequence.new(format: 0, ppqn: 480)
      track = seq.add_track
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, velocity: 100, absolute_time: 0))
      track.add(Midicraft::Events::NoteOff.new(channel: 0, pitch: 60, absolute_time: 480))
      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind
      output.read(14)
      expect(output.read(4)).to eq("MTrk")
    end

    it "auto-creates track 0 for format 1 when first track contains channel events" do
      seq = Midicraft::Sequence.new(format: 1, ppqn: 480)
      track = seq.add_track(name: "Music")
      track.add(Midicraft::Events::Note.new(60, duration: 240, start_time: 0))

      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind

      output.read(10)
      track_count = output.read(2).unpack1("n")
      expect(track_count).to eq(2)

      output.rewind
      reread = Midicraft::IO::Reader.new.read(output)
      tempo_track_events = reread.tracks[0].events
      expect(tempo_track_events.any? { |e| e.is_a?(Midicraft::Events::Meta::Tempo) }).to be(true)
      expect(tempo_track_events.any? { |e| e.is_a?(Midicraft::Events::Meta::TimeSignature) }).to be(true)
    end

    it "auto-appends EndOfTrack" do
      seq = Midicraft::Sequence.new
      seq.add_track
      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind
      data = output.read
      expect(data).to include("\xFF\x2F\x00".b)
    end

    it "expands Note events into NoteOn/NoteOff pairs" do
      seq = Midicraft::Sequence.new(format: 0)
      track = seq.add_track
      track.add(Midicraft::Events::Note.new(60, velocity: 100, channel: 0, duration: 480, start_time: 0))
      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind
      seq2 = Midicraft::IO::Reader.new.read(output)
      events = seq2.tracks[0].events
      note_ons = events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
      note_offs = events.select { |e| e.is_a?(Midicraft::Events::NoteOff) }
      expect(note_ons.size).to eq(1)
      expect(note_offs.size).to eq(1)
      expect(note_offs[0].absolute_time).to eq(480)
    end

    it "supports NoteOff optimization as NoteOn velocity 0" do
      seq = Midicraft::Sequence.new(format: 0)
      track = seq.add_track
      track.add(Midicraft::Events::Note.new(60, velocity: 100, channel: 0, duration: 480, start_time: 0))

      output = StringIO.new(String.new, "w+b")
      described_class.new(seq, note_off_as_note_on_zero: true).write(output)
      output.rewind
      raw = output.read

      track_pos = raw.index("MTrk")
      track_len = raw.byteslice(track_pos + 4, 4).unpack1("N")
      track_data = raw.byteslice(track_pos + 8, track_len).bytes

      has_note_on_zero = track_data.each_cons(3).any? { |a, b, c| a == 0x90 && b == 60 && c == 0 }
      has_note_off_status = track_data.each_cons(3).any? { |a, b, _c| a == 0x80 && b == 60 }
      expect(has_note_on_zero).to be(true)
      expect(has_note_off_status).to be(false)
    end

    it "supports running status optimization" do
      seq = Midicraft::Sequence.new(format: 0, ppqn: 480)
      track = seq.add_track
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, velocity: 100, absolute_time: 0))
      track.add(Midicraft::Events::NoteOn.new(channel: 0, pitch: 64, velocity: 100, absolute_time: 0))
      track.add(Midicraft::Events::NoteOff.new(channel: 0, pitch: 60, velocity: 0, absolute_time: 480))
      track.add(Midicraft::Events::NoteOff.new(channel: 0, pitch: 64, velocity: 0, absolute_time: 480))

      normal = StringIO.new(String.new, "w+b")
      optimized = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(normal)
      described_class.new(seq, running_status: true).write(optimized)

      expect(optimized.string.bytesize).to be < normal.string.bytesize

      optimized.rewind
      reread = Midicraft::IO::Reader.new.read(optimized)
      note_ons = reread.tracks[0].events.select { |e| e.is_a?(Midicraft::Events::NoteOn) }
      expect(note_ons.size).to eq(2)
    end

    it "writes SysEx events with VLQ length and round-trips data correctly" do
      seq = Midicraft::Sequence.new
      track = seq.add_track
      track.add(Midicraft::Events::SysEx.new(data: [0x7D, 0x01], absolute_time: 0))

      output = StringIO.new(String.new, "w+b")
      described_class.new(seq).write(output)
      output.rewind
      reread = Midicraft::IO::Reader.new.read(output)

      sysex = reread.tracks[0].events.find { |e| e.is_a?(Midicraft::Events::SysEx) }
      expect(sysex.data).to eq([0x7D, 0x01])
    end

    describe "VLQ encoding" do
      let(:writer) { described_class.new(Midicraft::Sequence.new) }

      it "encodes 0 as [0]" do
        expect(writer.send(:encode_vlq, 0)).to eq([0])
      end

      it "encodes 127 as [127]" do
        expect(writer.send(:encode_vlq, 127)).to eq([127])
      end

      it "encodes 128 as [0x81, 0x00]" do
        expect(writer.send(:encode_vlq, 128)).to eq([0x81, 0x00])
      end

      it "encodes 480 as [0x83, 0x60]" do
        expect(writer.send(:encode_vlq, 480)).to eq([0x83, 0x60])
      end

      it "encodes 16383 as [0xFF, 0x7F]" do
        expect(writer.send(:encode_vlq, 16383)).to eq([0xFF, 0x7F])
      end
    end

    it "writes to a file path" do
      seq = Midicraft::Sequence.new
      seq.add_track
      tmpfile = File.join(Dir.tmpdir, "midicraft_test_#{Process.pid}.mid")
      begin
        described_class.new(seq).write(tmpfile)
        expect(File.exist?(tmpfile)).to be true
        expect(File.size(tmpfile)).to be > 0
      ensure
        File.delete(tmpfile) if File.exist?(tmpfile)
      end
    end
  end
end
