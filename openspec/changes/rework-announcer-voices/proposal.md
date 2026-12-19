# Proposal

## Why

The announcer voices are an authored asset set that grew incrementally: there are overlapping numbered lines, a file explicitly marked as possibly wrong speed, and voice cues mapped ad hoc to cover, selection, countdown, goal and result states. The set needs a deliberate pass so every in-game cue sounds consistent and no questionable asset is left in the rotation.

## What Changes

- Record or source new announcer/instructor voice lines under documented licenses; replace the possibly-wrong-speed asset and any duplicate or inconsistent lines with the new set.
- Define a stable voice-cue mapping per game state, with consistent loudness relative to SFX and music ducking.
- Keep the existing delayed startup voice, random pre-race line and instructor/selection cue behavior, but source them from the curated set.
- Extend smoke checks to assert the curated set, its volume level and the cue mapping.
- **Out of scope:** new languages, synthesized speech, music changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `audio-system`: the startup/announcer voice requirement gains curated-set, loudness and mapping constraints, and a new voice-cue coverage requirement is added.

## Impact

- Files: `assets/audio/voices/*`, `src/audio/audio_manager.gd`, `src/game/game_root.gd`, `src/ui/cover_splash.gd`, `src/ui/watercraft_select.gd`, `tests/smoke.gd`, `assets/audio/voices/VOICES.md`, `assets/audio/SOURCES.md`.
- This change is the explicit approval for new/replaced voice assets under the project's scoped-edit guardrail; source and license of every asset MUST be documented. `.glb`/scene files are unaffected.
- Export presets must continue to include startup and watercraft-select voice assets.
