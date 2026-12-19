# Design

## Context

See `proposal.md` for motivation. `BotController` currently implements attack/defense roles, boost use and recovery with fixed constants. `GameRoot` builds bots per non-human slot, `MultiplayerSetup` chooses player count, split and human/bot slots, and `MatchSettings`/`SettingsStore` persist options.

## Goals / Non-Goals

**Goals:** three tiers with easy identical to today, medium/hard stronger through decision quality only, and a persisted setup choice.

**Non-Goals:** new modes, per-player mixed difficulties, machine learning, or changing hull physics for bots.

## Decisions

1. **One tier value per mode (easy/medium/hard) in `MatchSettings`**, keyed by the existing mode index and mirroring the mode-as-int convention to avoid cyclic class dependencies. Alternative: one global profile value; rejected by the user's decision for per-mode difficulty.
2. **Parameterize existing bot constants** (reaction delay, prediction horizon, boost threshold, recovery delay) by tier instead of writing a second controller. Alternative: separate controller scripts per tier; rejected because it duplicates the recovery and role logic.
3. **No physics cheats**: same hull, boost tank, arena and wave rules for every tier.
4. **One tier for all bots in a match, taken from the active mode's stored value**; per-bot overrides are out of scope for the first pass.

## Risks / Trade-offs

- [Easy could change accidentally through parameterization] → Keep easy values byte-equivalent to current constants and add a regression check.
- [Hard bots could feel unfair in 2v2/4-player modes] → Tune prediction horizon first; verify with headless match checks rather than feel alone.
- [New setting keys in old configs] → Missing or invalid per-mode values fall back to easy individually, consistent with existing validation.

## Migration Plan

1. Add the tier setting and setup control with persistence.
2. Parameterize bot constants; keep easy unchanged.
3. Add checks for reaction, prediction, boost use and no-cheat constraints.
4. Run `openspec validate` and both suites.

## Open Questions

- Should hard-tier bots get team-role coordination (one attacks, one defends) in 2v2?
