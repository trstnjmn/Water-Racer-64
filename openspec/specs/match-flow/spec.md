# match-flow Specification

## Purpose

Defines the lifecycle of a match from countdown to result, including configurable win rules, overtime, statistics and the result screen flow.

## Requirements

### Requirement: Match phases
A match MUST progress through countdown, playing, goal celebration, overtime and ended phases, with score and clock updated throughout.

#### Scenario: Countdown sequence
- **WHEN** a match starts
- **THEN** a 3-2-1 countdown emits one tick per second and the playing phase begins after it

#### Scenario: Goal pause and kickoff
- **WHEN** a goal is scored
- **THEN** the match enters a goal celebration phase before returning to the next kickoff

### Requirement: Configurable goal limit and mercy rule
The match MUST support a configurable goal limit (unlimited, 3, 5, 7 or 10 goals) and a mercy difference (off, +3, +5 or +7), and end once either is reached.

#### Scenario: Goal limit ends the match
- **GIVEN** the goal limit is 3
- **WHEN** the third goal is scored
- **THEN** the match ends after the goal celebration with the leading team as winner

#### Scenario: Mercy rule ends the match
- **GIVEN** a mercy difference is configured
- **WHEN** a team leads by that difference
- **THEN** the match ends with that team as winner

#### Scenario: Training ignores the rules
- **GIVEN** training mode is active
- **WHEN** goals are scored
- **THEN** neither the goal limit nor the mercy rule ends the match

### Requirement: Overtime with golden goal
A tied match at time expiry MUST enter overtime and end with the first goal scored.

#### Scenario: Golden goal
- **GIVEN** the match is tied when the clock expires
- **WHEN** a team scores during overtime
- **THEN** the match ends immediately with that team as winner

### Requirement: Player statistics
The system MUST record goals, shots, saves, ball possession, top speed and boost usage per participant, with defined thresholds.

#### Scenario: Shot and save classification
- **WHEN** the ball is touched at more than 6 m/s toward the opposing goal
- **THEN** a shot is counted for that player
- **AND** a touch inside the own third at that speed toward the own goal counts as a save

#### Scenario: Statistics survive a goal pause
- **WHEN** a goal celebration phase ends
- **THEN** accumulated statistics are unchanged and results show team totals, per-player values and an MVP

### Requirement: Result screen and rematch
When a match ends, the system MUST show a result overlay with score, statistics, rematch and main-menu actions, without soft-locking input.

#### Scenario: Rematch keeps settings
- **WHEN** the player chooses rematch on the result screen
- **THEN** a new match starts with identical settings and the overlay closes

#### Scenario: Escape to main menu
- **WHEN** the player returns to the main menu after a match
- **THEN** the tree is unpaused, the result overlay closes and the menu is operable

### Requirement: No goals while in menu
Goals MUST NOT be counted while a menu is active or the match is not running.

#### Scenario: Menu active
- **GIVEN** the main menu is shown
- **WHEN** a goal signal would be processed
- **THEN** the score remains unchanged
