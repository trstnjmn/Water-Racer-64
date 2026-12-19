# Spec Delta

## MODIFIED Requirements

### Requirement: Startup and announcer voices
The startup voice MUST be delayed by about three seconds using a timer independent of pause and time scale, and pre-race lines MUST be chosen randomly from a curated announcer set with consistent speed, pitch and loudness.

#### Scenario: Delayed startup voice
- **WHEN** the title screen starts
- **THEN** the startup announcer voice plays after about three seconds with title music underneath

#### Scenario: Voice cancelled on start
- **WHEN** the player dismisses the cover before the delayed voice ends
- **THEN** the pending voice is cancelled

#### Scenario: Random pre-race line
- **WHEN** a match starts
- **THEN** one of three curated pre-race announcer lines plays on a dedicated announcer player

#### Scenario: Questionable asset excluded
- **WHEN** the announcer cue mapping is built
- **THEN** the asset marked as possibly wrong speed is not used for any cue

#### Scenario: Consistent loudness
- **WHEN** any announcer voice plays
- **THEN** it is roughly 30% quieter than SFX cues and does not stack music ducking

## ADDED Requirements

### Requirement: Voice cue coverage
Every announcer-driven state MUST map to a named cue from the curated set, and the mapping MUST be documented.

#### Scenario: State to cue lookup
- **GIVEN** the cover, watercraft selection, countdown, goal and result states
- **WHEN** each state requests its announcer cue
- **THEN** a documented, valid cue is played or the state explicitly has no cue

#### Scenario: Missing cue fails loudly
- **WHEN** a cue name has no matching asset
- **THEN** a warning is emitted and no other state's line is substituted silently
