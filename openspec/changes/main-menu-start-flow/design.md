# Design

## Context

See `proposal.md` for motivation. `MainMenu` builds a `ModeSelect` with three entries and a `StartButton`; `_on_mode_selected` sets the mode (or emits `multiplayer_requested` for the multiplayer entry) and `_on_start_pressed` emits `start_requested`. `GameRoot` connects `start_requested` to `_start_match()`, which calls `_open_watercraft_selection()`, and `multiplayer_requested` to `_show_multiplayer_setup()`, whose `start_requested` also reaches `_start_match()`.

## Goals / Non-Goals

**Goals:** one click from mode choice to watercraft selection, no dead start button, unchanged match start path and pause behavior.

**Non-Goals:** new modes, removing multiplayer setup, changing the selection screen, or online multiplayer.

## Decisions

1. **Mode entries emit the start signal directly** after setting the mode; `start_requested` stays as the single entry into `_start_match()`. Alternative: call `_open_watercraft_selection()` from the menu; rejected because it would bypass `GameRoot`'s wiring.
2. **Multiplayer keeps `_show_multiplayer_setup()`**, because player count, split and human/bot slots determine `_watercraft_slots_for_selection()`. It already ends in `_start_match()`.
3. **Remove the start button and its i18n key usage** from the menu only; keep the `menu.start` key for other callers if any, otherwise remove it too.
4. **Focus moves to the first mode entry**, preserving the existing `_release_focus()` and `refocus()` behavior.
5. **Mode entries become a vertical `VBoxContainer`** with the same 40 px minimum height and focus mode as the other menu buttons; the "Modus wählen" caption, its icon and the main-menu subtitle are removed entirely rather than hidden.
6. **`ModeSelect` itself extends `VBoxContainer`**, so its combined minimum size follows the buttons (including font scale). A fixed-height plain `Control` wrapper caused the third mode button to overlap the resume button.

## Risks / Trade-offs

- [Removing the button changes focus order] → Verify tab/focus smoke checks and the menu's ghost-focus guardrails.
- [Mode click could double-trigger start and selection] → Emit exactly one start signal per mode selection.
- [Multiplayer setup might feel like a second click] → Keep it, but document it as an explicit open question for the user.

## Migration Plan

1. Remove the start button and its wiring.
2. Make mode entries set mode and emit start; multiplayer keeps setup.
3. Update localization/focus and both smoke suites; run `openspec validate`.

## Open Questions

- Should Multiplayer skip setup and open selection with last-used settings?
- Should the mode selector become part of the general menu redesign?
