# Architecture

This project currently favors simple Godot scene composition over a heavy framework.

## Player

Scene: `scenes/player.tscn`
Script: `scripts/player_controller.gd`

Responsibilities:
- FPS movement, mouse look
- Health, god mode flag
- Rage meter, Enraged state, infinite rage flag
- Rage-gated dash, crouch-slide
- Satchel throw
- Grapple hook (raycast pull, redirect, cable visual)
- HUD updates, screen shake, weapon kick
- Player blast impulse

Key public methods called by external systems:
```gdscript
take_damage(amount: int, position: Vector3, direction: Vector3) -> void
apply_blast_impulse(origin: Vector3, strength: float) -> void
add_rage(amount: float) -> void
apply_hitstop(duration: float, scale: float) -> void
show_hit_marker(killed: bool) -> void
add_screen_shake(duration: float, strength: float) -> void
```

Key public flags settable from outside:
```gdscript
is_god_mode: bool       # disables take_damage
is_infinite_rage: bool  # Enraged state never expires; add_rage always fills to max
```

## Weapon

Scene node: `Player/Head/Camera3D/PrototypeWeapon`
Script: `scripts/prototype_weapon.gd`

Single modular gun. Mods are dictionaries with name, damage, range, fire_interval, pellet_count, spread. Fires raycasts from camera center and calls `take_damage(...)` on hit targets.

## Weak Points

Script: `scripts/weak_point.gd`

Weak points are `Area3D` nodes. They forward damage to their parent through:
```gdscript
take_weak_point_damage(amount, hit_position, direction, damage_multiplier, rage_gain)
```
Enemies or dummies that own weak points must implement that method.

## Enemies

### Fodder (prototype arena)

- `scenes/fodder_melee.tscn` / `scripts/fodder_melee.gd`
- `scenes/fodder_ranged.tscn` / `scripts/fodder_ranged.gd`

Simple direct-chase AI, no patrol. Used in the prototype arena.

### Patrol Enemies (cinematic map)

- `scenes/patrol_melee.tscn` — dark red humanoid, melee attack.
- `scenes/patrol_ranged.tscn` — dark blue humanoid, fires projectiles.
- `scripts/patrol_enemy.gd` — shared script for both.

PATROL → CHASE → ATTACK state machine. Exports: `enemy_type` (MELEE/RANGED), `patrol_radius`, `detection_range`, `attack_range`, `preferred_range`. Humanoid primitive shape (head + torso + arms + legs + weak point).

Required interface (same as fodder):
```gdscript
take_damage(amount: int, hit_position: Vector3, direction: Vector3) -> bool
take_weak_point_damage(amount, hit_pos, dir, multiplier, rage_gain) -> bool
apply_blast_impulse(origin: Vector3, strength: float) -> void
```

### Elite: Brute

- `scenes/brute.tscn`

Centaur heavy with ranged wind-up and close-range charge.

### Projectiles

- `scenes/enemy_projectile.tscn` / `scripts/enemy_projectile.gd`

## Satchel

Scene: `scenes/satchel_charge.tscn`
Script: `scripts/satchel_charge.gd`

- Thrown from camera, moves with gravity, sticks on contact.
- Detonates after fuse, applies impulse and damage in radius.
- No cooldown enforced in player controller (`_satchel_cooldown_time` var exists but is not checked).

Objects that react to shockwaves implement:
```gdscript
apply_blast_impulse(origin: Vector3, strength: float)
```

## Cinematic Map

Scene: `scenes/cinematic_map.tscn`
Controller script: `scripts/day_night_controller.gd`

Root node runs `day_night_controller.gd` which handles:
1. **Day/Night toggle** — key '0' swaps between `PhysicalSkyMaterial` (day) and `ProceduralSkyMaterial` (night) on the Sky resource, toggles Sun visibility and NightLights container.
2. **Cinematic camera setup** — sets player camera FOV to 65°, attaches `CameraAttributesPractical` for far DoF blur (28m start).
3. **Letterbox** — creates CanvasLayer 13 with two black ColorRects for 2.39:1 crop, sized from actual viewport.
4. **Lens effect** — creates CanvasLayer 12 with a fullscreen ColorRect using `shaders/cinematic_lens.gdshader` (vignette + radial chromatic aberration).
5. **Cinematic cheats** — sets `player.is_god_mode = true`, `player.is_infinite_rage = true`; R key calls `player.add_rage(rage_max)`.
6. **HUD/UI hidden** — `_hide_hud()` sets `$HUD.visible = false` and `$DebugUI.visible = false` on the player so no gameplay UI appears during recording.

Letterbox bars use absolute pixel positions (`ColorRect.size`/`.position`) computed after `await get_tree().process_frame` to guarantee viewport size is available.

Exported node references: `sun`, `world_environment`, `night_lights_container`, `sky_day`, `sky_night`.

## Concept Body

Script: `scripts/concept_body.gd`

Extends `StaticBody3D`. On `_ready`, waits one frame then walks all MeshInstance3D descendants of the FBX instance and adds a `CollisionShape3D` using `mesh.create_trimesh_shape()`. Collision shape transform matches the mesh's global transform. Used in both `showcase_map.tscn` and `cinematic_map.tscn`.

## Cinematic Lens Shader

Path: `shaders/cinematic_lens.gdshader`

Canvas-item shader applied to a fullscreen ColorRect. Samples `hint_screen_texture`. Applies:
- Radial chromatic aberration: offset scales with distance from screen center.
- Vignette: `smoothstep` falloff from center.

Both strength values are shader uniforms adjustable at runtime.

## Death Burst VFX

Scene: `scenes/death_burst.tscn`
Script: `scripts/death_burst.gd`

Spawned by every enemy on death via `@export var death_burst_scene: PackedScene`. All setup happens in `_ready()` in code — no sub-resources in the .tscn. Creates a `GPUParticles3D` node with a `ParticleProcessMaterial` and emissive `SphereMesh`, plus an `OmniLight3D` that fades out via `_process`. Self-destructs after `lifetime + 0.3 s`.

Exports: `color`, `particle_count`, `lifetime`. Brute scene assigns `death_burst_scene` and scales the spawned node to 2.2× for a bigger blast.

## Test Fixtures

Test fixtures live beside gameplay scenes. Scripts are named `test_*`.

Current fixtures:
- `test_rage_orb`
- `test_damage_dummy`
- `test_moving_target`
- `test_spawn_button`
- `test_reset_pad`
