# frozen_string_literal: true

RSpec.describe Midicraft::Measure do
  it "checks if event is in range" do
    measure = described_class.new(1, 0, 480, 4, 2, 24)
    event = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 100)
    expect(measure.contains_event?(event)).to be(true)
  end
end

RSpec.describe Midicraft::Measures do
  it "returns measure for event and MBT" do
    measures = described_class.new(960, 480)
    measures << Midicraft::Measure.new(1, 0, 1920, 4, 2, 24)

    event = Midicraft::Events::NoteOn.new(channel: 0, pitch: 60, absolute_time: 480)
    expect(measures.measure_for_event(event).measure_number).to eq(1)
    expect(measures.to_mbt(event)).to eq("1:02:000")
  end
end
