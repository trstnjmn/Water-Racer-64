# Design

## Context

See `proposal.md` for motivation. `WaveArena` builds a `WaveShipSpawner`; `WaveShip` injects dynamic impulses via `WaveManager` and emits `pass_finished`. `ModelLoader` attaches authored `.glb` models with explicit size and base offset, as already used for rider and animal models. Coastal decor is grouped and hidden for 3+ split views for performance.

## Goals / Non-Goals

**Goals:** show the authored container ship on the passing wave ship, keep wave physics and pass timing unchanged, and avoid new shadow/decor cost.

**Non-Goals:** new ship behaviour, new wave types, multiple ship variants, or changing the arena geometry.

## Decisions

1. **Reuse `ModelLoader.attach` with explicit size/base offset** instead of instancing a `.tscn`; matches the code-first guardrail.
2. **Keep impulse registration in `WaveShip` untouched**; the model is a visual child of the same node, so physics and visuals stay coupled to the same simulation clock.
3. **Group ship meshes with coastal decor for split gating**, but keep the wave impulse logic outside the visual group so hidden ships still inject waves.
4. **No shadow casting**, consistent with the existing coastal decor rule.
5. **`float_offset` raised from 0.35 to 0.75** (about 12% of the scaled hull height) so the stern stays above the waterline.
6. **Attitude moved to the visual root** with a small clamp (`PITCH_FACTOR = 0.15`, `MAX_TILT = 0.07`) and inverted sign for the authored model. Because the model needs `MODEL_YAW = PI` for its bow, a pitch on the parent node would tip it backwards.

## Risks / Trade-offs

- [Authored model orientation may differ from procedural forward axis] → Verify yaw alignment with the existing rider-model check pattern.
- [Model size may look wrong against a 100 × 65 m arena] → Derive scale from arena dimensions and verify in a headless scene check.
- [Export filters may exclude `assets/models/Environment/`] → Verify the export preset includes the directory.

## Migration Plan

1. Attach the model with size/offset and verify orientation.
2. Add shadow and decor-group handling.
3. Extend both smoke suites and run `openspec validate` plus CI-equivalent commands.

## Open Questions

- Should the ship get its own horn/wake audio cue tied to the new model, or keep the existing ship-horn timing?
