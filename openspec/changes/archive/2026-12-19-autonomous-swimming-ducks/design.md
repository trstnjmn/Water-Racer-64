# Design

## Context

See `proposal.md` for motivation. `ducks.gd` builds four `RigidBody3D` ducks with sphere colliders, mass under 2 kg, freeze/layer toggles, wing pivots, self-righting, wave-following and a quack cooldown. `AnimalRig` provides fluke/wing rigs driven by the simulation clock. `WaveManager` is the single source of wave height/normal.

## Goals / Non-Goals

**Goals:** autonomous wandering that stays on the water and inside the arena, with animation and pushes still working.

**Non-Goals:** duck AI, flocking, fly-away behaviour, new assets or new gimmick toggles.

## Decisions

1. **Gentle steering impulses from `_physics_process` on the simulation clock**, not `AnimationPlayer` wall time. Alternative: scripted patrol paths; rejected because it looks mechanical and ignores waves/pushes.
2. **Random direction changes with boundary steering** using arena bounds; no new colliders.
3. **Keep the `RigidBody3D` + freeze model** so pushes, buoyancy and self-righting continue to work.
4. **Wing/paddle animation amplitude follows swim speed**, reusing the existing wing pivots.
5. **Damping compensation**: the steering force adds `current * linear_damping` so `linear_damp = 5` does not eat the motion. Without it the first pass reached only ~0.25 m/s and was invisible on a 100×65 m pitch; `swim_speed = 1.8`, `swim_accel = 3.0` make direction changes visible.

## Risks / Trade-offs

- [Autonomous impulses could fight buoyancy or push physics] → Apply small horizontal impulses/capped velocity and verify the "stay on the water" smoke check.
- [Ducks drifting into goals could affect matches] → Boundary steering plus a check that no goal trigger is fired by a duck.
- [Split-screen cost] → Four bodies and cached pivots only; no per-frame allocations.

## Migration Plan

1. Add swim steering and boundary logic.
2. Couple wing animation to swim speed.
3. Extend smoke checks; run both suites and `openspec validate`.

## Open Questions

- How lively should the swimming be (slow drifting vs. quick darting)?
- Should ducks react to nearby hulls (flee) or ignore them until pushed?
