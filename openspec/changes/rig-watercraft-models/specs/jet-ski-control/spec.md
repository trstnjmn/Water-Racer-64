# Spec Delta

## MODIFIED Requirements

### Requirement: Rider animation
The rider MUST visibly lean into acceleration and turns and react to landings through rigged animations driven by the shared simulation clock.

#### Scenario: Rider leans into a turn
- **WHEN** the watercraft steers under throttle
- **THEN** the rider pose leans into the turn without separating from the hull

#### Scenario: Animation follows simulation time
- **WHEN** the simulation clock is stopped
- **THEN** rider animation does not advance with wall time

## ADDED Requirements

### Requirement: Rigged watercraft models
All three watercraft rider models MUST have a skeleton with idle, lean/steer and reaction animations, and animal riders MUST have swimming motion.

#### Scenario: Skeleton present
- **WHEN** any of the three rider models is loaded
- **THEN** a skeleton with animatable bones is available

#### Scenario: Animal riders swim
- **GIVEN** the dolphin or shark rider is selected
- **WHEN** the match is running
- **THEN** its rig plays a swimming animation while the hull moves

#### Scenario: Reaction to landing
- **WHEN** the watercraft lands heavily
- **THEN** the rider plays a landing/capsize reaction and returns to idle

### Requirement: Collision stays in sync with rigged geometry
Collision shapes MUST follow rigged geometry or MUST exclude animated parts; shader-only vertex animation SHALL NOT be used as the sole motion source.

#### Scenario: Animated part excluded
- **WHEN** an animated rider part is not covered by a collider
- **THEN** that part does not create a mismatch between visible model and collision shape
