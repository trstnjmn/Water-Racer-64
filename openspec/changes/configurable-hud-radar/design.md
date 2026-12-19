# Design

## Context

See `proposal.md` for motivation. `HudRadar` is a procedural minimap that caches pad points, active flags and a `_pad_label` string (`PADS %d/%d`), and is set up through `MatchHUD.setup()`. `MatchSettings` holds all options, `SettingsStore` persists them with validation/clamping, and `settings_changed` applies live changes.

## Goals / Non-Goals

**Goals:** remove the pad-count caption, add a live and persisted radar visibility flag, and keep the radar's existing caching behavior intact.

**Non-Goals:** redesigning the radar, changing pad physics, or adding other HUD toggles.

## Decisions

1. **Remove `_pad_label` and its label node** rather than hiding it conditionally, so no dead string or localization key remains.
2. **One boolean in `MatchSettings`**, persisted in the existing `hud`/`ui` section with a default of visible; reuse the debounced save path.
3. **Toggle visibility on the radar control only**, not the HUD layer, so other HUD elements stay untouched.
4. **Skip radar updates while hidden** to keep the existing no-per-frame-allocation property.

## Risks / Trade-offs

- [Hidden radar still holding references to pads] → Freeze updates rather than tearing down setup, so re-enabling is cheap.
- [New setting key missing in old configs] → Default to visible with no error, consistent with existing validation.
- [Split-screen HUD duplication] → Verify the toggle applies to all player HUD views.

## Migration Plan

1. Remove the caption and its label.
2. Add the setting, options control and live apply.
3. Add persistence and smoke checks; run both suites and `openspec validate`.
