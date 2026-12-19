# Spec Delta

## MODIFIED Requirements

### Requirement: HUD information
The HUD MUST show score, clock, a radar with arena, pads, ball and all participants, projected team markers and a weather icon, without any pad-count text caption.

#### Scenario: Radar shows all participants
- **GIVEN** four participants are active
- **WHEN** the HUD is updated
- **THEN** the radar and team markers include all four hulls

#### Scenario: No pad-count caption
- **WHEN** the radar is visible during a match
- **THEN** no `PADS x/y` or equivalent pad-count text label is shown
- **AND** active and cooling-down pads are still distinguishable on the radar

## ADDED Requirements

### Requirement: Radar visibility option
The player MUST be able to disable the field overview in the options, and disabling it MUST hide only the radar.

#### Scenario: Live hide
- **WHEN** the player turns the field overview off in options during a match
- **THEN** the radar disappears while score, clock, team markers, weather icon and boost gauges remain

#### Scenario: Re-enable
- **WHEN** the player turns the field overview back on
- **THEN** the radar reappears with correct arena, pads, ball and participant markers

#### Scenario: No per-frame cost when hidden
- **WHEN** the field overview is hidden
- **THEN** the radar performs no geometry or label updates
