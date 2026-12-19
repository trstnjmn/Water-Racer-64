# Proposal

## Why

The options screen has grown into one long list of controls (audio, weather, time of day, gimmicks, graphics, camera, controller, updates, input remapping). It is hard to scan and the only way back is a dedicated button. The player wants sensible submenus in tabs and gamepad B to go back.

## What Changes

- Split options into tabbed groups (e.g. Audio, Game, Graphics & Camera, Controls, System) with one visible group at a time.
- Make gamepad B (and Esc / keyboard back) close the options screen and return to the calling menu.
- Keep all existing controls, live-apply behavior, persistence and localization.
- Add focus handling for tab switches so no hidden tab keeps a focused control.
- Style tab headers with the shared palette/fonts/frame style instead of the engine default, and let LB/RB switch tabs with wrap-around.
- Make classic controller navigation a lasting project rule: D-pad/stick moves focus, A accepts, B goes back, LB/RB switches tabs; no menu control may require mouse or keyboard.
- Extend smoke checks for tab switching, B-back, LB/RB and focus hygiene.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ui-shell`: options screen requirement gains tabbed groups and back navigation; a dedicated gamepad-back requirement is added.

## Impact

- Files: `src/ui/options_screen.gd`, `src/ui/options_panel.gd`, `src/ui/input_remap_panel.gd`, `src/ui/wl_i18n.gd`, `src/game/game_root.gd`, `tests/smoke.gd`, `docs/DESIGN_SYSTEM.md`.
- Settings storage, `settings_changed` signal and debounced save remain unchanged.
