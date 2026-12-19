# Spec Delta

## MODIFIED Requirements

### Requirement: Off-shore wave ships
Wave ships MUST inject strong directional cross-waves into the wave field and MUST be represented by the authored container-ship model at the correct scale and orientation.

#### Scenario: Ship wave reaches the pitch
- **GIVEN** a wave ship is active off-shore
- **WHEN** the wave field is evaluated near the pitch
- **THEN** an additional directional cross-wave is present

#### Scenario: Authored model attached
- **WHEN** a wave ship spawns
- **THEN** the container-ship model is visible, aligned with the travel direction and scaled to the arena's proportions

#### Scenario: Pass lifecycle preserved
- **WHEN** a wave ship finishes its pass
- **THEN** the `pass_finished` signal is emitted and the spawner can spawn the next ship

## ADDED Requirements

### Requirement: Ship rendering cost
The container-ship model MUST NOT cast shadows and MUST be hidden together with coastal decor when three or more split views are active.

#### Scenario: No shadow casting
- **WHEN** the ship model is loaded
- **THEN** its meshes are configured without shadow casting

#### Scenario: Hidden in dense split modes
- **WHEN** three or more split views are active
- **THEN** the ship is hidden while its wave injection continues

### Requirement: Ship attitude and waterline
The ship MUST ride high enough that its stern stays above the water and MUST follow waves with a gentle, correctly oriented tilt.

#### Scenario: Raised waterline
- **WHEN** a wave ship pass is active
- **THEN** the ship floats roughly 10–15 percent higher than the original stand-in so the stern is not half submerged

#### Scenario: Gentle wave attitude
- **WHEN** waves tilt the water surface
- **THEN** pitch and roll stay within a small clamp instead of tipping the ship backwards

#### Scenario: Tilt follows the model's forward axis
- **WHEN** the authored model is loaded with its bow rotated to Godot forward
- **THEN** the wave tilt is compensated so it does not invert against the travel direction
