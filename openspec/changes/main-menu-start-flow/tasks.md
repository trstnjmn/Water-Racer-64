# Tasks

## 1. Main menu flow

- [ ] 1.1 Remove the "Match starten" button and its wiring; verify no start control exists in a headless main-menu check.
- [ ] 1.2 Make Training and 1v1 vs. Bot set the mode and emit exactly one start signal; verify the watercraft selection opens directly.
- [ ] 1.3 Keep the Multiplayer entry routed through setup and then into selection; verify setup precedes selection.
- [ ] 1.4 Keep resume, options, quit, localization and focus behavior; verify the first mode entry can hold focus and no ghost focus remains.

## 2. Verification

- [ ] 2.1 Extend `tests/smoke.gd` and `tests/split_screen_smoke.gd` for removed button, direct flow and multiplayer ordering; verify both suites report OK.
- [ ] 2.2 Run `openspec validate main-menu-start-flow --strict`; verify it passes.
