# Spec Delta

## MODIFIED Requirements

### Requirement: Options screens
The options screens MUST expose audio, weather, time of day, gimmicks, graphics, camera, controller, update check and input remapping controls, organized into tabbed groups with only one group's controls visible at a time.

#### Scenario: Live weather change
- **WHEN** the player changes weather in the options screen
- **THEN** the running environment reflects the change without restarting the match

#### Scenario: Controller and camera values
- **WHEN** camera FOV, stiffness, look sensitivity or graphics quality is changed
- **THEN** the active camera and rendering settings update to the chosen values

#### Scenario: Tab switch
- **WHEN** the player switches to another options tab
- **THEN** only that group's controls are visible and interactable and the previous tab's controls are hidden

#### Scenario: Tab switch releases focus
- **WHEN** the player switches tabs while a control has focus
- **THEN** the hidden tab keeps no focused control and gameplay/menu input is not swallowed

## ADDED Requirements

### Requirement: Gamepad back navigation
Pressing gamepad B, Esc or the dedicated back action MUST close the options screen and return to the menu that opened it.

#### Scenario: B closes options from main menu
- **GIVEN** options were opened from the main menu
- **WHEN** the player presses gamepad B
- **THEN** options close and the main menu is shown and usable

#### Scenario: B closes options from pause
- **GIVEN** options were opened from the pause menu
- **WHEN** the player presses gamepad B
- **THEN** options close and the pause menu is shown with the game still paused

#### Scenario: Back does not discard unsaved changes
- **WHEN** the player closes options right after changing a value
- **THEN** the changed value is applied and persisted
