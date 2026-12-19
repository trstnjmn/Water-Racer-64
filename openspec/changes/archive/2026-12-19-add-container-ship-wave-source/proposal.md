# Proposal

## Why

A new authored container-ship model (`assets/models/Environment/Container_Ship.glb`) was added to the repository but is not yet used by the off-shore wave ships that pass the arena. The passing ship is currently a procedural stand-in, so the new asset should become its visible body while keeping the wave injection and performance behavior.

## What Changes

- Attach the authored container-ship model to the off-shore wave ship actor with correct scale, orientation and wave-following attitude.
- Keep the existing strong directional cross-wave injection, pass timing and `pass_finished` signal.
- Keep the ship visible but cheap: no shadow casting, hidden with coastal decor in 3+ split views.
- Raise the waterline by roughly 10–15 percent and soften/compensate the wave tilt so the stern no longer tips backwards into the water.
- Add smoke checks for model attachment, orientation, shadow flags and wave injection.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ball-and-arena`: the off-shore wave ship requirement gains the authored model and performance constraints.

## Impact

- Files: `src/arena/wave_ship.gd`, `src/arena/wave_ship_spawner.gd`, `src/environment/model_loader.gd`, `assets/models/Environment/*`, `tests/smoke.gd`, `tests/split_screen_smoke.gd`.
- The `.glb` asset is already committed; no new asset licensing work is expected.
- Export presets must not exclude the new model directory.
