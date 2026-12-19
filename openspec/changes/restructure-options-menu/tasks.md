# Tasks

## 1. Tab structure

- [x] 1.1 Build the tab container and assign existing controls to groups; verify only one group's controls are visible and interactable after a switch.
- [x] 1.2 Add localized tab labels; verify a live language switch updates the labels.
- [x] 1.3 Release focus on tab switch; verify no hidden tab keeps a focused control.

## 2. Back navigation

- [x] 2.1 Handle gamepad B, Esc and the back action while options are visible; verify the `back_requested` path returns to the opening menu.
- [x] 2.2 Preserve pause state for both callers; verify closing options from the pause menu leaves the game paused.
- [x] 2.3 Confirm unsaved changes are applied and persisted on back; verify a value changed immediately before closing survives a restart.
- [x] 2.4 Style tab headers with the shared palette, fonts and frame style instead of the engine default; verify a headless check asserts the stylebox and font colors.
- [x] 2.5 Let LB/RB switch tabs with wrap-around and move focus into the shown group; verify controller-driven tab checks pass.
- [x] 2.6 Store classic controller menu navigation as a lasting rule in `openspec/config.yaml`, the `ui-shell` spec and `docs/ARCHITECTURE.md`; verify `openspec instructions create --json` returns the context.

## 3. Verification

- [x] 3.1 Extend smoke checks for tab switching, B-back and focus hygiene; verify `tests/smoke.gd` reports OK.
- [x] 3.3 Extend smoke checks for tab styling, LB/RB navigation and classic controller roles; verify both suites report OK.
- [x] 3.2 Run both smoke suites and `openspec validate restructure-options-menu --strict`; verify all commands exit zero.
