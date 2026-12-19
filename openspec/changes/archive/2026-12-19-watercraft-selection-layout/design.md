# Design

## Context

See `proposal.md` for motivation. `WatercraftSelect._build_shared_ui()` currently builds an `HBoxContainer` with an `areas` VBox on the left and a control `column` (title, subtitle, spacer, back button) on the right. `WatercraftPreview` is a `SubViewportContainer` with `stretch = true`, its own world and a fixed initial viewport size (470×430 non-compact, 560×170 compact). Split-selection mode uses `_build_split_ui()` with a 2×2 panel grid.

## Goals / Non-Goals

**Goals:** vertical shared layout, larger dominant 3D area, no subtitle, buttons below, unchanged behavior and split layout.

**Non-Goals:** new rider models, changing the water shader, new buttons, or changing readiness/start logic.

## Decisions

1. **Replace the HBox with a single VBox column** in `_build_shared_ui()`: title, `areas` (expanding), then a button row. Alternative: keep the side column and just enlarge the frame; rejected because the empty right column is the visual problem.
2. **Raise the preview frame and viewport size** for the shared non-compact case via `configure_viewport_size()`; `stretch` already scales the render to the larger frame, so higher resolution keeps it crisp. Compact split panels keep their size.
3. **Remove the subtitle label and its i18n keys** (`watercraft.subtitle`, `watercraft.direct_hint`) rather than hiding them. Split mode keeps `watercraft.split_hint` as its own header hint.
4. **Keep `_focus_back_button()`** as the focus entry; classic controller rules (A accepts, B back, LB/RB for tabs) remain unchanged.

## Risks / Trade-offs

- [A taller preview may exceed the panel height] → Use expanding size flags and a bounded minimum height so the button row stays visible.
- [Localization refresh references a removed label] → Guard `_subtitle_label` for null and keep the split hint path.
- [Higher viewport resolution costs GPU time] → Only the single shared preview is enlarged; split panels stay compact.

## Migration Plan

1. Restructure the shared layout vertically and remove the subtitle.
2. Enlarge the preview frame/viewport and remove dead keys.
3. Extend smoke checks and run both suites plus `openspec validate`.
