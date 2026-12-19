# Proposal

## Why

The dolphin opponent gimmick currently behaves like a persistent wave-following actor rather than an event. The player wants it to appear randomly like the whale or the passing ship, hit the ball somewhere two or three times, then dive and disappear.

## What Changes

- Turn the dolphin opponent into a timed, randomly triggered event with appear, strike and dive/disappear phases.
- Make the dolphin strike the ball 2–3 times at varying positions, using existing ball physics (no goal cheating, no teleporting the ball).
- Keep the event tied to the existing `dolphin_opponent` toggle, cleanly resettable and stopped outside a match.
- Keep wave-following attitude and fluke animation during the event.
- Extend smoke checks for random appearance, strike count, ball impulse, dive and toggle/reset behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `environment-and-gimmicks`: dolphin behaviour gains random event phases and ball strikes.
- `ball-and-arena`: add a requirement for ball impulses caused by the dolphin event.

## Impact

- Files: `src/gimmicks/dolphin_opponent.gd`, `src/gimmicks/gimmick_manager.gd`, `src/ball/game_ball.gd` (read-only interaction), `src/water/wave_manager.gd` (read-only sampling), `tests/smoke.gd`.
- No new assets; the existing dolphin model and `AnimalRig` fluke rig are reused.
