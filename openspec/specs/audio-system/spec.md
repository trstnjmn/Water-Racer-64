# audio-system Specification

## Purpose

Defines music, engine, announcer and sound-effect behaviour so that audio matches the current game context and never leaks between states.

## Requirements

### Requirement: Contextual music
The system MUST play a distinct music track for the title, options, watercraft selection, match and results, with match songs chosen randomly from a playlist.

#### Scenario: Random match song
- **WHEN** a match starts
- **THEN** one of three match songs is selected and played
- **AND** the same track keeps playing during play

#### Scenario: Leaving and returning to a match
- **WHEN** the player returns to the menu and later restarts
- **THEN** the previous match song is restored and the results track plays on the result screen

### Requirement: Engine and effect loops
Engine, boost and carving loops MUST loop seamlessly, and motor loops MUST be silent for dolphin and shark riders and for parked hulls.

#### Scenario: Continuous engine loop
- **GIVEN** a jet-ski rider hull is driving
- **WHEN** the engine loop reaches its end
- **THEN** it continues without a gap

#### Scenario: Parked hull is silent
- **WHEN** a hull is parked
- **THEN** its motor loop is stopped and resumes when the variant switches back

### Requirement: Startup and announcer voices
The startup voice MUST be delayed by about three seconds using a timer independent of pause and time scale, and pre-race lines MUST be chosen randomly from three announcer lines.

#### Scenario: Delayed startup voice
- **WHEN** the title screen starts
- **THEN** the startup announcer voice plays after about three seconds with title music underneath

#### Scenario: Voice cancelled on start
- **WHEN** the player dismisses the cover before the delayed voice ends
- **THEN** the pending voice is cancelled

#### Scenario: Random pre-race line
- **WHEN** a match starts
- **THEN** one of three pre-race announcer lines plays on a dedicated announcer player

### Requirement: Authored sound effects
Authored sound effects MUST be used for goals, splashes, ship horns, whales, duck contacts and crowd ambience, with contact cues rate-limited.

#### Scenario: Duck quack cooldown
- **WHEN** a duck is hit repeatedly in quick succession
- **THEN** the quack cue fires once and further cues are suppressed until the cooldown expires

#### Scenario: Crowd ducking
- **WHEN** a cue ducks the music bus repeatedly
- **THEN** the music volume is not reduced cumulatively and the crowd loop eventually stops

### Requirement: Audio lifecycle outside a match
Audio MUST stop or switch appropriately when the main menu is shown or the match is paused.

#### Scenario: Menu stops match audio
- **WHEN** the player returns to the main menu
- **THEN** engine and crowd loops stop and menu music is used
