# Agent Instructions

This file is for LLMs and coding agents working on Project Anomaly.

## Project Goal

Build a focused Godot prototype for Project Anomaly: a fast retro FPS where the player uses precision weak-point hits to build Rage, then spends a short Enraged window on burst damage and mobility.

Do not expand toward the full narrative campaign yet. Prioritize feel, readability, and iteration speed.

## Engine And Language

- Engine: Godot 4.6.2
- Language: GDScript
- Target: Windows PC prototype
- Current main scene: `res://scenes/prototype_arena.tscn`

## Current Design Direction

- One weapon with multiple mods, not separate weapon pickups.
- Weak-point hits are the primary source of Rage.
- Enraged state lasts about 1.5 seconds.
- Dash is only available while Enraged.
- Satchel is a sticky timed explosive with shockwave push.
- Test fixtures are allowed in the prototype arena if they speed up tuning.

## Coding Guidelines

- Keep changes small and scene-friendly.
- Prefer Godot-native nodes and simple GDScript over premature architecture.
- Keep prototype-only objects clearly named with `test_` or `Test`.
- Do not remove existing test fixtures unless asked.
- Do not replace the modular weapon with separate weapon scripts unless the design changes.
- Avoid adding external assets or plugins without explicit approval.
- If adding a new mechanic, include a simple way to test it inside the prototype arena.

## Validation Checklist

After code or scene changes, run Godot headless if available:

```powershell
Godot_v4.6.2-stable_win64_console.exe --headless --path . --quit
```

For runtime checks:

```powershell
Godot_v4.6.2-stable_win64_console.exe --headless --path . --quit-after 2
```

If Godot is not on PATH, locate the local Godot executable and use it directly.

## Important Files

- `scripts/player_controller.gd` - movement, Rage, dash, satchel throw, HUD
- `scripts/prototype_weapon.gd` - modular hitscan weapon
- `scripts/weak_point.gd` - weak-point hit forwarding and pulse
- `scripts/fodder_melee.gd` - melee enemy
- `scripts/fodder_ranged.gd` - ranged enemy
- `scripts/satchel_charge.gd` - sticky shockwave explosive
- `scenes/prototype_arena.tscn` - current test arena

## Handoff Rule

When finishing a change, update `docs/PROTOTYPE_STATUS.md` if the playable feature set changed, and update `CHANGELOG.md` with a short entry.

