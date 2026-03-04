# frozen_string_literal: true

RSpec.describe Midicraft::Events::KeyPressure do
  it "serializes to key pressure bytes" do
    event = described_class.new(channel: 4, pitch: 67, pressure: 80, absolute_time: 200)
    expect(event.to_bytes).to eq([0xA4, 67, 80])
    expect(event.to_s).to include("pitch=67")
  end
end
