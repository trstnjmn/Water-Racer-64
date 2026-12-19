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

### Requirement: Classic gamepad menu navigation
Every menu MUST be fully operable with a gamepad: D-pad/stick moves focus, A accepts, B goes back and LB/RB switches option tabs.

#### Scenario: LB and RB switch tabs
- **GIVEN** the options screen is open on a controller
- **WHEN** the player presses RB or LB
- **THEN** the next or previous tab becomes active, wrapping around at the ends

#### Scenario: Tab controls need no mouse
- **WHEN** a player switches tabs with the controller
- **THEN** focus moves into the newly shown group's controls and hidden groups keep no focus

#### Scenario: A and B keep their classic roles
- **WHEN** the player presses A on a focused control or B anywhere in the options
- **THEN** A activates the control and B returns to the calling menu

### Requirement: Options tabs match the design system
Tab headers MUST use the shared palette, fonts and frame styling instead of the engine's default tab appearance.

#### Scenario: Styled tab headers
- **WHEN** the options screen is shown
- **THEN** tab headers use the project's palette colors and fonts for selected, unselected and hovered states
