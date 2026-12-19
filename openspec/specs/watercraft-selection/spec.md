# watercraft-selection Specification

## Purpose

Defines the pre-match rider selection so every human player chooses a watercraft variant before the match starts, in shared and split-screen modes.

## Requirements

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

### Requirement: Three watercraft choices per human slot
The screen MUST let each human player select one of three authored rider models (dolphin, jet-ski rider, shark) directly in the 3D preview by moving left/right with stick, keyboard or mouse, without text-based card rows, and store the choice per start slot.

#### Scenario: Shared screen shows a row per human
- **GIVEN** two human slots and no split-selection mode
- **WHEN** the selection screen opens
- **THEN** each human player has a 3D selection area with the three models visible and no text card row

#### Scenario: Choices reach the hulls
- **WHEN** all players confirm their choices
- **THEN** each hull uses the variant selected for its slot and the choice persists in settings

### Requirement: Per-player confirmation in split modes
In split-selection and shared multiplayer modes each player MUST get an own 3D selection area with an own input device, and the match MUST start only after every human player signals ready.

#### Scenario: Four-player panels
- **GIVEN** four human players in a split match
- **WHEN** the selection screen opens
- **THEN** four 3D selection areas in a 2x2 grid are shown, each with its own models

#### Scenario: Waiting for all players
- **GIVEN** four players are selecting
- **WHEN** players 1 through 3 confirm
- **THEN** the match does not start until player 4 confirms

#### Scenario: Confirmed player changes choice
- **GIVEN** player 1 has confirmed and the match has not started
- **WHEN** player 1 moves the highlight to another model
- **THEN** the stored slot choice updates and the match still waits for the remaining players

### Requirement: 3D preview
The selection screen MUST include an enlarged preview rendered in its own 3D world with three rider meshes, animated water, labels and a highlight ring for the current choice.

#### Scenario: Preview animates while open
- **WHEN** the selection screen is open
- **THEN** the preview water animates and the rider models bob on the surface

#### Scenario: Highlight follows choice
- **WHEN** a player's selected card changes
- **THEN** the highlight ring and stored slot choice update to that card

#### Scenario: Preview stops when closed
- **WHEN** the selection screen is closed
- **THEN** the preview viewport stops rendering

#### Scenario: Enlarged selection area
- **WHEN** the shared selection screen is shown
- **THEN** the 3D area uses a larger frame and render resolution than the compact split panels

### Requirement: Localized labels and cues
Cards and preview labels MUST be localized, and opening the screen MUST play an instructor voice and the selection music track.

#### Scenario: Live localization
- **WHEN** the language is changed while the selection screen is open
- **THEN** card and preview labels refresh to the new language

### Requirement: Direct model selection
The player MUST move the selection between the three models using left/right stick, arrow keys or mouse, and the highlighted model MUST be the current choice.

#### Scenario: Stick moves the highlight
- **GIVEN** the middle rider model is highlighted
- **WHEN** the player pushes the stick right
- **THEN** the next model is highlighted and the stored slot choice updates

#### Scenario: Mouse picks a model
- **WHEN** the player moves the pointer over another rider model
- **THEN** that model becomes the highlighted choice

### Requirement: Confirmation starts the match
Pressing gamepad A or clicking the highlighted model MUST confirm the choice and start the match without a separate confirm button.

#### Scenario: Gamepad confirmation
- **GIVEN** a single human player has highlighted a model
- **WHEN** the player presses A
- **THEN** the choice is confirmed, the selection screen closes and the match starts

#### Scenario: Click confirmation
- **GIVEN** a single human player has highlighted a model
- **WHEN** the player clicks that model
- **THEN** the choice is confirmed and the match starts

### Requirement: Readiness gating in multiplayer
In multiplayer the match MUST start only after every human player confirmed, while already-confirmed players keep their choice visible until the start.

#### Scenario: Confirmed player waits
- **GIVEN** two human players are selecting
- **WHEN** the first player confirms
- **THEN** the match does not start and the first player's chosen model stays highlighted as ready

#### Scenario: Last player starts the match
- **WHEN** the last human player confirms
- **THEN** the match starts for all players with their stored choices

### Requirement: Readiness back navigation
The back action MUST first cancel the acting player's readiness, and only return to the main menu when that player is not ready.

#### Scenario: B cancels readiness
- **GIVEN** a player has confirmed readiness in a multiplayer selection
- **WHEN** that player presses B/back
- **THEN** their readiness is cancelled, the selection screen stays open and the match does not start

#### Scenario: B leaves selection when not ready
- **GIVEN** no readiness is set for the acting player
- **WHEN** that player presses B/back
- **THEN** the selection screen closes and the main menu is shown

### Requirement: Vertical selection layout
The shared selection screen MUST be a vertical list of title, selection area and buttons, without a subtitle or an empty side column.

#### Scenario: No subtitle
- **WHEN** the shared selection screen is shown
- **THEN** no "Wähle dein Fahrzeug für das Rennen" text or equivalent subtitle is visible

#### Scenario: Buttons below the selection
- **WHEN** the shared selection screen is shown
- **THEN** the back button is positioned below the 3D selection area

#### Scenario: Controller navigation preserved
- **WHEN** the player uses the gamepad on the shared selection screen
- **THEN** A/click confirms the highlighted model, B/back cancels readiness or returns to the main menu, and focus stays on visible controls
