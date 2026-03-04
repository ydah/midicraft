# frozen_string_literal: true

RSpec.describe Midicraft::Events::ChannelPressure do
  it "serializes to channel pressure bytes" do
    event = described_class.new(channel: 3, pressure: 70, absolute_time: 100)
    expect(event.to_bytes).to eq([0xD3, 70])
    expect(event.to_s).to include("pressure=70")
  end
end
