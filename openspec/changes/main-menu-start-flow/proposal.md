# Proposal

## Why

The main menu currently has a mode selector plus a separate "Match starten" button. The player wants that button gone: picking Training, 1v1 vs. Bot or Multiplayer should lead straight into the watercraft selection instead of requiring a second confirmation click.

## What Changes

- Remove the "Match starten" button from the main menu.
- Make the mode entries direct actions: Training and 1v1 vs. Bot set the mode and open the watercraft selection immediately.
- Multiplayer keeps its setup step (player count, split, human/bot slots) because it determines the selection slots, then opens the selection.
- Remove the "Rocket League trifft Wave Race" subtitle, the "Modus wählen" caption and its icon.
- List the three mode entries vertically as buttons with the same size as resume, options and quit.
- Keep resume, options, quit, focus handling, localization and pre-match audio cues.
- Extend smoke checks for the removed button, direct mode-to-selection flow and multiplayer setup ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `modes-and-roster`: add direct-from-menu mode start behavior.
- `ui-shell`: add a main-menu start-flow requirement.
- `watercraft-selection`: the existing "Selection before every match" requirement is extended to cover main-menu entry points.

## Impact

- Files: `src/ui/main_menu.gd`, `src/ui/mode_select.gd`, `src/game/game_root.gd`, `src/ui/wl_i18n.gd`, `tests/smoke.gd`, `tests/split_screen_smoke.gd`, `docs/DESIGN_SYSTEM.md`.
- `MatchSettings` mode values, `GameRoot._start_match()` and `_open_watercraft_selection()` remain the final path into a match.

## Open Questions

- Should Multiplayer skip its setup screen entirely and open selection with the last-used settings, or keep the setup step? The proposal assumes setup stays.
- Should the mode selector stay as three buttons/cards, or become part of the redesigned menu navigation?
