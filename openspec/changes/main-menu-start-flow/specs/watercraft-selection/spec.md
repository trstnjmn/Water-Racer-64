# Spec Delta

## MODIFIED Requirements

### Requirement: Selection before every match
A selection screen MUST open before a match starts, on rematch, on restart and directly from the main menu mode entries, and the world MUST pause while it is open.

#### Scenario: Restart opens selection
- **WHEN** the player restarts a match
- **THEN** the watercraft selection screen opens again before the match resumes

#### Scenario: Back returns to main menu
- **WHEN** the player cancels the selection screen
- **THEN** the screen closes and the main menu is shown

#### Scenario: Mode entry opens selection
- **GIVEN** the main menu is shown
- **WHEN** the player selects Training or 1v1 vs. Bot
- **THEN** the watercraft selection opens immediately with the world paused
