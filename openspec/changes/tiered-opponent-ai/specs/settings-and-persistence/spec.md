# Spec Delta

## ADDED Requirements

### Requirement: Persisted difficulty
The difficulty selected per mode MUST be stored in the user configuration, validated and restored at startup.

#### Scenario: Survives restart
- **GIVEN** the player selected hard for 2v2
- **WHEN** the game is restarted
- **THEN** hard is still the active difficulty for 2v2 while other modes keep their own values

#### Scenario: Invalid or missing value
- **WHEN** the configuration contains an out-of-range or missing difficulty value for a mode
- **THEN** that mode falls back to easy without an error and other modes are unaffected
