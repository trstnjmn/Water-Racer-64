# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
