# Proposal

## Why

Ducks currently sit still on the water and only move when pushed by a watercraft or the ball. The player wants them to swim around the area on their own like small ducks, while staying pushable and on the surface.

## What Changes

- Add autonomous swimming motion to the four ducks: gentle wandering with direction changes, paddle/wing animation and wave-following attitude.
- Keep them inside the arena and on the water (no fly-away), still pushable by hull and ball, still self-righting with the rate-limited quack.
- Drive motion from the shared simulation clock so it stops with the match and freezes in menus.
- Extend smoke checks for autonomous movement, bounds, wave following and interaction with pushes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `environment-and-gimmicks`: duck behaviour requirement gains autonomous swimming and bounded wandering.

## Impact

- Files: `src/gimmicks/ducks.gd`, `src/gimmicks/animal_rig.gd`, `src/water/wave_manager.gd` (read-only sampling), `tests/smoke.gd`.
- No new assets required; existing procedural ducks and wing pivots are reused.
