# Architecture

This project currently favors simple Godot scene composition over a heavy framework.

## Player

Scene:

- `scenes/player.tscn`

Script:

- `scripts/player_controller.gd`

Responsibilities:

- FPS movement
- mouse look
- health
- Rage meter
- Enraged state
- Rage-gated dash
- satchel throw
- HUD updates
- player blast impulse

## Weapon

Scene node:

- `Player/Head/Camera3D/PrototypeWeapon`

Script:

- `scripts/prototype_weapon.gd`

The weapon is a single modular gun. Mods are dictionaries with:

- name
- damage
- range
- fire interval
- pellet count
- spread

The weapon fires raycasts from the camera center and calls `take_damage(...)` on hit targets.

## Weak Points

Script:

- `scripts/weak_point.gd`

Weak points are `Area3D` nodes. They forward damage to their parent through:

```gdscript
take_weak_point_damage(amount, hit_position, direction, damage_multiplier, rage_gain)
```

Enemies or dummies that own weak points must implement that method.

## Enemies

Melee fodder:

- `scenes/fodder_melee.tscn`
- `scripts/fodder_melee.gd`

Ranged fodder:

- `scenes/fodder_ranged.tscn`
- `scripts/fodder_ranged.gd`

Projectiles:

- `scenes/enemy_projectile.tscn`
- `scripts/enemy_projectile.gd`

Enemies are intentionally simple. They should remain easy to tune and replace.

## Satchel

Scene:

- `scenes/satchel_charge.tscn`

Script:

- `scripts/satchel_charge.gd`

The satchel:

- is thrown from the camera
- moves with gravity
- sticks on contact/raycast hit
- detonates after a fuse
- applies impulse to player and enemies
- damages enemies in radius

Objects that should react to shockwaves should implement:

```gdscript
apply_blast_impulse(origin, strength)
```

## Test Fixtures

Test fixtures live beside gameplay scenes for now because this is still a prototype. Their scripts are named `test_*`.

Current fixtures:

- `test_rage_orb`
- `test_damage_dummy`
- `test_moving_target`
- `test_spawn_button`
- `test_reset_pad`

