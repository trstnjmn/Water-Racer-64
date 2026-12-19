# Proposal

## Why

Menu flows grew feature by feature: main menu, mode select, multiplayer setup, watercraft selection, pause, options, results and update dialog each handle focus, back and transitions slightly differently. The player wants a general overhaul that makes navigation consistent and visually nicer.

## What Changes

- Define one navigation model for all menus: same accept/back actions, focus highlighting, breadcrumbs/back target and transition timing.
- Improve visual hierarchy, spacing and motion with more Wave Race 64 arcade color (saturated cyan/orange/sunset accents) while keeping the Blueprint line work and theme components.
- Keep every existing screen reachable and every existing signal contract intact.
- Add smoke checks for navigation parity across menus.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ui-shell`: a unified navigation model requirement is added; menu navigation and transition requirements are tightened.

## Impact

- Files: `src/ui/*.gd`, `src/ui/theme/*`, `src/game/game_root.gd`, `tests/smoke.gd`, `docs/DESIGN_SYSTEM.md` (arcade palette extension).
- No gameplay, physics, audio or settings-storage changes.
