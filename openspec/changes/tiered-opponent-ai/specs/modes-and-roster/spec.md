# Spec Delta

## ADDED Requirements

### Requirement: Difficulty selection in setup
The match setup MUST let the player select the opponent difficulty before a match starts, with easy as the default.

#### Scenario: Select tier before start
- **WHEN** the player chooses hard in the setup screen
- **THEN** the following match uses hard-tier bots

#### Scenario: Default tier
- **WHEN** no difficulty has been chosen
- **THEN** the easy tier is used and behaviour is unchanged from today
