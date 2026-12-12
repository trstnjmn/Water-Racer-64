cat << 'EOF' > openspec/spec.md
# OpenSpec – Wave League

## 1. Purpose & Agent Rules
This specification governs AI-assisted development of **Wave League** (Godot 4.4+ with Jolt Physics and statically typed GDScript) using **OpenSpec**, **OpenCode Go**, and **PI**.

### Strict Agent Constraints
- **Static Typing Only:** Every variable, parameter, and return type in GDScript must have an explicit type annotation (e.g., `var speed: float = 0.0`, `func get_wave_height(world_pos: Vector3, time_sec: float) -> float:`).
- **Code-First Architecture:** Keep `.tscn` files minimal. Construct collision shapes, wave meshes, arena boundaries, buoys, HUD nodes, weather/lighting setups, and gimmicks procedurally in modular `.gd` scripts.
- **Scoped Edits Only:** Touch only files required by the active task. Do not refactor unrelated systems, invent unrequested abstractions, or modify `.glb`/`.ogg`/`.wav` assets unless explicitly asked.
- **Deterministic Simulation:** Keep wave math centralized in `WaveManager` so visual water displacement and physics probes sample the exact same wave state.

## 2. Domain Specifications

### 2.1 Water & Wave Field (`res://src/water/`)
- `WaveManager` (Autoload): Evaluates superimposed Gerstner waves for height `y` and surface normal at `(x, z, time)` for both rendering and physics.
- Dynamic wave sources:
  - Off-shore ships inject strong directional cross-waves.
  - Jet-skis inject localized smaller wake waves.
- `BuoyancyProbe`: Samples wave height at multiple hull points (bow, stern, flanks) and applies depth-scaled upward buoyancy and hydrodynamic drag.

### 2.2 Jet-Ski & Ball Physics (`res://src/jetski/`, `res://src/ball/`)
- **Jet-Ski:** Supports throttle/reverse, carving turns with roll lean and lateral grip, jump impulse, extra **Air-Jump / Double-Jump** charge when jumping off a wave crest, 3D airborne pitch/yaw/roll control, upward boost flight when pitched up, and brief underwater submerge/rebound on heavy landings.
- **Boost & Buoys:** Regenerative boost tank (approx. 3 seconds continuous burn at full tank) plus respawnable **Boost Buoys** on the pitch that refill boost on pickup.
- **Ball:** `RigidBody3D` soccer ball interacting with water buoyancy, wave drift, glass arena walls, and goal triggers.

### 2.3 Arena, Camera & Modes (`res://src/arena/`, `res://src/camera/`, `res://src/ai/`)
- **Arena:** Roughly football-pitch sized (~100 m × 65 m) with two opposing goals and a transparent glass enclosure / glass box with rounded edges and corners allowing jet-skis and the ball to rebound or briefly slide along walls and the ceiling, though jet-skis cannot drive normally on walls (no wall-driving, as they require water propulsion), while jumping (Jump/Air-Jump) and boosting on/off walls remain possible, and ocean waves pass freely underneath.
- **Camera:** Chase camera with speed FOV scaling and smooth **Ball-Cam toggle** switching between ball focus and forward/heading focus.
- **Modes & Multiplayer Progression:** Training, **1v1**, **2v2**, **3v3**, **4v4** with AI bots first; **local splitscreen** next; **online multiplayer** later.

### 2.4 Time of Day, Weather & Toggleable Gimmicks (`res://src/environment/`, `res://src/gimmicks/`)
All options below must be **individually toggleable** (and optionally unlockable via achievements) in later phases without breaking core match play:
- **Time of Day / Mood:** `sunny_day` (default), `sunset_evening`.
- **Weather:** `clear` (default), `rain`, `storm` (rougher waves, wind/lateral forces, heavier spray).
- **Gimmicks:** `dolphin_waves` (dolphin crosses pitch and creates waves), `dolphin_opponent` (agile dolphin opponent/challenge), `ducks` (ducks land briefly and fly off), `whale` (temporarily blocks a section of the pitch).

## 3. Active Task – Step 1: Project Skeleton & `WaveManager` Math
Implement **only** the initial Godot 4.4+ project skeleton and `WaveManager`:
1. Ensure `project.godot` uses **Jolt Physics** (`physics/3d/physics_engine="Jolt Physics"`), registers `WaveManager` as an autoload, and defines core input actions (`steer_left`, `steer_right`, `throttle`, `brake_reverse`, `jump`, `boost`, `ball_cam_toggle`).
2. Create `res://src/water/wave_manager.gd` with statically typed Gerstner wave height and normal evaluation (`get_wave_height(pos: Vector3, time_sec: float) -> float` and `get_wave_normal(pos: Vector3, time_sec: float) -> Vector3`) plus support for registering dynamic wave impulses (ships / wakes).
3. Create a minimal procedural test scene or script verifying `get_wave_height` and `get_wave_normal` cleanly without adding jet-ski physics, UI menus, or gimmicks yet.
EOF
