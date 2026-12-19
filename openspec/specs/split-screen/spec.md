# split-screen Specification

## Purpose

Defines how two to four local players receive independent views and input channels while sharing one match simulation.

## Requirements

### Requirement: One view per local player
For 2, 3 or 4 local players the system MUST create one SubViewport, one camera and one boost gauge per player in a grid layout.

#### Scenario: Four-player layout
- **GIVEN** four local players are configured
- **WHEN** the split layout is built
- **THEN** four SubViewports with four cameras and four boost gauges exist in four grid slots, each targeting its own hull

#### Scenario: Real render size
- **WHEN** a split viewport is activated
- **THEN** it renders at a non-zero size matching its grid cell

### Requirement: Independent input channels
Each split view MUST listen only on its own gamepad channel and MUST NOT be driven by another player's device.

#### Scenario: Per-view pad channel
- **GIVEN** two split views are active
- **WHEN** a joypad action arrives on slot 0's device
- **THEN** only view 0 reacts and view 1 is unaffected

#### Scenario: Main camera released
- **WHEN** split views are active
- **THEN** the main camera is released and does not consume player input

### Requirement: Split overlay presentation
The split layout MUST live under a CanvasLayer, fill the viewport and stay visible over the match.

#### Scenario: Overlay fills the screen
- **WHEN** the split overlay is shown
- **THEN** its container covers the full viewport and remains above the 3D world

### Requirement: Coastal decor in split modes
Coastal decor MUST be hidden when three or more split views are active, without disabling world lighting.

#### Scenario: Decor hidden for 3 views
- **WHEN** a three-view split match starts
- **THEN** the decor group is invisible while lighting remains active

#### Scenario: Decor restored outside split
- **WHEN** the split layout is deactivated
- **THEN** the decor group is visible again

### Requirement: Clean teardown and restart
Returning to the main menu MUST fully stop the simulation and the split views; restarting MUST reactivate everything.

#### Scenario: Menu teardown
- **WHEN** the player returns to the main menu during a split match
- **THEN** the simulation clock, match manager, bots, weather wind and gimmicks stop, viewports stop rendering, hulls are parked, the ball is frozen, resume is disabled and the tree is unpaused

#### Scenario: Restart reactivates
- **WHEN** the player restarts from the menu
- **THEN** the clock, match, viewport rendering, gimmicks and weather are active again
