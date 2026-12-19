# Design

## Context

See `proposal.md` for motivation. `OptionsScreen` is a `CanvasLayer` at layer 35 with `PROCESS_MODE_ALWAYS` and a `back_requested` signal; `OptionsPanel` builds the controls procedurally and `GameRoot` applies `settings_changed` to live systems. The Blueprint theme (`src/ui/theme/`) provides buttons, panels and frame styles; `WlI18n` holds German/English strings.

## Goals / Non-Goals

**Goals:** group controls into tabs, make B/Esc the universal back action, and preserve focus hygiene and persistence.

**Non-Goals:** new settings, changing visual style of individual controls, or changing the settings storage format.

## Decisions

1. **One tab container, one visible control group at a time.** Alternative: nested submenus with their own layers; rejected because the user prefers tabs and layers 20–50 are already allocated.
2. **Back action on the options layer only**, consuming `ui_cancel`/B while visible. Alternative: global back handler in `GameRoot`; rejected because it would interfere with pause and selection screens.
3. **Reuse `back_requested`** to return to the caller; the caller is tracked when options open. Alternative: always return to main menu; rejected because options are also reachable from pause.
4. **Tab labels go through `WlI18n`** so live language refresh keeps working.

## Risks / Trade-offs

- [Hidden tabs with focused buttons swallow `ui_accept`] → Release focus on tab change and verify the existing no-ghost-focus checks.
- [Two callers (main menu, pause) with different pause states] → Verify both back scenarios and explicit `get_tree().paused` handling.
- [Input-remapping panel captures B as a binding] → Only treat B as back when no binding capture is active.

## Migration Plan

1. Build tab container and assign existing controls to groups.
2. Add localized tab labels and focus handling on switch.
3. Add back action handling and verify pause state per caller.
4. Extend smoke checks and run both suites plus `openspec validate`.
5. Rollback: restore the flat control list; storage and live-apply code are untouched.

## Open Questions

- Exact tab names and grouping (proposed: Audio, Game, Graphics & Camera, Controls, System).
- Should the last used tab be remembered across openings?
