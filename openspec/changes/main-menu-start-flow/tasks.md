# Tasks

## 1. Main menu flow

- [x] 1.1 Remove the "Match starten" button and its wiring; verify no start control exists in a headless main-menu check.
- [x] 1.2 Make Training and 1v1 vs. Bot set the mode and emit exactly one start signal; verify the watercraft selection opens directly.
- [x] 1.3 Keep the Multiplayer entry routed through setup and then into selection; verify setup precedes selection.
- [x] 1.4 Keep resume, options, quit, localization and focus behavior; verify the first mode entry can hold focus and no ghost focus remains.
- [x] 1.5 Remove the main-menu subtitle and the mode caption plus its icon; verify a headless check finds no such labels or icons.
- [x] 1.6 Render the mode entries as a vertical stack with the same button size as resume/options/quit; verify a headless layout check.
- [x] 1.7 Size the mode list to its content so buttons cannot overlap; verify the last mode card ends above the resume button.

## 2. Verification

- [x] 2.1 Extend `tests/smoke.gd` and `tests/split_screen_smoke.gd` for removed button, direct flow, vertical layout and multiplayer ordering; verify both suites report OK.
- [x] 2.2 Run `openspec validate main-menu-start-flow --strict`; verify it passes.
