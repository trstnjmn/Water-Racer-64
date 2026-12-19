# Design

## Context

See `proposal.md` for motivation. `AudioManager` owns a dedicated announcer player, three pre-race lines, a delayed startup voice timer (3 s, real-time), an instructor voice on watercraft selection and result/win/lose cues. Voice assets live in `assets/audio/voices/` with `VOICES.md` and `assets/audio/SOURCES.md` for credits. The `audio-system` spec currently only asserts the delayed startup voice, cancellation and random pre-race selection.

## Goals / Non-Goals

**Goals:** build the voice set from new recordings or newly sourced licensed lines, establish a cue-to-asset mapping with documented provenance, remove inconsistent assets from rotation, keep loudness and ducking behavior stable, and make the mapping testable headlessly.

**Non-Goals:** adding languages, synthesized speech, changing music, or changing the delayed-start timing.

## Decisions

1. **One documented cue table in `VOICES.md`, resolved at startup.** Alternative considered: hardcoded per-call file paths; rejected because the same line is reused in several states and the wrong-speed asset keeps creeping back.
2. **Keep three random pre-race lines**, sourced from the new set. Alternative: expand to all announcer lines; rejected to preserve the existing smoke contract and variety without rewriting the music/voice mix.
3. **Failed lookup warns instead of substituting.** Alternative: silent fallback; rejected because it hides missing assets during authoring.
4. **New recordings or newly sourced licensed lines are the intended path**; this change explicitly authorizes audio asset changes for the voice set only. Alternative: curating only existing files; rejected by the user's decision for new recordings/new sources.

## Risks / Trade-offs

- [Licensing/attribution of new recordings or external sources] → Require a documented source/license per asset; keep `SOURCES.md`, `CREDITS.md` and `VOICES.md` updated with every new line.
- [Curated set changes startup/selection cues audibly] → Verify all five state-to-cue scenarios in the smoke suite.
- [Headless runs have no audio device] → Assert the mapping and stream properties, not audible output.

## Migration Plan

1. Inventory current voice assets and cues; document the table and provenance gaps.
2. Record or source new lines, replace/remove inconsistent assets, update credits and licenses.
3. Route all cues through the table; keep the real-time startup timer unchanged.
4. Extend smoke checks for mapping, loudness and excluded assets; run both suites.
5. Rollback: revert the cue table to the previous hardcoded paths; assets are additive.

## Open Questions

- Should cue text be localized in German, or stay English as today?
