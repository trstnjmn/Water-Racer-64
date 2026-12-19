# ui-shell Specification

## Purpose

Defines the player-facing interface: menu navigation, HUD, presentations overlays, localization, accessibility and camera options.

## Requirements

### Requirement: Menu navigation and focus hygiene
Menus MUST be operable with keyboard, mouse and gamepad while the tree is paused, and hidden menus MUST NOT keep a focused control.

#### Scenario: Pause menu stays usable
- **WHEN** the game is paused and the pause menu is shown
- **THEN** its buttons accept keyboard, mouse and gamepad input

#### Scenario: No ghost focus
- **WHEN** a menu is hidden
- **THEN** no control inside it keeps focus and gameplay input is not swallowed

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

### Requirement: HUD information
The HUD MUST show score, clock, a radar with arena, pads, ball and all participants, projected team markers and a weather icon, without any pad-count text caption.

#### Scenario: Radar shows all participants
- **GIVEN** four participants are active
- **WHEN** the HUD is updated
- **THEN** the radar and team markers include all four hulls

#### Scenario: No pad-count caption
- **WHEN** the radar is visible during a match
- **THEN** no `PADS x/y` or equivalent pad-count text label is shown
- **AND** active and cooling-down pads are still distinguishable on the radar

### Requirement: Countdown and goal overlays
Countdown MUST show only the countdown number, and a goal MUST show only the GOAL headline, the scoring team and a celebration.

#### Scenario: Countdown display
- **WHEN** the countdown ticks
- **THEN** the overlay shows a single number with no kickoff caption and hides at zero

#### Scenario: Goal display
- **WHEN** a goal is scored
- **THEN** the overlay shows the GOAL headline and scoring team, without extra text, rule banner or icon, and hides again afterwards

### Requirement: Startup cover and transitions
A startup cover MUST show the cover image with a start hint, and scene transitions MUST use a wave wipe that does not start half-covered.

#### Scenario: Cover dismissed by gamepad
- **WHEN** the player presses gamepad A on the cover
- **THEN** the cover disappears and the startup voice is cancelled

#### Scenario: Wipe uses real time
- **WHEN** a cover or uncover transition runs
- **THEN** the wipe starts at zero width (or full width for uncover) and its duration uses real time, not scaled time

### Requirement: Localization and accessibility
All interface text MUST be available in German and English with live refresh, and a font scale setting MUST enlarge UI text.

#### Scenario: Language switch
- **WHEN** the language is switched while a menu is open
- **THEN** all visible labels, including hardcoded section labels, update immediately

#### Scenario: Font scale
- **WHEN** the font scale is increased
- **THEN** menu and HUD text is rendered larger and persists

### Requirement: Camera presentation
The chase camera MUST scale FOV with speed, support a ball-cam toggle and MUST NOT spin the view when the watercraft flips.

#### Scenario: Ball-cam toggle
- **WHEN** the player toggles ball-cam
- **THEN** the camera switches between ball focus and heading focus

#### Scenario: Flip keeps view stable
- **WHEN** the watercraft performs a flip
- **THEN** the camera does not rotate with the flip

### Requirement: Training overlay
Training MUST show a control legend by default and allow toggling it off and back on.

#### Scenario: Legend toggle
- **WHEN** the player hides the training legend
- **THEN** it stays hidden until the player toggles it back on

### Requirement: Radar visibility option
The player MUST be able to disable the field overview in the options, and disabling it MUST hide only the radar.

#### Scenario: Live hide
- **WHEN** the player turns the field overview off in options during a match
- **THEN** the radar disappears while score, clock, team markers, weather icon and boost gauges remain

#### Scenario: Re-enable
- **WHEN** the player turns the field overview back on
- **THEN** the radar reappears with correct arena, pads, ball and participant markers

#### Scenario: No per-frame cost when hidden
- **WHEN** the field overview is hidden
- **THEN** the radar performs no geometry or label updates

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
