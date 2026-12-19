# Tasks

## 1. Shared selection layout

- [x] 1.1 Replace the side-by-side HBox with a vertical column (title, selection area, button row); verify a headless check finds the ordering.
- [x] 1.2 Remove the subtitle label and its unused localization keys; verify no subtitle text is created.
- [x] 1.3 Enlarge the shared 3D frame and preview viewport resolution; verify the frame and viewport exceed the compact split size.
- [x] 1.4 Keep the split-selection grid, direct selection, readiness gating, cues and controller navigation; verify the existing smoke checks still pass.

## 2. Verification

- [x] 2.1 Extend `tests/smoke.gd` for subtitle removal, enlarged preview, vertical ordering and back button below the selection; verify both suites report OK.
- [x] 2.2 Run `openspec validate watercraft-selection-layout --strict`; verify it passes.
