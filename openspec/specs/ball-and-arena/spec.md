# ball-and-arena Specification

## Purpose

Defines the playfield, its goals and pickups, and how the ball and watercraft interact with the glass enclosure and the water.

## Requirements

### Requirement: Pitch dimensions and enclosure
The arena MUST be approximately 100 m by 65 m with two opposing goals and a transparent glass enclosure with chamfered corners.

#### Scenario: Ball rebounds from glass
- **WHEN** the ball strikes a glass wall or the ceiling
- **THEN** it rebounds or briefly slides along the surface instead of leaving the playfield

#### Scenario: Waves pass underneath
- **WHEN** ocean waves move through the arena
- **THEN** the enclosure does not block the water surface underneath it

### Requirement: No wall driving
Watercraft MUST NOT be able to drive normally along walls, but jumping, air-jumping and boosting off walls SHALL remain possible.

#### Scenario: Wall contact without propulsion
- **WHEN** a watercraft is pressed against a wall on the water surface
- **THEN** water propulsion does not let it drive up or along the wall
- **AND** a jump or boost from the wall is still possible

### Requirement: Ball physics
The ball MUST behave as a rigid body subject to buoyancy, wave drift, glass collision and goal triggers.

#### Scenario: Ball on waves
- **WHEN** the ball floats on the wave field
- **THEN** buoyancy and wave drift move it with the surface

#### Scenario: Goal detection
- **WHEN** the ball enters a goal trigger zone
- **THEN** a goal is signalled for the corresponding team

### Requirement: Boost pads
Boost pads MUST float on the waves, refill the boost of a touching watercraft and respawn after a cooldown.

#### Scenario: Pad state visible on radar
- **WHEN** a boost pad is on cooldown
- **THEN** the HUD radar shows it as inactive until it respawns

### Requirement: Off-shore wave ships
Wave ships MUST inject strong directional cross-waves into the wave field.

#### Scenario: Ship wave reaches the pitch
- **GIVEN** a wave ship is active off-shore
- **WHEN** the wave field is evaluated near the pitch
- **THEN** an additional directional cross-wave is present

### Requirement: Kickoff placement
The ball MUST be parked during countdown, then dropped at kickoff, and participants MUST be placed with roughly 4 m spacing.

#### Scenario: Countdown to kickoff
- **GIVEN** a match is in countdown
- **WHEN** the countdown completes
- **THEN** the ball is released at the centre and each team is at its kickoff positions
