# Tasks

## 1. Caption removal

- [x] 1.1 Remove the `PADS x/y` caption and its label node; verify no pad-count text is created in a headless HUD instantiation check.
- [x] 1.2 Keep pad marker states visible; verify active and cooling-down pads are still distinguishable.

## 2. Visibility option

- [x] 2.1 Add a localized field-overview toggle in options with default visible; verify toggling hides only the radar during a match.
- [x] 2.2 Skip radar updates while hidden and restore them on re-enable; verify the radar's cached geometry and markers are correct afterwards.
- [x] 2.3 Persist and validate the setting; verify it survives a restart and missing keys fall back to visible.

## 3. Verification

- [x] 3.1 Extend smoke checks for caption removal, live toggle, persistence and split-screen HUD views; verify `tests/smoke.gd` and `tests/split_screen_smoke.gd` report OK.
- [x] 3.2 Run `openspec validate configurable-hud-radar --strict`; verify it passes.
