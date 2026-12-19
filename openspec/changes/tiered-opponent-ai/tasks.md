# Tasks

## 1. Setting and setup

- [ ] 1.1 Add the difficulty value to `MatchSettings` with easy default, validation and persistence; verify a headless roundtrip and invalid-value fallback.
- [ ] 1.2 Add a localized difficulty control to match setup; verify the chosen tier reaches the next match's bots.

## 2. Bot tiers

- [ ] 2.1 Parameterize bot reaction, prediction, boost and recovery constants by tier while keeping easy values unchanged; verify the easy-tier regression check passes.
- [ ] 2.2 Implement medium deliberate boost use and hard intercept targeting; verify tier-differentiating headless checks pass.
- [ ] 2.3 Verify bots still obey the same hull physics, boost tank and arena rules in every tier.

## 3. Verification

- [ ] 3.1 Extend both smoke suites for tier selection, persistence and behaviour differences; verify both suites report OK.
- [ ] 3.2 Run `openspec validate tiered-opponent-ai --strict`; verify it passes.
