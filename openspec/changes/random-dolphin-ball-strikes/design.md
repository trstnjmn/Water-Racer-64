# Design

## Context

See `proposal.md` for motivation. `DolphinOpponent` uses the authored dolphin model, `AnimalRig` two-bone fluke rig and wave-following attitude. `GimmickManager` toggles gimmicks and resets them; `Whale` already implements a surfaced/swimming/diving lifecycle with a baked trimesh collider and the wave ship implements a timed pass. `GameBall` is a `RigidBody3D` with `ball_touched` as the single contact signal.

## Goals / Non-Goals

**Goals:** an event-like dolphin opponent with random timing, 2–3 ball strikes and a clean dive, reusing existing wave, rig and gimmick infrastructure.

**Non-Goals:** new dolphin model, new gimmick toggle, ball teleportation, goal manipulation or online synchronization.

## Decisions

1. **Follow the whale/ship event pattern**: randomized timer, appear, act, dive/disappear. Alternative: a permanently present opponent; rejected because the user explicitly wants random appearances.
2. **Strikes are physical contacts/impulses on the ball**, not scripted position changes, so `ball_touched` and stats stay coherent.
3. **Strike count 2–3 with a short cooldown** to avoid multi-hit jitter during one contact.
4. **Collider enabled only while surfaced**, matching the whale's existing rule and keeping the event harmless while hidden.
5. **Event timer driven by the simulation clock** so it stops in menus and resets with the match.

## Risks / Trade-offs

- [Strikes could accidentally score or dominate a match] → Keep impulses moderate and verify no goal is signalled by the strike itself.
- [Random timing hard to test] → Inject a fixed seed/timer for headless checks while keeping randomized intervals in play.
- [Collider sync with fluke animation] → Enable only the body collider during the surfaced phase; animated parts stay excluded.

## Migration Plan

1. Add the event timer/state machine to the dolphin opponent.
2. Implement strike impulses and cooldown.
3. Wire toggle, reset and menu stop; extend smoke checks.
4. Run `openspec validate` and both suites.

## Open Questions

- Should the strike direction be random, away from a goal, or toward the nearest player?
- How often should the event appear (e.g. once per match vs. every N seconds)?
