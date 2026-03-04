# frozen_string_literal: true

RSpec.describe Midicraft::Events::Realtime do
  it "serializes realtime event type" do
    event = described_class.new(type: 0xF8, absolute_time: 10)
    expect(event.to_bytes).to eq([0xF8])
    expect(event.to_s).to include("0xF8")
  end
end
