# Prototype Status

Last updated: 2026-05-22

## Playable

- Load `res://scenes/prototype_arena.tscn` for the combat sandbox.
- Load `res://scenes/cinematic_map.tscn` for the cinematic recording layout.
- Move, jump, shoot, switch weapon mods, throw satchel, build Rage, enter Enraged state, dash while Enraged, slide to maintain momentum, and fight melee/ranged/heavy enemies.

## Implemented

### Cinematic Map (`scenes/cinematic_map.tscn`)

Mixed open+enclosed layout for recording placeholder gameplay footage. Outer zone 40×40, inner zone 20×20 connected through an 8-unit gap. Concept.fbx is placed at (14,0,-5) as a centrepiece with exact trimesh collision via `concept_body.gd`. Player spawns at (0,1,-10). Six patrolling humanoid enemies (4 melee, 2 ranged) placed across both zones.

**Day/Night toggle (key '0'):**
- Day: PhysicalSkyMaterial sky + DirectionalLight3D Sun (energy 2.0, shadow opacity 0.75), NightLights hidden.
- Night: Dark ProceduralSkyMaterial, Sun hidden, 4 OmniLight3D (warm orange outer, cool cyan inner) visible.
- Toggle implemented via `Input.is_action_just_pressed` in `_process` — reliably fires regardless of other input consumers.

**Cinematic rendering (applied at runtime by `day_night_controller.gd`):**
- FOV: 65° (down from 82°) for a film-lens look.
- Depth of field: far blur starts at 28m, fully blurred by 42m, max amount 0.08.
- Letterbox: 2.39:1 black bars (CanvasLayer 13), computed from actual viewport size.
- Vignette + radial chromatic aberration: fullscreen shader (`shaders/cinematic_lens.gdshader`) on CanvasLayer 12.
- Color grade: contrast 1.1, saturation 0.82 via Environment adjustment.
- Rendering: SSIL, SDFGI (bounce 1.0, energy 1.5), SSR, glow, volumetric fog.

**Cinematic player cheats (cinematic map only, set by controller at startup):**
- God mode ON — player takes no damage.
- Infinite Rage ON — Enraged state never expires.
- R key fills Rage and triggers Enraged immediately.

### Enemy Death VFX (`scripts/death_burst.gd`, `scenes/death_burst.tscn`)

One-shot particle explosion spawned at every enemy's position on death. Built entirely in GDScript at runtime (no sub-resources in the .tscn). 60 `GPUParticles3D` with full-sphere spread, 0.4 s lifetime, scale 0.45–1.1, emission energy 8×. An `OmniLight3D` (energy 14, range 8 m) fades out over the first 35% of the lifetime. Brute spawns at 2.2× scale. All enemy scripts call `queue_free()` immediately on death — no shrink animation.

Wired via `@export var death_burst_scene: PackedScene` on all four enemy scripts. Assigned in `patrol_melee.tscn`, `patrol_ranged.tscn`, `fodder_melee.tscn`, `fodder_ranged.tscn`, and `brute.tscn`.

### Patrol Enemy (`scripts/patrol_enemy.gd`)

Unified patrol AI used by both `scenes/patrol_melee.tscn` and `scenes/patrol_ranged.tscn`. PATROL → CHASE → ATTACK state machine. Humanoid primitive shape (head + torso + arms + legs). Melee is dark red, ranged is dark blue with a gun arm and projectile. Full compatibility with rage, hitstop, satchel blast, and weak-point systems.

### Concept Mesh Collision (`scripts/concept_body.gd`)

`StaticBody3D` wrapper script that generates exact trimesh collision at runtime by calling `create_trimesh_shape()` on every `MeshInstance3D` child of the FBX instance. Player/enemies collide with the real mesh surface; grapple hook attaches to it.

### Previously Implemented

- **Elite Enemy: The Brute** — centaur heavy with ranged wind-up and charge mechanics.
- **High-fidelity rendering** — TAA, 4× MSAA, SDFGI, SSR.
- **Game Juice** — procedural weapon animations, hitstop, damage flashes, volumetric fog, bullet decals.
- **Movement** — momentum-based crouch-slide with camera height and FOV juice.
- **Weapon visuals** — mod-specific attachments and color-coded indicator lights.
- **Debug/Options overlay** — sidebar toggled with ` key; god mode, infinite rage, enemy spawning, reset.
- **Options** — real-time mouse sensitivity, FOV, master volume sliders.
- **Controller support** — Xbox-style mapping, right-stick look, D-pad mod selection, LB aim.
- **Cinematic showcase** — `scenes/cinematics_showcase.tscn` with scripted first-person shots.
- FPS movement, modular weapon mods, hit markers, impact sparks, damage numbers.
- Weak-point hitboxes and Rage generation, Rage/Enraged HUD, first-shot Enraged damage boost.
- Rage-only dash, sticky satchel charge with explosive mobility.
- Melee and ranged fodder enemies, rapid-test arena fixtures.

## Known Limitations

- No parry system yet.
- No grapple system yet (grapple hook exists but parry is deferred).
- Controller UI prompts not fully converted.
- No ammo/reload systems.
- Enemy AI uses direct movement — no navigation meshes.
- Weak points are prototype hitboxes, not final enemy anatomy.
- No audio pass yet.
- No animation system yet.
- No wave manager yet.

## Current Tuning Values To Revisit

- Brute charge speed and melee damage.
- Hitstop duration and time scale intensity.
- Slide friction and momentum carry-over.
- Rage gain per weak point hit and Enraged duration.
- Satchel impulse and velocity caps.
- Scatter mod pellet spread and damage.
- Sustained mod damage and fire interval.
- Cinematic DOF distance and blur amount (currently 28m start, 0.08 amount).
- Cinematic vignette strength (currently 1.3) and chromatic aberration (0.005).
