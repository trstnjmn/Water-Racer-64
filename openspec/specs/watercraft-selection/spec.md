# watercraft-selection Specification

## Purpose

Defines the pre-match rider selection so every human player chooses a watercraft variant before the match starts, in shared and split-screen modes.

## Requirements

### Requirement: Selection before every match
A selection screen MUST open before a match starts, on rematch and on restart, and the world MUST pause while it is open.

#### Scenario: Restart opens selection
- **WHEN** the player restarts a match
- **THEN** the watercraft selection screen opens again before the match resumes

#### Scenario: Back returns to main menu
- **WHEN** the player cancels the selection screen
- **THEN** the screen closes and the main menu is shown

### Requirement: Three watercraft choices per human slot
The screen MUST offer three authored rider models (dolphin, jet-ski rider, shark) and store a choice per start slot.

#### Scenario: Shared screen shows a row per human
- **GIVEN** two human slots and no split-selection mode
- **WHEN** the selection screen opens
- **THEN** one three-card row is shown for each human slot

#### Scenario: Choices reach the hulls
- **WHEN** all players confirm their choices
- **THEN** each hull uses the variant selected for its slot and the choice persists in settings

### Requirement: Per-player confirmation in split modes
In split-selection modes each player MUST get an own panel with an own preview and own input device, and the match MUST start only after every player confirms.

#### Scenario: Four-player panels
- **GIVEN** four human players in a split match
- **WHEN** the selection screen opens
- **THEN** four panel areas in a 2x2 grid with twelve cards and separate previews are shown

#### Scenario: Waiting for all players
- **GIVEN** four players are selecting
- **WHEN** players 1 through 3 confirm
- **THEN** the match does not start until player 4 confirms

### Requirement: 3D preview
The selection screen MUST include a preview rendered in its own 3D world with three rider meshes, animated water, labels and a highlight ring for the current choice.

#### Scenario: Preview animates while open
- **WHEN** the selection screen is open
- **THEN** the preview water animates and the rider models bob on the surface

#### Scenario: Highlight follows choice
- **WHEN** a player's selected card changes
- **THEN** the highlight ring and stored slot choice update to that card

#### Scenario: Preview stops when closed
- **WHEN** the selection screen is closed
- **THEN** the preview viewport stops rendering

### Requirement: Localized labels and cues
Cards and preview labels MUST be localized, and opening the screen MUST play an instructor voice and the selection music track.

#### Scenario: Live localization
- **WHEN** the language is changed while the selection screen is open
- **THEN** card and preview labels refresh to the new language
