# Spec Delta

## ADDED Requirements

### Requirement: Persisted difficulty
The selected difficulty MUST be stored in the user configuration, validated and restored at startup.

#### Scenario: Survives restart
- **GIVEN** the player selected hard
- **WHEN** the game is restarted
- **THEN** hard is still the active difficulty

#### Scenario: Invalid value
- **WHEN** the configuration contains an out-of-range difficulty value
- **THEN** the value falls back to easy without an error
