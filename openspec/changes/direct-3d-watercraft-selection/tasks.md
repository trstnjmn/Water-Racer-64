# Tasks

## 1. Selection surface

- [ ] 1.1 Replace text card rows with 3D selection areas per human player; verify the selection screen shows three models per area and no text cards.
- [ ] 1.2 Add left/right highlight movement for stick and keyboard using the existing stick latch; verify the stored slot choice follows the highlight in a headless check.
- [ ] 1.3 Add mouse hover and click picking inside the preview viewport; verify a click resolves to the intended model index.

## 2. Confirmation and readiness

- [ ] 2.1 Route gamepad A and mouse click to the readiness path; verify a single-player A or click closes the screen and starts the match.
- [ ] 2.2 Keep all-human-players-ready gating for split and shared multiplayer modes; verify the match does not start until the last player confirms.
- [ ] 2.3 Keep confirmed players' highlighted choice visible while waiting and editable until the start; verify a confirmed player can change the choice without starting the match.
- [ ] 2.4 Make B/back cancel the acting player's readiness first and only return to the main menu when not ready; verify both scenarios in a headless check.

## 3. Presentation and verification

- [ ] 3.1 Keep localized preview labels, instructor voice, selection music, world pause and preview teardown; verify the corresponding smoke checks still pass.
- [ ] 3.2 Update `tests/smoke.gd` and `tests/split_screen_smoke.gd` for direct selection; verify both suites and `openspec validate direct-3d-watercraft-selection --strict` pass.
