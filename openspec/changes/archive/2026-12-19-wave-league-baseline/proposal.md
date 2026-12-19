# Proposal

## Why

Wave League has shipped 19 roadmap tasks (WL-001 through WL-019) and 349 green headless smoke checks, but OpenSpec had never been initialized: the only spec-like file was a hand-written `openspec/spec.md` whose active-task section was obsolete. There is no machine-verifiable description of current behavior, so future changes have no baseline to diff against. This change captures the shipped behavior at commit `25f1c5e` as one brownfield baseline and archives it, so `openspec/specs/` becomes the source of truth.

## What Changes

- Add 14 capability specs describing behavior that already exists in code and is covered by the headless smoke suites. No runtime behavior is added, removed, or changed.
- Record the 19 completed roadmap tasks as a completed checklist with their commit references, so the archived change documents what shipped.
- Convert `openspec/spec.md` into a short pointer to `openspec/config.yaml` and the capability specs; migrate its durable guardrails into `docs/ARCHITECTURE.md` and the requirements below.
- Add the English-only artifact rule to `openspec/config.yaml`.
- Update `docs/ROADMAP.md` status/progress references and `README.md` version/docs links so the legacy documents point at the new spec tree.
- **Out of scope:** implementing new features, changing gameplay code, archiving in-flight work, and adding CI validation steps (proposed separately as `add-openspec-validation-to-ci`).

## Capabilities

### New Capabilities

- `wave-simulation`: Gerstner wave field, dynamic impulses, water mesh and buoyancy probes.
- `jet-ski-control`: throttle, steering, air control, boost, jumps and watercraft variants.
- `ball-and-arena`: ball physics, glass arena, goals, boost pads and wave ships.
- `match-flow`: match phases, rules, countdown, results and player statistics.
- `modes-and-roster`: game modes, team rosters, slots and kickoff placement.
- `split-screen`: 2–4 local viewports with per-view cameras and input channels.
- `bot-ai`: bot roles, decisions and recovery.
- `ui-shell`: menus, HUD, theme, input remapping, localization and accessibility.
- `watercraft-selection`: pre-match rider selection and 3D preview, including per-player confirmation in split modes.
- `audio-system`: music mapping, announcer voices and authored sound effects.
- `environment-and-gimmicks`: time of day, weather, coastal scenery and animated animal gimmicks.
- `settings-and-persistence`: validated settings storage and physics tuning.
- `build-release-and-devtools`: production entry point, exports, releases, updater and dev tooling.
- `test-harness-and-ci`: headless smoke suites and their CI workflow.

### Modified Capabilities

None: `openspec/specs/` is empty before this change.

## Impact

- Files: `openspec/config.yaml`, `openspec/specs/**`, `openspec/changes/archive/**`, `openspec/spec.md`, `docs/ROADMAP.md`, `docs/ARCHITECTURE.md`, `README.md`.
- No GDScript, scene, asset, `project.godot`, or workflow files are changed by this baseline.
- `export_presets.cfg` already excludes `openspec/*`, so exports are unaffected.
- After archiving, every later change must declare capability deltas against these 14 specs.
