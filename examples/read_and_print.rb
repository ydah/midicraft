# frozen_string_literal: true

require "midicraft"

if ARGV.empty?
  puts "Usage: ruby read_and_print.rb <midi_file>"
  exit 1
end

seq = Midicraft.read(ARGV[0])

puts "Format: #{seq.format}"
puts "PPQN: #{seq.ppqn}"
puts "Tempo: #{seq.tempo} BPM"
puts "Time Signature: #{seq.time_signature.join('/')}"
puts "Duration: #{seq.duration_seconds.round(2)} seconds"
puts "Tracks: #{seq.tracks.size}"
puts

seq.tracks.each_with_index do |track, i|
  puts "--- Track #{i}: #{track.name || '(unnamed)'} ---"
  track.events.each do |event|
    puts "  #{event}"
  end
  puts
end
