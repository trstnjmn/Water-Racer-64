# Tasks

## 1. Inventory and curation

- [ ] 1.1 Inventory every voice asset and its current cue; verify `VOICES.md` lists a state-to-cue table with no duplicate or possibly-wrong-speed entries.
- [ ] 1.2 Record or source new licensed lines and replace inconsistent ones; verify every asset has a documented source/license in `VOICES.md`, `SOURCES.md` and `CREDITS.md`.

## 2. Cue mapping

- [ ] 2.1 Route cover, selection, countdown, goal and result cues through the documented table; verify a missing cue emits a warning and no silent substitution occurs in a headless check.
- [ ] 2.2 Keep the 3 s real-time startup timer and cancellation behavior; verify the startup voice and cancel smoke checks still pass.
- [ ] 2.3 Normalize loudness and ducking for the curated set; verify the voices-quieter-than-SFX and repeated-ducking smoke checks pass.

## 3. Verification

- [ ] 3.1 Add smoke checks for the new pre-race lines, documented provenance, excluded asset and cue coverage; verify `tests/smoke.gd` reports OK.
- [ ] 3.2 Run both smoke suites and `openspec validate rework-announcer-voices --strict`; verify all commands exit zero.
