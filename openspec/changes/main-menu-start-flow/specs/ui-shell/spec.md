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
