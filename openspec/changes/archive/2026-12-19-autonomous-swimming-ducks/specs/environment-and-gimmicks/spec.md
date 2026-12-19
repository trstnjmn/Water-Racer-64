# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
