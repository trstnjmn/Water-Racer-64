# Tasks

## 1. Swim behaviour

- [x] 1.1 Add clock-driven swim steering with direction changes; verify ducks move on their own with no external push in a headless check.
- [x] 1.2 Add boundary steering; verify ducks stay inside the arena water area and do not trigger goals.
- [x] 1.3 Cap swim speed and impulses; verify the existing "stay on the water" and self-righting checks still pass.
- [x] 1.5 Compensate linear damping so swimming is actually visible and ducks use distinct random directions; verify headless speed and direction checks.

## 2. Animation and interaction

- [x] 2.1 Couple wing/paddle animation to swim speed; verify wing pivots animate while swimming and freeze with the simulation clock.
- [x] 2.2 Keep push and quack behaviour; verify a pushed duck resumes swimming and the quack cooldown still suppresses repeats.

## 3. Verification

- [x] 3.1 Extend smoke checks for autonomous movement, bounds, wave following and pushes; verify `tests/smoke.gd` reports OK.
- [x] 3.2 Run both smoke suites and `openspec validate autonomous-swimming-ducks --strict`; verify all commands exit zero.
