# bot-ai Specification

## Purpose

Defines bot behaviour so that unattended slots play a plausible match alongside human players.

## Requirements

### Requirement: Bot drives non-human slots
A bot MUST control every slot that is not assigned to a human player, including shared-screen local matches and bot-vs-bot mode.

#### Scenario: Local match with a free slot
- **GIVEN** three human slots and four hulls in a shared-screen match
- **WHEN** the match starts
- **THEN** a bot drives the remaining slot

### Requirement: Roles and decisions
Bots MUST choose between attacking and defending, use boost and recover from being stuck or capsized.

#### Scenario: Defensive positioning
- **WHEN** the ball is in the bot's own half
- **THEN** the bot moves toward a defensive position rather than chasing its own goal

#### Scenario: Recovery
- **WHEN** a bot is stationary or capsized for an extended period
- **THEN** it recovers to a drivable state and rejoins play

### Requirement: Bots stop outside a match
Bots MUST stop driving when the match is not running or the main menu is shown.

#### Scenario: Menu stops all bots
- **WHEN** the player returns to the main menu
- **THEN** no bot applies throttle or steering input
