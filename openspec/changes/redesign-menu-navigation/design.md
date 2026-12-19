# Design

## Context

See `proposal.md` for motivation. Menus are procedural `CanvasLayer`s with `PROCESS_MODE_ALWAYS`, layers 20–50, `WlI18n` strings, the Blueprint theme in `src/ui/theme/` and signal-based transitions through `GameRoot`. Existing guardrails require focus release on hide and explicit `get_tree().paused` resets.

## Goals / Non-Goals

**Goals:** one navigation contract, consistent focus presentation and clean transitions, with a visual refresh that stays inside the existing design system.

**Non-Goals:** a new design language, new menu screens, gameplay changes, or replacing the theme files.

## Decisions

1. **Navigation contract as a shared helper used by all menus.** Alternative: per-menu fixes; rejected because the inconsistency is structural.
2. **Back target recorded when a menu opens.** Alternative: hardcoded returns; rejected because options and selection screens have multiple callers.
3. **Visual refresh via existing `wl_*` theme components** (palette, type, frame style, buttons, panels). Alternative: new theme assets; rejected to honor scoped edits and the Blueprint style.
4. **No new layers**; the existing 20–50 order stays authoritative.

## Risks / Trade-offs

- [A shared helper touches many UI files] → Keep the change scoped to navigation plumbing and theme usage, then run the full smoke suite.
- [Motion polish can mask focus bugs] → Assert focus release and single-active-menu behavior in headless checks.
- [Style choices are subjective] → Keep the design system as the constraint and defer concrete art direction to review.

## Migration Plan

1. Introduce the navigation helper and back-target tracking.
2. Migrate menus one at a time with smoke checks after each.
3. Apply visual refresh with theme components.
4. Run `openspec validate` and both suites.

## Open Questions

- Desired art direction: more Wave Race 64 arcade color, or stricter blueprint/technical look?
- Should menu transitions reuse the wave wipe or get their own animation?
