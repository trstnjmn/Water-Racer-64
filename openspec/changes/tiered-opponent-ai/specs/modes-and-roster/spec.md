# Spec Delta

## ADDED Requirements

### Requirement: Difficulty selection in setup
The match setup MUST let the player select the opponent difficulty for the currently selected mode, with easy as the default for each mode.

#### Scenario: Select tier before start
- **WHEN** the player chooses hard in the setup screen for a mode
- **THEN** the following match in that mode uses hard-tier bots

#### Scenario: Default tier per mode
- **WHEN** no difficulty has been chosen for a mode
- **THEN** the easy tier is used for that mode and behaviour is unchanged from today

#### Scenario: Switching modes loads its tier
- **GIVEN** 1v1 is set to medium and 2v2 to hard
- **WHEN** the player switches the selected mode from 1v1 to 2v2
- **THEN** the setup shows hard and the next match uses hard-tier bots
