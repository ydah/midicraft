# frozen_string_literal: true

require "midicraft"

if ARGV.empty?
  puts "Usage: ruby quantize.rb <input.mid>"
  exit 1
end

seq = Midicraft.read(ARGV[0])

seq.tracks.each do |track|
  track.notes.quantize!(:sixteenth, ppqn: seq.ppqn)
end

output_file = ARGV[0].sub(/\.mid$/i, "_quantized.mid")
seq.write(output_file)
puts "Quantized to sixteenth notes -> #{output_file}"
