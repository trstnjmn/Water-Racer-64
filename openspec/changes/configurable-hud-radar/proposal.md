# Proposal

## Why

The field overview (radar/minimap) in the bottom left shows a pad-count caption like `PADS 12/12` that adds no value during play, and the overview cannot be turned off. The player wants the caption gone and an options toggle for the whole radar.

## What Changes

- Remove the pad-count caption from the radar; pad state stays visible through the radar's pad markers.
- Add an options control to show/hide the field overview, applied live and persisted.
- Keep score, clock, team markers, weather icon and all other HUD elements when the radar is hidden.
- Add smoke checks for the missing caption, live toggle, persistence and unaffected HUD elements.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ui-shell`: HUD information requirement changes to drop the pad-count caption and gains a radar visibility option.
- `settings-and-persistence`: add a persisted HUD visibility setting requirement.

## Impact

- Files: `src/ui/hud_radar.gd`, `src/ui/match_hud.gd`, `src/ui/options_panel.gd`, `src/ui/match_settings.gd`, `src/core/settings_store.gd`, `src/ui/wl_i18n.gd`, `tests/smoke.gd`.
- The radar geometry caching and per-frame update avoidance stay unchanged.
