# Proposal

## Why

The three authored watercraft rider models (dolphin, jet-ski rider, shark) are static meshes: rider lean and steering are procedural node transforms, and the models themselves have no skeleton or animation. The player wants rigged/animated variants so the riders visibly swim, lean and react.

## What Changes

- Provide a skeleton/rig for each of the three rider models and authored or code-driven animations (idle, lean/steer, landing/capsize, swim for the animal riders).
- Drive all animation from the shared simulation clock, not wall time.
- Keep collision shapes in sync with rigged geometry, excluding animated parts where needed.
- Show the animations in the watercraft selection 3D preview as well as in the match.
- Keep `.tscn` files minimal and allow authored `.glb` variants only for these models.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `jet-ski-control`: rider animation requirement is extended to rigged models; a rigging/collision requirement is added.
- `watercraft-selection`: an animated-preview requirement is added.

## Impact

- Files: `assets/models/Riders/*`, `src/jetski/jet_ski.gd`, `src/gimmicks/animal_rig.gd`, `src/environment/model_loader.gd`, `src/ui/watercraft_preview.gd`, `tests/smoke.gd`, `openspec/specs/*` via the older `openspec/spec.md` §4 notes in `docs/ARCHITECTURE.md`.
- Scoped-edit exception: rigged `.glb` variants are explicitly allowed for these three models.
