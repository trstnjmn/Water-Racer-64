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
