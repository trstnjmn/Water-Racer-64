# Design

## Context

See `proposal.md` for motivation. `WatercraftSelect` builds a shell, per-slot card rows, per-player panels for split modes and a `WatercraftPreview` with its own `SubViewport`, three rider meshes, animated water, highlight ring and labels. `GameRoot` opens the screen with slot list and split flag, then applies stored `MatchSettings.watercraft_slots` to the hulls. Selection currently emits `confirmed` when every player is ready.

## Goals / Non-Goals

**Goals:** make the preview the single selection surface, keep per-player readiness gating for all multiplayer modes, and preserve pause, persistence, localization and audio behavior.

**Non-Goals:** new rider models, new match modes, changing the 3D preview's water/shader technique, or online multiplayer.

## Decisions

1. **Reuse the preview viewport as an input target.** Alternative: a separate 3D picker scene; rejected because a second world would duplicate water, models and rendering cost.
2. **Keep the existing `confirmed`/`cancelled` signals** and the stored slot array. Alternative: new signal per player; rejected because `GameRoot` already gates on all-ready and this change is about input, not wiring.
3. **Per-player panels stay as 3D areas**, dropping their text card rows. Their own input device and pad channel remain the readiness mechanism.
4. **Stick latch threshold (`STICK_SELECT_THRESHOLD = 0.55`) is reused** for left/right movement; mouse hover/click maps onto the same highlight index.
5. **A/click both select and confirm.** Alternative: two-step (A selects, Start confirms); rejected because the user explicitly wants the race to start on A or click.
6. **A confirmed player stays editable until the match starts.** They can change their highlighted choice; readiness is re-evaluated from the latest choice. Alternative: freeze the choice on confirmation; rejected by the user's decision.
7. **B/back cancels readiness first.** If the player is not ready, B returns to the main menu. Alternative: always return to main menu; rejected by the user's decision.

## Risks / Trade-offs

- [Mouse hit-testing inside a `SubViewport` can be ambiguous] → Use the viewport's GUI/input mapping and verify with headless checks that a click resolves to the intended model index.
- [Removing text cards breaks localization tests] → Keep preview labels localized and update smoke checks for the new surface.
- [Multiple players on one keyboard] → Keep the existing per-view pad channels; keyboard arrows apply to the active player's area only.
- [Preview must stop rendering when closed] → Preserve the existing teardown assertion in the smoke suite.

## Migration Plan

1. Change the selection shell to build one 3D area per human player and remove card rows.
2. Add highlight-index movement for stick/keyboard and pointer hover/click.
3. Route A/click to the readiness path; keep all-ready gating.
4. Update localization keys, both smoke suites, and run `openspec validate` plus both suites.
5. Rollback: restore the card-row builder; the stored slot array and signal contract are unchanged.

## Open Questions

None that affect these specs; readiness editing and back behavior are decided above.
