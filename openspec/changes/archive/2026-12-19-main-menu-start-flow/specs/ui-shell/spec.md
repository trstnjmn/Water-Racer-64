# Spec Delta

## ADDED Requirements

### Requirement: Main menu start flow
The main menu MUST offer mode entries as the primary actions and MUST NOT contain a separate "Match starten" start button.

#### Scenario: No separate start button
- **WHEN** the main menu is shown
- **THEN** no "Match starten" control is present while resume, options and quit remain available

#### Scenario: Focus after removal
- **WHEN** the main menu is shown without the start button
- **THEN** the first mode entry can hold focus and keyboard/gamepad navigation still works

### Requirement: Vertical main menu actions
The main menu MUST list its actions as one vertical stack of equally sized buttons, without subtitle, mode caption or caption icon.

#### Scenario: Uniform button sizes
- **WHEN** the main menu is shown
- **THEN** Training, 1v1 vs. Bot, Multiplayer, Fortsetzen, Optionen and Beenden share the same minimum height and are stacked vertically

#### Scenario: No subtitle or caption
- **WHEN** the main menu is shown
- **THEN** no "Rocket League trifft Wave Race" subtitle, no "Modus wählen" label and no icon beside it is visible
