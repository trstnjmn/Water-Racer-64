# Design

## Context

See `proposal.md` for motivation. `ModelLoader.attach` loads authored `.glb` riders with explicit size and base offset into procedural holders; `JetSki._build_rider()` currently builds a procedural rider pivot with separate limb/helmet nodes, and `AnimalRig` provides two-bone fluke rigs for whale/dolphin gimmicks. `WatercraftPreview` puts the three rider models in its own 3D world with animated water.

## Goals / Non-Goals

**Goals:** rigged model variants, clock-driven animation in match and preview, and collision shapes that stay consistent with animated geometry.

**Non-Goals:** new rider characters, new animation state machines outside the listed poses, or changing wave/ball physics.

## Decisions

1. **Skeleton-based animation via the existing `AnimalRig` pattern** where possible, extended to rider rigs. Alternative: pure node-transform animation; rejected because the user explicitly wants a skeleton.
2. **Animation driven from `_physics_process` using the simulation clock**, matching the deterministic-simulation guardrail. Alternative: `AnimationPlayer` on wall time; rejected.
3. **Baked trimesh colliders stay in sync**, or animated parts are excluded from collision; shader-only vertex animation is insufficient because it does not move collision shapes.
4. **Authored `.glb` variants are allowed only for the three rider models**; procedural stand-ins, collision shapes and physics code remain code-first.
5. **Preview reuses the same rig scripts**, so the selection screen shows the same idle/swim motion as the match.

## Risks / Trade-offs

- [Rigged variants change model bounds and pivots] → Verify size/base offset and yaw alignment in headless checks.
- [Collider regeneration cost] → Bake once at load, keep in sync with node transforms, no per-frame rebake.
- [Extra animation cost in split screen] → Gate preview animation to its viewport and keep match animation on the shared clock.

## Migration Plan

1. Import rigged variants and verify skeleton/bones for all three.
2. Add clock-driven animation states in match and preview.
3. Align or exclude colliders; add smoke checks for skeleton, animation and collider consistency.
4. Run `openspec validate` and both suites.

## Open Questions

- Should animations be baked into the `.glb` files or driven entirely from code?
- Which reaction poses (landing, capsize, boost, celebration) are in scope for the first pass?
