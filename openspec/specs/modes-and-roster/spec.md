# modes-and-roster Specification

## Purpose

Defines the selectable game modes and how human players, bots and team rosters are assembled for a match.

## Requirements

### Requirement: Six game modes
The system MUST offer training, 1v1, bot-vs-bot, 2v2, local split-screen and shared-screen local multiplayer.

#### Scenario: Training mode
- **WHEN** training is started
- **THEN** no opponent is present, match time is unlimited and the ball can be reset

#### Scenario: Bot-vs-bot mode
- **WHEN** bot-vs-bot is started
- **THEN** both teams are controlled by bots and the camera and HUD follow one team

### Requirement: Team rosters with up to four hulls
The match MUST support team lists instead of a fixed pair of participants, with 2v2 and larger local setups.

#### Scenario: 2v2 kickoff
- **GIVEN** two players per team are configured
- **WHEN** kickoff is performed
- **THEN** team A starts at the negative-z side and team B at the positive-z side with staggered positions

#### Scenario: Slot parity
- **WHEN** rosters are built from start slots
- **THEN** even slots belong to team A and odd slots to team B, and parked slots are skipped

### Requirement: Multiplayer setup
The multiplayer setup MUST let players choose 2 to 4 slots, toggle split-screen and mark each slot as human or bot.

#### Scenario: Player count and split toggle
- **WHEN** the player count or split toggle changes in the setup screen
- **THEN** the resulting roster and view layout reflect the new values at match start

#### Scenario: Fill bots
- **WHEN** fill-bots is enabled
- **THEN** unused slots are filled by bots; when disabled, the extra hulls are parked

### Requirement: Local shared screen
Local multiplayer MUST be playable on a shared screen without split viewports.

#### Scenario: Three active hulls, one view
- **GIVEN** three human slots and split disabled
- **WHEN** the match starts
- **THEN** three hulls are active, the main camera is used and a bot drives any non-human slot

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
