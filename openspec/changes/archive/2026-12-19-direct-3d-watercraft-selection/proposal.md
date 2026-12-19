# Proposal

## Why

Selecting a watercraft currently happens through text cards and a separate confirm button, while the 3D preview is only decorative. The player wants to pick the rider directly in the 3D scene by moving the stick left/right and start the race immediately with A or a mouse click, with every multiplayer player confirming readiness first.

## What Changes

- Make the 3D preview the primary selection surface: the three rider models are selectable by moving left/right with stick, keyboard or mouse.
- Remove the text-based card rows and the separate confirm button from the primary flow.
- Pressing gamepad A (or clicking a model) confirms the highlighted choice and starts the match.
- In multiplayer, each human player confirms readiness independently; the match starts only when all confirmed.
- Keep per-slot persistence, localization, instructor voice, selection music and the world-pause behavior.
- Extend both smoke suites to cover direct selection, A/click confirmation and all-players-ready gating.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `watercraft-selection`: choice input, confirmation and preview requirements change from text cards to direct 3D selection with readiness gating.

## Impact

- Files: `src/ui/watercraft_select.gd`, `src/ui/watercraft_preview.gd`, `src/game/game_root.gd`, `src/ui/wl_i18n.gd`, `tests/smoke.gd`, `tests/split_screen_smoke.gd`.
- `MatchSettings` slot choices and `JetSki` variant application stay unchanged.
- Existing split-mode per-panel layout is reused as the per-player 3D selection area.
