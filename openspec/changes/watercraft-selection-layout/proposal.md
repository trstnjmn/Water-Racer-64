# Proposal

## Why

The watercraft selection screen still shows the "Wähle dein Fahrzeug für das Rennen" subtitle and splits the view into a small 3D preview on the left and an empty control column on the right with the back button at the bottom. The player wants a cleaner vertical list: title, a much larger selection area, then the buttons below.

## What Changes

- Remove the selection subtitle and its localization key; keep the title.
- Enlarge the 3D selection area (preview render size and frame) so the three rider models dominate the screen.
- Stack the shared selection screen vertically: title, selection area, then the back button (and any other buttons) below it.
- Keep the split-selection panel grid, per-player areas, direct model selection, readiness gating, localization, instructor voice, selection music, world pause and classic controller navigation.
- Extend smoke checks for the removed subtitle, enlarged preview and vertical layout.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `watercraft-selection`: the 3D preview requirement gains a larger dominant area; a vertical layout requirement is added.

## Impact

- Files: `src/ui/watercraft_select.gd`, `src/ui/watercraft_preview.gd`, `src/ui/wl_i18n.gd`, `tests/smoke.gd`, `tests/split_screen_smoke.gd`, `docs/DESIGN_SYSTEM.md`.
- No changes to settings storage, match start wiring or the wave/rider animation logic.
