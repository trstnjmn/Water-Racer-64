# Spec Delta

## ADDED Requirements

### Requirement: Direct mode start from main menu
Selecting a mode entry in the main menu MUST start its flow immediately without a separate start button.

#### Scenario: Training starts selection directly
- **GIVEN** the main menu is shown
- **WHEN** the player selects Training
- **THEN** training mode is set and the watercraft selection opens without another confirmation

#### Scenario: 1v1 starts selection directly
- **GIVEN** the main menu is shown
- **WHEN** the player selects 1v1 vs. Bot
- **THEN** 1v1 mode is set and the watercraft selection opens without another confirmation

#### Scenario: Multiplayer keeps its setup
- **GIVEN** the main menu is shown
- **WHEN** the player selects Multiplayer
- **THEN** the multiplayer setup opens first and the watercraft selection follows after its confirmation
