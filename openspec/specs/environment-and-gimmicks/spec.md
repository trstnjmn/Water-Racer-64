# environment-and-gimmicks Specification

## Purpose

Defines the switchable mood, weather and animal gimmicks that decorate the pitch without breaking core match play.

## Requirements

### Requirement: Individually switchable mood and weather
Time of day (sunny day, sunset evening) and weather (clear, rain, storm) MUST be individually switchable, with storm producing rougher waves, wind forces and heavier spray.

#### Scenario: Storm weather
- **WHEN** storm weather is enabled
- **THEN** wave amplitude, lateral wind forces and spray increase while the match continues

#### Scenario: Independent toggles
- **WHEN** time of day changes
- **THEN** the current weather setting is unchanged

### Requirement: Coastal decor
Coastal decor MUST be grouped, cast no shadows, and be hideable independently of lighting for split-screen performance.

#### Scenario: Hide decor without losing light
- **WHEN** coastal decor is hidden for split-screen
- **THEN** the decor group is invisible but world lighting remains active

### Requirement: Individually toggleable gimmicks
Dolphin waves, dolphin opponent, ducks and whale MUST each be toggleable and reset cleanly on match restart.

#### Scenario: Gimmick off hides its actors
- **WHEN** a gimmick is toggled off
- **THEN** its actors become invisible and non-collidable

#### Scenario: Reset restores enabled gimmicks
- **WHEN** gimmicks are reset at match restart
- **THEN** enabled gimmicks become visible and active again

### Requirement: Whale behaviour
The whale MUST surface, swim across the pitch, dive again, and only be collidable while surfaced, using a collider baked from its model that follows the visual root.

#### Scenario: Collider follows animation
- **GIVEN** the whale is surfaced
- **WHEN** the whale swims and rolls with the waves
- **THEN** the baked trimesh collider stays aligned with the visible model and is enabled

#### Scenario: Idle whale is harmless
- **WHEN** the whale is idle or diving
- **THEN** its collider is disabled and the fluke rig keeps animating

### Requirement: Dolphin behaviour
Dolphins MUST follow the wave attitude and animate their flukes with a two-bone rig.

#### Scenario: Dolphin fluke beats
- **WHEN** a dolphin gimmick is active
- **THEN** its fluke beats via the rig while its body follows the wave surface

### Requirement: Duck behaviour
Ducks MUST be four light rigid bodies that land on the water, swim around autonomously, stay there, right themselves, flap their wings and quack on contact.

#### Scenario: Ducks land and stay
- **WHEN** ducks are enabled
- **THEN** four ducks become visible and collidable on the water and do not fly away

#### Scenario: Capsized duck rights itself
- **WHEN** a duck is pushed over by a hull or the ball
- **THEN** it returns upright, plays a rate-limited quack and remains visible after a match reset

#### Scenario: Autonomous swimming
- **GIVEN** ducks are enabled and no hull or ball is touching them
- **WHEN** the simulation clock advances
- **THEN** the ducks move across the water on their own with changing directions

#### Scenario: Wing and paddle animation
- **WHEN** a duck swims
- **THEN** its wing pivots and paddling motion animate with the movement

#### Scenario: Stops with the simulation clock
- **WHEN** the match simulation clock is stopped
- **THEN** duck swimming and animation do not advance with wall time

### Requirement: Gimmicks stop outside a match
Weather wind and gimmicks MUST stop when the main menu is shown and reactivate on restart.

#### Scenario: Menu stops wind
- **WHEN** the player returns to the main menu
- **THEN** weather wind and gimmick actors stop until the match restarts

### Requirement: Bounded wandering
Autonomous duck movement MUST stay within the arena water area, follow the wave surface and not disturb core match play.

#### Scenario: Stays inside the arena
- **GIVEN** ducks are swimming autonomously
- **WHEN** a duck approaches the arena boundary
- **THEN** it turns back instead of leaving the playable water area

#### Scenario: Follows the wave surface
- **WHEN** waves pass under a swimming duck
- **THEN** the duck stays on the surface and follows the wave attitude

#### Scenario: Still pushable
- **WHEN** a hull or the ball pushes a swimming duck
- **THEN** the push displaces it and it resumes autonomous swimming afterwards

#### Scenario: Visible wandering in different directions
- **WHEN** ducks swim autonomously
- **THEN** they move at roughly 1.5–2 m/s despite linear damping and each duck follows its own changing random direction
