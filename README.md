# Project Anomaly

Project Anomaly is a Godot 4.6.2 prototype for a high-speed retro FPS focused on precision weak-point shooting, Rage-powered burst windows, and explosive mobility.

The current project is a playable prototype sandbox, not a full campaign build. It is intended to test movement, modular weapon feel, weak points, Rage, basic enemies, and satchel interactions quickly.

## Current Prototype

Main scene:

- `res://scenes/prototype_arena.tscn`

Core controls:

- `WASD` - move
- Mouse - look
- Left click - shoot
- `Space` - jump
- `Shift` - dash, only while Enraged
- `Q` - throw satchel charge
- `R` - cycle weapon mod
- `Esc` - release mouse

Controller controls:

- Left stick - move
- Right stick - look
- `LB` - aim
- `RB` - shoot
- `RT` - parry / alt-fire placeholder
- D-pad left - Precision mod
- D-pad up - Scatter mod
- D-pad right - Sustained mod
- `A` - jump
- `B` - dash
- `X` - grapple placeholder
- `Y` - satchel
- Start/Menu - release mouse / pause placeholder

## Implemented Systems

- FPS player controller
- Modular single weapon with Precision, Scatter, and Sustained mods
- Hitscan shooting with muzzle flash and impact feedback
- Real weak-point hitboxes using `Area3D`
- Rage meter built from weak-point hits
- 1.5 second Enraged state
- 300% first-shot boost during Enraged state
- Rage-gated dash
- Sticky satchel charge with timed shockwave
- Melee fodder enemy
- Ranged fodder enemy with projectiles
- Test-only fixtures for rapid tuning
- Xbox-style controller mapping

## Useful Test Fixtures

The prototype arena includes non-final test objects:

- Rage orb: shoot to gain Rage
- Damage dummy: stationary health and weak-point target
- Moving weak target: aim-tracking test
- Spawn buttons: shoot to spawn melee or ranged fodder
- Reset pads: refill Rage, restore HP, or clear Rage

## Project Structure

- `scenes/` - Godot scenes
- `scripts/` - GDScript behavior
- `docs/` - workflow, architecture, and project context
- `project.godot` - Godot project settings and input actions

## Validation

Open with Godot 4.6.2 or run a headless validation from a machine with Godot available:

```powershell
Godot_v4.6.2-stable_win64_console.exe --headless --path . --quit
```

For a short runtime smoke test:

```powershell
Godot_v4.6.2-stable_win64_console.exe --headless --path . --quit-after 2
```
