# Proposal

## Why

Bot opponents currently have one behaviour level. The player wants three difficulty tiers, with the current behaviour as the easiest, plus a medium and a hard tier that are noticeably stronger without changing the rules of the match.

## What Changes

- Introduce easy, medium and hard bot tiers; easy MUST preserve today's behaviour unchanged.
- Make medium and hard differ through reaction time, prediction, boost usage, positioning and recovery, not through cheats like extra speed or infinite boost.
- Expose the tier per game mode in the match setup and persist one value per mode, defaulting to easy.
- Keep team rosters, modes, signals and the existing bot-stop behavior.
- Add headless checks that differentiate the tiers and verify easy stays equivalent to today's behaviour.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `bot-ai`: add difficulty tiers and tier-dependent decision quality.
- `modes-and-roster`: add difficulty selection to match setup.
- `settings-and-persistence`: persist the chosen difficulty.

## Impact

- Files: `src/ai/bot_controller.gd`, `src/game/game_root.gd`, `src/ui/multiplayer_setup.gd`, `src/ui/match_settings.gd`, `src/ui/wl_i18n.gd`, `tests/smoke.gd`, `tests/split_screen_smoke.gd`, `docs/ROADMAP.md`.
