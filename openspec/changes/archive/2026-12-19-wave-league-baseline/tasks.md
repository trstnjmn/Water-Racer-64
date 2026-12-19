# Tasks

## 1. Setup and project context

- [x] 1.1 Install the OpenSpec CLI and initialize the project for OpenCode; verify `openspec --version` reports 2.4.1 and `openspec list --json` returns a root object.
- [x] 1.2 Add the English-only artifact rule to `openspec/config.yaml`; verify `openspec instructions create --json` returns the context.

## 2. Baseline spec authoring

- [x] 2.1 Write the proposal and the first eight capability deltas (wave simulation, watercraft control, arena, match flow, modes, split screen, bots, UI); verify `openspec status --change wave-league-baseline --json` lists them as done.
- [x] 2.2 Write the remaining six capability deltas (watercraft selection, audio, environment/gimmicks, settings, build/release, test harness); verify 14 delta files exist under `specs/`.
- [x] 2.3 Write `design.md` documenting the baseline decisions and migration path; verify the file records the archive-merge decision and the risks.
- [x] 2.4 Verify every requirement has a scenario and every scenario has GIVEN/WHEN/THEN; verify `openspec validate wave-league-baseline --strict` passes.

## 3. P0 blocker features (WL-001 to WL-005)

- [x] 3.1 Result screen and match-end flow (WL-001); verify results, rematch and main menu are reachable after `ENDED` with no soft-lock.
- [x] 3.2 Persistent settings via `SettingsStore` (WL-002, `ce7578a`); verify the headless settings roundtrip and bad-file test pass.
- [x] 3.3 Production scene and dev/release separation (WL-003, `e8fe698`); verify `run/main_scene` points at the production scene and release builds have no dev overlay.
- [x] 3.4 Export presets, version and build pipeline (WL-004, `86b840f`); verify both presets are present and the build smoke checks pass.
- [x] 3.5 Roster refactor for N watercraft per team (WL-005, `1b0c489`); verify the 2v2 headless kickoff positions and 1v1/training/bot-vs-bot smoke checks pass.

## 4. Core game features (WL-006 to WL-014)

- [x] 4.1 Match rules with goal limit and mercy rule (WL-006, `1ea93e9`); verify 3 goals at limit 3 and mercy end the match with the correct winner.
- [x] 4.2 Match statistics and result data (WL-007, `ae12a2b`); verify a shot and a goal produce consistent per-player stats and an MVP.
- [x] 4.3 Goal camera, slow motion and goal celebration (WL-008); verify the goal overlay shows only the headline and scoring team, then hides.
- [x] 4.4 Training drills, onboarding and control legend (WL-009); verify the legend is visible by default and can be toggled off and back on.
- [x] 4.5 HUD expansion with radar, team markers and pad status (WL-010, `18202c3`); verify HUD instantiation with 2 and 4 participants passes.
- [x] 4.6 Graphics, camera and controller options (WL-011); verify camera settings reach split views and joypad actions stay on their pad.
- [x] 4.7 Input remapping with persistence (WL-012); verify the input binding roundtrip in the settings smoke checks.
- [x] 4.8 German/English localization (WL-013); verify live refresh and switch-back smoke checks pass.
- [x] 4.9 Accessibility basics including font scale (WL-014); verify the font scale roundtrip in the settings smoke checks.

## 5. Platform features (WL-015 to WL-019)

- [x] 5.1 Two-player split screen (WL-015); verify layout checks for 2, 3 and 4 views with one camera and boost gauge per player.
- [x] 5.2 2v2 with bot teammate and roles (WL-016); verify roster parity, fill-bots and the bot-driven non-human slot checks.
- [x] 5.3 Audio content and dynamic mix (WL-017); verify announcer, music, ducking and authored-SFX smoke checks pass.
- [x] 5.4 VFX and presentation polish (WL-018); verify cover, transition, coast decor, logo and animation smoke checks pass.
- [x] 5.5 Test harness and CI (WL-019); verify `test.yml` imports and runs both suites and they report OK.

## 6. Legacy migration and verification

- [x] 6.1 Convert `openspec/spec.md` into a short English pointer; verify the README documentation link still resolves.
- [x] 6.2 Add `docs/ARCHITECTURE.md` with systems, signals and data flow; verify it describes the production entry point and the 14 capabilities.
- [x] 6.3 Refresh `docs/ROADMAP.md` status/progress references and `README.md` version and docs links; verify no stale main-scene or version claims remain.
- [x] 6.4 Run the full verification set: `openspec validate --all --strict`, `openspec list --all`, `openspec view`, `godot --headless --path . --editor --quit` and both smoke suites; verify all commands exit zero and the working tree contains only intended changes.

## Workflow follow-up

- Archive the change with `openspec archive wave-league-baseline -y` so the 14 deltas merge into `openspec/specs/`.
- Inspect the generated main specs and the archive folder, then run `openspec validate --all --strict` again.
