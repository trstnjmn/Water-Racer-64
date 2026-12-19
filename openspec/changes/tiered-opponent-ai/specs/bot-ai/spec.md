# Spec Delta

## ADDED Requirements

### Requirement: Three difficulty tiers
Bots MUST support easy, medium and hard tiers, with easy preserving the current behaviour and higher tiers improving decision quality rather than granting unfair physical advantages.

#### Scenario: Easy unchanged
- **GIVEN** the easy tier is selected
- **WHEN** a bot plays a match
- **THEN** its behaviour matches the current single-level bot behaviour

#### Scenario: Hard reacts faster
- **GIVEN** the hard tier is selected
- **WHEN** the ball changes direction quickly
- **THEN** the bot adjusts its target earlier than an easy-tier bot

#### Scenario: No cheating
- **WHEN** any tier is used
- **THEN** bots obey the same hull physics, boost tank and arena rules as human players

#### Scenario: Tier applies to all bots
- **GIVEN** a difficulty tier is selected
- **WHEN** a match with several bots starts
- **THEN** every bot uses that tier

#### Scenario: Active mode selects the tier
- **GIVEN** the active mode's stored difficulty is hard
- **WHEN** a match in that mode starts
- **THEN** its bots use the hard tier regardless of other modes' values

## MODIFIED Requirements

### Requirement: Roles and decisions
Bots MUST choose between attacking and defending, use boost and recover from being stuck or capsized, with decision quality determined by the selected difficulty tier.

#### Scenario: Defensive positioning
- **WHEN** the ball is in the bot's own half
- **THEN** the bot moves toward a defensive position rather than chasing its own goal

#### Scenario: Recovery
- **WHEN** a bot is stationary or capsized for an extended period
- **THEN** it recovers to a drivable state and rejoins play

#### Scenario: Medium uses boost deliberately
- **GIVEN** the medium tier is selected
- **WHEN** the bot has a clear path to the ball or its own goal
- **THEN** it spends boost on that opportunity instead of boosting at random

#### Scenario: Hard predicts the ball
- **GIVEN** the hard tier is selected
- **WHEN** the ball is moving across the pitch
- **THEN** the bot targets an intercept point ahead of the ball rather than its current position
