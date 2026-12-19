# build-release-and-devtools Specification

## Purpose

Defines how the game is packaged, released, updated and kept free of debug features in production builds.

## Requirements

### Requirement: Production entry point
The application MUST start in the main menu from a production scene, while the debug sandbox remains available only as a dev scene.

#### Scenario: Headless start
- **WHEN** the project is started with `godot --path .`
- **THEN** the main menu appears with no dev overlay in a release build

#### Scenario: Debug sandbox retained
- **WHEN** a developer opens the debug sandbox scene
- **THEN** F3–F8 and the kickoff hotkey are available in debug builds

### Requirement: Gated dev tools
Dev tools MUST be disabled in release builds and explicitly activatable with `--dev`, `--enable-dev` or the dev config file.

#### Scenario: Release has no dev hotkeys
- **WHEN** a release build is started without flags
- **THEN** the dev panel, free camera and tuning overlay are inactive

#### Scenario: Opt-in activation
- **WHEN** a release build is started with `--dev` or `--enable-dev`
- **THEN** the dev tools are enabled for that run or persistently via `user://wave_league_dev.cfg`

### Requirement: Export presets and pipeline
Linux/X11 and Windows Desktop presets MUST exclude debug scenes, documentation and spec files, export scripts as binary tokens, and be runnable through the export script.

#### Scenario: Export outputs
- **WHEN** `tools/export.sh` is run with Godot 4.8 export templates installed
- **THEN** `build/linux/WaveLeague.x86_64` and `build/windows/WaveLeague.exe` are produced and no `.gd` sources are packaged

#### Scenario: Preset filters
- **WHEN** an export reads the presets
- **THEN** `src/debug/*`, `docs/*`, `openspec/*` and markdown files are excluded, while startup voice assets are not

### Requirement: Versioned releases
The version MUST be stored in the project configuration, and a `v*` tag MUST trigger a workflow that attaches Linux and Windows ZIPs to a pre-release.

#### Scenario: Tagged release
- **WHEN** a `v*` tag is pushed
- **THEN** the release workflow exports both platforms and attaches both archives to a pre-release

### Requirement: Update check
The release build MUST check GitHub releases at startup, present a dialog for newer versions and offer download, open-folder, release-page and later actions.

#### Scenario: Newer version available
- **WHEN** a newer release is found
- **THEN** a dialog shows the release notes and the four actions

#### Scenario: Automatic download
- **WHEN** the player chooses download
- **THEN** the platform's archive is saved to `user://updates/` without attempting to overwrite the running executable

#### Scenario: Manual check
- **WHEN** the player uses the check-now option in settings
- **THEN** an update check runs even if automatic checking is disabled

### Requirement: Physics tuning tools
Dev builds MUST expose a physics tuning panel and a dedicated tuning data file without shipping them in release builds.

#### Scenario: Tuning panel gated
- **WHEN** dev tools are enabled
- **THEN** the tuning panel can adjust physics values loaded from the tuning data file
