# test-harness-and-ci Specification

## Purpose

Defines the headless regression suites and CI workflow that keep the shipped behavior verifiable without a display server.

## Requirements

### Requirement: Headless smoke suites
Two headless suites MUST run without a display server, report per-check PASS/FAIL lines and a final summary, and exit non-zero on any failure.

#### Scenario: Failing check
- **WHEN** a check fails in either suite
- **THEN** a FAIL line is printed, the suite reports the number of failed checks and exits with a non-zero status

#### Scenario: All checks pass
- **WHEN** every check passes
- **THEN** the suite prints a final OK line and exits zero

### Requirement: Covered behavior
The suites MUST cover settings roundtrips, match rules and statistics, countdown, localization, HUD, cover, transitions, water performance, coastal decor, animations, audio, watercraft selection and preview, export presets, split layout, roster, menu lifecycle and music.

#### Scenario: Split menu teardown check
- **WHEN** the split suite runs
- **THEN** it asserts that the simulation clock, bots, gimmicks, weather, viewports and ball are stopped on returning to the menu

### Requirement: CI workflow
The CI workflow MUST import assets headlessly and then run both smoke suites on push and pull request with Godot 4.8.

#### Scenario: CI job
- **WHEN** a commit is pushed
- **THEN** the workflow sets up Godot 4.8, imports scripts and assets, and runs both suites in order

### Requirement: Verification checklist
The project documentation MUST contain a base smoke command, a manual regression checklist and a definition of done for the whole project.

#### Scenario: Base smoke command
- **WHEN** the base smoke command is run
- **THEN** its output is checked for script errors, parse errors and invalid calls
