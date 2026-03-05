# frozen_string_literal: true

RSpec.describe "System and extension events" do
  it "serializes PolyPressure" do
    event = Midicraft::Events::PolyPressure.new(channel: 2, pitch: 60, pressure: 70)
    expect(event.to_bytes).to eq([0xA2, 60, 70])
  end

  it "serializes SongPointer" do
    event = Midicraft::Events::SongPointer.new(pointer: 300)
    expect(event.to_bytes).to eq([0xF2, 44, 2])
  end

  it "serializes SongSelect" do
    event = Midicraft::Events::SongSelect.new(song: 9)
    expect(event.to_bytes).to eq([0xF3, 9])
  end

  it "serializes TuneRequest" do
    event = Midicraft::Events::TuneRequest.new
    expect(event.to_bytes).to eq([0xF6])
  end

  it "serializes realtime subclasses" do
    expect(Midicraft::Events::Clock.new.to_bytes).to eq([0xF8])
    expect(Midicraft::Events::Start.new.to_bytes).to eq([0xFA])
    expect(Midicraft::Events::Continue.new.to_bytes).to eq([0xFB])
    expect(Midicraft::Events::Stop.new.to_bytes).to eq([0xFC])
    expect(Midicraft::Events::ActiveSense.new.to_bytes).to eq([0xFE])
  end

  it "stores instrument name meta event text" do
    event = Midicraft::Events::Meta::InstrumentName.new(text: "Piano")
    expect(event.data).to eq("Piano".bytes)
    expect(event.meta_type).to eq(0x04)
  end
end
