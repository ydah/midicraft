# frozen_string_literal: true

require "midicraft"

if ARGV.size < 2
  puts "Usage: ruby transpose.rb <input.mid> <semitones>"
  exit 1
end

input_file = ARGV[0]
semitones = ARGV[1].to_i

seq = Midicraft.read(input_file)

seq.tracks.each do |track|
  track.notes.transpose!(semitones)
end

output_file = input_file.sub(/\.mid$/i, "_transposed.mid")
seq.write(output_file)
puts "Transposed #{semitones} semitones -> #{output_file}"
