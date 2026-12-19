# Spec Delta

## ADDED Requirements

### Requirement: Dolphin ball strikes
A dolphin strike MUST apply an impulse to the ball through the existing ball physics without teleporting it or directly awarding a goal.

#### Scenario: Ball is knocked away
- **WHEN** the dolphin strikes the ball
- **THEN** the ball's velocity changes by an impulse from the contact direction

#### Scenario: No teleport or score shortcut
- **WHEN** a dolphin strike occurs
- **THEN** the ball's position is not set directly and no goal is signalled by the strike itself

#### Scenario: Strikes respect cooldown
- **WHEN** the dolphin contacts the ball repeatedly in quick succession
- **THEN** only 2–3 strikes are counted for the event
