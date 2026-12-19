# Tasks

## 1. Model attachment

- [ ] 1.1 Attach the container-ship model to the wave ship actor with explicit scale and base offset; verify the mesh is present in a headless scene check.
- [ ] 1.2 Align the model's forward axis with the travel direction; verify the yaw check passes.
- [ ] 1.3 Verify the export presets include `assets/models/Environment/`; verify the build smoke checks pass.

## 2. Physics and performance

- [ ] 2.1 Keep impulse registration and `pass_finished` timing unchanged; verify the ship-wave and pass-lifecycle checks pass.
- [ ] 2.2 Disable shadow casting and add the model to the coastal decor grouping; verify the coast decor and split-view smoke checks pass.

## 3. Verification

- [ ] 3.1 Add smoke checks for model attachment, orientation, shadows and hidden-in-split behavior; verify both suites report OK.
- [ ] 3.2 Run `openspec validate add-container-ship-wave-source --strict` and the CI-equivalent import step; verify all commands exit zero.
