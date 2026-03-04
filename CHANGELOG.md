# Changelog

## [0.1.0] - 2026-03-04

### Added

- Initial release of Midicraft
- **MIDI File I/O**: Read and write Standard MIDI Files (Format 0 and Format 1)
- **DSL Builder**: `Midicraft.build` for declaratively constructing MIDI sequences
- **Note Name Support**: Human-readable note names (`"C4"`, `:c4`, `"Db3"`) with MIDI number conversion
- **Unified Note Events**: `Note` class managing NoteOn/NoteOff pairs with duration
- **Duration System**: Symbol (`:quarter`), String (`"4n"`), dotted, triplet, and numeric durations
- **NoteCollection**: Chainable operations — `transpose`, `quantize`, `velocity_scale`, `humanize`, `filter`
- **Non-destructive Transforms**: `dup` and `transform` for immutable workflows
- **GM Constants**: Full General MIDI patch names, drum map, and CC constants
- **Track Management**: Enumerable tracks with auto-managed name, instrument, merge, and transform
- **Sequence Operations**: Format conversion (`to_format0`/`to_format1`), duration calculation
- **Validation**: `ParseError`, `ValidationError`, `InvalidNoteError` for robust error handling
