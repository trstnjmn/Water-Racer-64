# Wave League – Architecture

English architecture note. The normative behavior contracts are the capability
specs in `openspec/specs/`; this document explains how the code implements them.

## Overview

Godot 4.8 (Forward+, Jolt Physics), statically typed GDScript, code-first: scene
files are minimal (root node plus script), and geometry, collision, materials,
UI and wiring are built procedurally at runtime. `WaveManager`
(`src/water/wave_manager.gd`) is the only autoload. The production entry point is
`res://src/game/main.tscn`; `src/game/main.gd` inherits the sandbox wiring and
`src/game/game_root.gd` performs the runtime composition.

## Runtime wiring

`GameRoot._ready()` creates the water, arena, ball, watercraft, cameras, match
manager, settings, environment manager, gimmick manager, audio manager, dev
panel, physics tuning, ship spawner, menus and split-screen views. Systems are
injected through `setup(...)` calls; optional references are nullable and checked
with `is_instance_valid()`. There is no service locator or global lookup except
the `WaveManager` autoload and the `AudioManager.instance` singleton pointer.

The simulation clock is owned by `GameRoot` and pushed into the arena with
`set_simulation_time(...)`; water rendering, buoyancy, pads and animal
attitude all sample that same clock so visuals and physics agree.

## Wave field

`WaveManager` evaluates superimposed Gerstner waves (inverse iterations for
horizontal displacement, 0.25 m normal sampling), plus transient impulses from
wave ships and jet-ski wakes. Impulses are capped at 32, pruned when expired, and
the weakest is evicted first so strong ship waves survive. Packed arrays of wake
origins, shapes and directions are exposed to the water shader. Buoyancy probes
sample multiple hull points and apply depth-scaled lift and hydrodynamic drag.

## Match and arena data flow

`WaveArena` owns field geometry (100 × 65 m, chamfered glass box, two goals),
boost pads, kickoff placement and goal zones. `MatchManager` owns phases
(COUNTDOWN, PLAYING, GOAL_SCORED, OVERTIME, ENDED), score, clock, rules and
`PlayerStats`. `GameBall.ball_touched` is the single contact source for stats;
goal areas signal `goal_scored(goal_index)` to the arena, and the match manager
signals `goal_scored(scoring_team)` to UI and audio.

`MatchSettings` is one shared `Resource` instance handed to menus and match
startup; its `settings_changed` signal drives a 0.5 s debounced save via
`SettingsStore` (`user://wave_league.cfg`) and applies live changes to graphics,
camera, weather, gimmicks, audio and the updater.

## Signals

| Source | Signal | Consumers |
| --- | --- | --- |
| Match manager | `phase_changed`, `score_changed`, `goal_scored`, `match_ended`, `mode_changed`, `countdown_tick` | HUD, results, goal celebration, countdown, audio |
| Arena | `goal_scored(goal_index)`, `kickoff_started` | Match manager, audio |
| Ball | `ball_touched(ski, ball_velocity, position)` | Match manager stats |
| Watercraft | `boost_changed(percent)` | HUD gauges |
| Boost pad | `collected(boost_percent)` | Watercraft, HUD radar |
| Wave ship | `pass_finished` | Ship spawner |
| Menus | `start_requested`, `resume_requested`, `options_requested`, `multiplayer_requested`, `back_requested`, `rematch_requested`, `menu_requested`, `restart_requested`, `cancelled`, `confirmed` | `GameRoot` transitions |
| Settings | `settings_changed` | Live systems, debounced save |
| Updater | `update_available`, `no_update`, `download_finished`, `download_failed` | Update dialog |

## UI layers

CanvasLayer order: HUD 1, main menu 20, training overlay 21, countdown 22,
multiplayer setup 24, results 25, goal celebration 26, watercraft selection 26,
pause 30, options 35, transition 40, update dialog 45, cover splash 50. Menus
that must work while `get_tree().paused == true` use `PROCESS_MODE_ALWAYS`.
Hidden layers release focus so they cannot swallow `ui_accept`.

The Blueprint design system lives in `src/ui/theme/` (palette, type, buttons,
bars, panels, icons, radial gauge, frame style, backdrop); `WlI18n` holds German
and English strings and `refresh_localization()` updates visible labels live.

## Modes, rosters and split screen

Six modes: TRAINING, ONE_V_ONE, BOT_VS_BOT, LOCAL_SPLIT, TWO_V_TWO, LOCAL.
Teams are arrays, not a fixed pair; start slots use even/odd parity for team A/B
and parked slots are skipped. `MultiplayerSetup` chooses 2–4 players, split
on/off and human/bot per slot; `fill_bots` fills the rest. `SplitScreen` builds
2–4 `SubViewport`s in a grid with one camera, boost gauge and pad channel per
player, releases the main camera, and hides coastal decor for 3+ views.

## Audio, environment and gimmicks

`AudioManager` owns separate players for music, engine/boost/carve loops, UI,
announcer voices and crowd, with music ducking and per-context playlists.
`EnvironmentManager` handles time of day, weather and wind; `CoastalEnvironment`
and `ModelLoader` build scenery and attach authored `.glb` models.
`GimmickManager` toggles whale, dolphin waves, dolphin opponent and ducks;
`AnimalRig` provides two-bone fluke rigs and procedural wing pivots, and the
whale's baked trimesh collider follows its visual root.

## Dev/release separation

Dev features (F3 panel, F4 physics tuning, F8 free camera, R kickoff, overlay)
are gated by `OS.is_debug_build()` or explicit `--dev` / `--enable-dev` /
`user://wave_league_dev.cfg`. Debug scenes live in `src/debug/` and are excluded
from exports; `export_presets.cfg` also excludes `docs/*`, `openspec/*` and
markdown files, and exports GDScript as binary tokens. `tools/export.sh` builds
Linux and Windows; a `v*` tag triggers `.github/workflows/release.yml`.

## Test harness

`tests/smoke.gd` and `tests/split_screen_smoke.gd` are headless scripts with
PASS/FAIL checks and a final OK line; `.github/workflows/test.yml` imports assets
and runs both on push and PR. `docs/ROADMAP.md` §6 has the manual regression
checklist and the project's definition of done.

## Capability map

The 14 specs under `openspec/specs/` mirror the `src/` layout:
`wave-simulation`, `jet-ski-control`, `ball-and-arena`, `match-flow`,
`modes-and-roster`, `split-screen`, `bot-ai`, `ui-shell`,
`watercraft-selection`, `audio-system`, `environment-and-gimmicks`,
`settings-and-persistence`, `build-release-and-devtools`,
`test-harness-and-ci`. Every later change declares deltas against these.

## Guardrails

- Explicit type annotations for every variable, parameter and return value.
- Minimal `.tscn` files; build nodes procedurally in `.gd`.
- Scoped edits only; no unrelated refactors or asset changes without request.
- Deterministic wave sampling from one `WaveManager` state and one clock.
- Injection via `setup(...)`, signals instead of polling, nullable optional refs.
- No cyclic class dependencies: modes are stored as `int` in `MatchSettings`.
- Focus hygiene and explicit `get_tree().paused` reset on every transition.
- Classic gamepad navigation in every menu: D-pad/stick moves focus, A accepts, B goes back, LB/RB switches tabs. No control may require a mouse or keyboard.
- No debug overlays, hotkeys or `print()` spam in release builds.

## Known pitfalls

- Mesh water is 240 × 195 segments; never rebuild it per frame, use
  `set_simulation_time`.
- `MatchHUD.setup()` only updates references; add new controls in `_build_ui()`.
- Shader-only vertex animation does not move collision shapes; rigged geometry
  needs colliders kept in sync.
- Headless runs have no audio device; every audio consumer must handle a null
  `AudioManager.instance`.
