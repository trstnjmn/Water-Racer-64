# Spec Delta

## MODIFIED Requirements

### Requirement: Dolphin behaviour
Dolphins MUST follow the wave attitude and animate their flukes with a two-bone rig, and the dolphin opponent MUST appear as a randomly timed event, strike the ball two or three times, then dive and disappear.

#### Scenario: Dolphin fluke beats
- **WHEN** a dolphin gimmick is active
- **THEN** its fluke beats via the rig while its body follows the wave surface

#### Scenario: Random appearance
- **GIVEN** the dolphin opponent gimmick is enabled and a match is running
- **WHEN** the event timer elapses at a randomized interval
- **THEN** the dolphin surfaces somewhere on the pitch like the whale or passing ship

#### Scenario: Two to three strikes
- **WHEN** the dolphin event plays out
- **THEN** the dolphin hits the ball two or three times at varying positions

#### Scenario: Dive and disappear
- **WHEN** the dolphin has completed its strikes
- **THEN** it dives, becomes invisible and non-collidable and stays gone until the next event

## ADDED Requirements

### Requirement: Dolphin event lifecycle
The dolphin event MUST obey the gimmick toggle, match clock and reset behavior.

#### Scenario: Toggle off stops the event
- **WHEN** the dolphin opponent gimmick is disabled during an event
- **THEN** the dolphin dives immediately and no further strikes occur

#### Scenario: Reset clears the event
- **WHEN** gimmicks are reset at match restart
- **THEN** any pending or active dolphin event is cleared and the timer starts fresh

#### Scenario: No events in the menu
- **WHEN** the main menu is shown
- **THEN** no dolphin event timer advances or spawns a dolphin
