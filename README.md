# Midicraft

A modern, pure Ruby MIDI library for reading and writing Standard MIDI Files (SMF) with an expressive DSL, human-readable note names, and fluent method chaining.

## Features

- **DSL Builder** — Declaratively build MIDI sequences with block syntax
- **Note Name Support** — Use `"C4"`, `:c4`, `"Db3"` instead of raw MIDI numbers
- **Unified Note Events** — `Note` class manages NoteOn/NoteOff pairs with duration
- **Duration Abstraction** — `:quarter`, `:eighth`, `"4n"`, `"8n."`, triplets, and ticks
- **Method Chaining** — `track.notes.transpose(12).quantize(:eighth).velocity_scale(0.8)`
- **Single Require** — `require "midicraft"` loads everything
- **Non-destructive Transforms** — `dup` / `transform` for immutable workflows
- **GM Constants** — Instrument names, drum map, CC names with bidirectional lookup
- **Format 0/1 Support** — Read and write both formats, with format conversion
- **Pluggable I/O Classes** — Swap `reader_class` / `writer_class` for custom parsers/writers
- **Measure/MBT Utilities** — Convert ticks to `Measure:Beat:Tick` via `get_measures`
- **Extended Event Coverage** — PolyPressure, SongPointer/Select, TuneRequest, realtime subclasses

## Installation

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add midicraft
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install midicraft
```

## Quick Start

### Create a MIDI file from scratch

```ruby
require "midicraft"

seq = Midicraft.build(tempo: 120, time_signature: [4, 4]) do
  track "Melody", instrument: :acoustic_grand_piano, channel: 0 do
    note "C4", velocity: 100, duration: :quarter
    note "E4", velocity: 100, duration: :quarter
    note "G4", velocity: 100, duration: :quarter
    note "C5", velocity: 100, duration: :half
    rest :quarter
    chord ["C4", "E4", "G4"], velocity: 80, duration: :whole
  end
end

seq.write("output.mid")
```

### Read and inspect a MIDI file

```ruby
seq = Midicraft.read("input.mid")

seq.tracks.each do |track|
  puts "Track: #{track.name}"
  track.notes.each do |note|
    puts "  #{note.name} ch:#{note.channel} vel:#{note.velocity} dur:#{note.duration}"
  end
end
```

### Edit an existing MIDI file

```ruby
seq = Midicraft.read("input.mid")

# Transpose all notes up one octave
seq.tracks.each { |t| t.notes.transpose!(12) }

# Non-destructive transform
new_track = seq.tracks[1].transform do |t|
  t.notes.transpose(12).quantize(:sixteenth).velocity_scale(0.9)
end

seq.write("output.mid")
```

## API Overview

### Top-level Methods

| Method | Description |
|--------|-------------|
| `Midicraft.build(tempo:, ppqn:, time_signature:, &block)` | Create a new MIDI sequence with DSL |
| `Midicraft.read(path_or_io)` | Read a Standard MIDI File |
| `Midicraft.note_number("C4")` | Convert note name to MIDI number (60) |
| `Midicraft.note_name(60)` | Convert MIDI number to note name ("C4") |
| `seq.reader_class = Midicraft::IO::SeqReader` | Use callback-based reader |
| `seq.writer_class = Midicraft::IO::SeqWriter` | Use writer with progress callbacks |

### DSL Builder

```ruby
Midicraft.build(tempo: 140, ppqn: 480, time_signature: [3, 4]) do
  track "Lead", instrument: :electric_guitar_clean, channel: 0 do
    note "C4", velocity: 100, duration: :quarter
    chord ["C4", "E4", "G4"], velocity: 80, duration: :half
    rest :quarter
    control :volume, 100
    pitch_bend 8192
    repeat(4) { note "C4", duration: :eighth }
    at_tick(1920) { note "G4", duration: :quarter }
    velocity(60) { note "A4", duration: :quarter }
  end
end
```

### Duration Values

| Type | Examples |
|------|----------|
| Symbol | `:whole`, `:half`, `:quarter`, `:eighth`, `:sixteenth` |
| Dotted | `:dotted_quarter`, `:dotted_eighth` |
| Triplet | `:quarter_triplet`, `:eighth_triplet` |
| String | `"1n"`, `"4n"`, `"8n"`, `"4n."` (dotted), `"4nt"` (triplet) |
| Integer | Tick value (e.g., `480`) |
| Float | Quarter note multiplier (e.g., `1.0` = quarter, `0.5` = eighth) |

### Sequence Timing Helpers

| Method | Description |
|------|-------------|
| `seq.note_to_length("dotted quarter triplet")` | Convert symbolic name to quarter-note length |
| `seq.note_to_delta("eighth")` | Convert note length name to ticks |
| `seq.length_to_delta(0.5)` | Convert quarter-note multiplier to ticks |
| `seq.pulses_to_seconds(960)` | Convert ticks to seconds using current tempo |
| `seq.get_measures.to_mbt(event)` | Convert event time to `Measure:Beat:Tick` |

### NoteCollection Methods

| Method | Description |
|--------|-------------|
| `transpose(n)` / `transpose!(n)` | Transpose by semitones |
| `quantize(grid)` / `quantize!(grid)` | Quantize to grid |
| `velocity_scale(factor)` / `velocity_scale!(factor)` | Scale velocities |
| `humanize(timing:, velocity:)` | Add random timing/velocity variation |
| `filter(&block)` | Filter notes by condition |
| `in_range(low, high)` | Filter by pitch range |
| `on_channel(ch)` | Filter by channel |

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
