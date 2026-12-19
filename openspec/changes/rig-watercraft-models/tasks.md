# Tasks

## 1. Rigged assets

- [ ] 1.1 Add rigged variants of the three rider models; verify each loads with a skeleton and animatable bones.
- [ ] 1.2 Keep size, base offset and yaw alignment; verify the existing model-attachment and yaw smoke checks pass.

## 2. Animation

- [ ] 2.1 Add clock-driven idle, lean/steer, swim and reaction animation for match riders; verify animation freezes when the simulation clock stops.
- [ ] 2.2 Show the same rigged animation in the selection preview; verify preview rigs animate while open and stop when closed.
- [ ] 2.3 Keep collision shapes in sync with rigged geometry or exclude animated parts; verify a headless collider-consistency check passes.

## 3. Verification

- [ ] 3.1 Extend smoke checks for skeletons, animation states and collider consistency; verify `tests/smoke.gd` reports OK.
- [ ] 3.2 Run both smoke suites and `openspec validate rig-watercraft-models --strict`; verify all commands exit zero.
