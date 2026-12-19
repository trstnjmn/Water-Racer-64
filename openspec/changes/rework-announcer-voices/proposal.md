# Proposal

## Why

The announcer voices are an authored asset set that grew incrementally: there are overlapping numbered lines, a file explicitly marked as possibly wrong speed, and voice cues mapped ad hoc to cover, selection, countdown, goal and result states. The set needs a deliberate pass so every in-game cue sounds consistent and no questionable asset is left in the rotation.

## What Changes

- Review and curate the announcer/instructor voice set; replace or remove the possibly-wrong-speed asset and any duplicate or inconsistent lines.
- Define a stable voice-cue mapping per game state, with consistent loudness relative to SFX and music ducking.
- Keep the existing delayed startup voice, random pre-race line and instructor/selection cue behavior, but source them from the curated set.
- Extend smoke checks to assert the curated set, its volume level and the cue mapping.
- **Out of scope:** new voice recording/licensing decisions, new languages, synthesized speech, music changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `audio-system`: the startup/announcer voice requirement gains curated-set, loudness and mapping constraints, and a new voice-cue coverage requirement is added.

## Impact

- Files: `assets/audio/voices/*`, `src/audio/audio_manager.gd`, `src/game/game_root.gd`, `src/ui/cover_splash.gd`, `src/ui/watercraft_select.gd`, `tests/smoke.gd`, `assets/audio/voices/VOICES.md`, `assets/audio/SOURCES.md`.
- Asset replacements require explicit approval per the project's scoped-edit guardrail; `.glb`/scene files are unaffected.
- Export presets must continue to include startup and watercraft-select voice assets.
