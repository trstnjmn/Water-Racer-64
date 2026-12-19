# settings-and-persistence Specification

## Purpose

Defines how player settings survive restarts and how invalid or partial stored data is handled without breaking the game.

## Requirements

### Requirement: Persisted settings
Match, audio, environment, gimmick, camera, graphics, input-binding and watercraft-slot settings MUST be stored in a user configuration file and restored at startup.

#### Scenario: Roundtrip after restart
- **GIVEN** a player changes goal limit, mercy rule, font scale, language, input binding and a watercraft slot
- **WHEN** the game is restarted
- **THEN** all values are restored unchanged

#### Scenario: Missing file uses defaults
- **WHEN** the configuration file does not exist
- **THEN** the game starts with default values and no errors

### Requirement: Validation and clamping
Loaded values MUST be validated and clamped to their allowed ranges before being applied.

#### Scenario: Out-of-range value
- **WHEN** the configuration file contains a volume above 1.0 or an invalid mode index
- **THEN** the value is clamped or replaced by its default and the game continues

#### Scenario: Defective file
- **WHEN** the configuration file is truncated or malformed
- **THEN** defaults are used with a warning and no crash

### Requirement: Debounced saving
Settings changes MUST be written without one disk write per slider event, and MUST also be saved on quit.

#### Scenario: Slider changes
- **WHEN** a volume slider emits many changes quickly
- **THEN** a single debounced save (about 0.5 s) is performed plus a save on shutdown

### Requirement: Single source of truth
Live systems MUST receive settings through the shared settings object rather than storing their own copies.

#### Scenario: Shared instance
- **WHEN** the main menu changes an option
- **THEN** the pause menu and match startup see the same updated value

### Requirement: Persisted HUD visibility
The field-overview visibility setting MUST be stored in the user configuration and restored at startup, with a safe default of visible.

#### Scenario: Survives restart
- **GIVEN** the player disabled the field overview
- **WHEN** the game is restarted
- **THEN** the radar is still hidden

#### Scenario: Default when missing
- **WHEN** the configuration has no value for the field overview
- **THEN** the radar is visible
