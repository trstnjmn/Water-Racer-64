# Tasks

## 1. Model attachment

- [x] 1.1 Attach the container-ship model to the wave ship actor with explicit scale and base offset; verify the mesh is present in a headless scene check.
- [x] 1.2 Align the model's forward axis with the travel direction; verify the yaw check passes.
- [x] 1.3 Verify the export presets include `assets/models/Environment/`; verify the build smoke checks pass.
- [x] 1.4 Raise the waterline by roughly 10–15 percent and soften/compensate the wave tilt; verify headless checks for float offset, tilt clamp and yaw compensation.

## 2. Physics and performance

- [x] 2.1 Keep impulse registration and `pass_finished` timing unchanged; verify the ship-wave and pass-lifecycle checks pass.
- [x] 2.2 Disable shadow casting and add the model to the coastal decor grouping; verify the coast decor and split-view smoke checks pass.

## 3. Verification

- [x] 3.1 Add smoke checks for model attachment, orientation, shadows and hidden-in-split behavior; verify both suites report OK.
- [x] 3.2 Run `openspec validate add-container-ship-wave-source --strict` and the CI-equivalent import step; verify all commands exit zero.
