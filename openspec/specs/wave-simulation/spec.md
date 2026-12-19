# wave-simulation Specification

## Purpose

Defines the shared wave field that both water rendering and physics sample, so the visible surface and the forces acting on floating bodies always agree.

## Requirements

### Requirement: Single wave state for rendering and physics
The system MUST evaluate wave height and surface normal from one simulation clock, and visual water displacement and physics probes MUST sample the same state.

#### Scenario: Water mesh and buoyancy agree
- **GIVEN** a match is running with an active simulation clock
- **WHEN** the water surface is displaced at a world position
- **THEN** a buoyancy probe at that position samples the same wave height and normal for the same clock value

#### Scenario: Pause freezes the wave state
- **WHEN** the match simulation clock is stopped
- **THEN** wave evaluation no longer advances with wall time

### Requirement: Dynamic wave impulses
The system SHALL accept transient wave impulses from off-shore ships and jet-ski wakes and include them in height and normal evaluation until they expire.

#### Scenario: Wake influences the surface
- **GIVEN** a jet-ski is producing a wake
- **WHEN** a wave height query is made near the wake origin
- **THEN** the query includes the additional wake displacement for the current simulation time

#### Scenario: Impulse budget is bounded
- **WHEN** more than 32 dynamic impulses are registered
- **THEN** the weakest impulse is evicted and strong ship waves are retained
- **AND** the active impulse count never exceeds 32

### Requirement: Multi-point buoyancy sampling
Floating bodies MUST sample wave height at multiple hull points and receive depth-scaled upward buoyancy plus hydrodynamic drag.

#### Scenario: Hull settles on the surface
- **GIVEN** a jet-ski resting partly below the surface
- **WHEN** buoyancy is applied at bow, stern and flank sample points
- **THEN** the body is pushed upward in proportion to immersion depth and damped by drag

### Requirement: Water rendering is driven by simulation time
The water mesh MUST be updated through a simulation-time value rather than rebuilt every frame.

#### Scenario: Frame update without mesh rebuild
- **WHEN** the simulation clock advances during a frame
- **THEN** the water mesh uses the new simulation time without regenerating its geometry
