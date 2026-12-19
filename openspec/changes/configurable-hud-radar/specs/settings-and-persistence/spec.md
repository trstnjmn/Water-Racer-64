# Spec Delta

## ADDED Requirements

### Requirement: Persisted HUD visibility
The field-overview visibility setting MUST be stored in the user configuration and restored at startup, with a safe default of visible.

#### Scenario: Survives restart
- **GIVEN** the player disabled the field overview
- **WHEN** the game is restarted
- **THEN** the radar is still hidden

#### Scenario: Default when missing
- **WHEN** the configuration has no value for the field overview
- **THEN** the radar is visible
