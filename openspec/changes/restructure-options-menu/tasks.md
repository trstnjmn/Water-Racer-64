# Tasks

## 1. Tab structure

- [ ] 1.1 Build the tab container and assign existing controls to groups; verify only one group's controls are visible and interactable after a switch.
- [ ] 1.2 Add localized tab labels; verify a live language switch updates the labels.
- [ ] 1.3 Release focus on tab switch; verify no hidden tab keeps a focused control.

## 2. Back navigation

- [ ] 2.1 Handle gamepad B, Esc and the back action while options are visible; verify the `back_requested` path returns to the opening menu.
- [ ] 2.2 Preserve pause state for both callers; verify closing options from the pause menu leaves the game paused.
- [ ] 2.3 Confirm unsaved changes are applied and persisted on back; verify a value changed immediately before closing survives a restart.

## 3. Verification

- [ ] 3.1 Extend smoke checks for tab switching, B-back and focus hygiene; verify `tests/smoke.gd` reports OK.
- [ ] 3.2 Run both smoke suites and `openspec validate restructure-options-menu --strict`; verify all commands exit zero.
