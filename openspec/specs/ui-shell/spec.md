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
The options screens MUST expose audio, weather, time of day, gimmicks, graphics, camera, controller, update check and input remapping controls.

#### Scenario: Live weather change
- **WHEN** the player changes weather in the options screen
- **THEN** the running environment reflects the change without restarting the match

#### Scenario: Controller and camera values
- **WHEN** camera FOV, stiffness, look sensitivity or graphics quality is changed
- **THEN** the active camera and rendering settings update to the chosen values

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
