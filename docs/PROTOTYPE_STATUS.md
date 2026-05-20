# Prototype Status

Last updated: 2026-05-18

## Playable

- Load `res://scenes/prototype_arena.tscn`.
- Move, jump, shoot, switch weapon mods, throw satchel, build Rage, enter Enraged state, dash while Enraged, slide to maintain momentum, and fight melee/ranged/heavy enemies.

## Implemented

- **Elite Enemy: The Brute** (Centaur heavy with ranged wind-up and charge mechanics)
- **High-Fidelity Rendering:** TAA, 4x MSAA, SDFGI (Real-time Global Illumination), and SSR (Reflections)
- **Game Juice:**
  - Procedural weapon animations (Spring-based sway, bob, and recoil)
  - Combat Hitstop (brief time-freeze on weak-point hits)
  - 1-frame damage flashes on enemies
  - Volumetric Fog and light shafts
  - Persistent bullet decals on surfaces
- **Movement:** Momentum-based Crouch-Slide with camera height and FOV juice
- **Weapon Visuals:** Mod-specific physical attachments and color-coded indicator lights (Cyan/Orange/Green)
- **Overlay:** Sidebar Debug & Options menu (toggled with ` key)
- **Performance:** Persistent HUD FPS counter
- **Debug Cheats:** God Mode, Infinite Rage, enemy spawning, and player reset
- **Options:** Real-time Mouse Sensitivity, FOV, and Master Volume sliders
- **Cinematic Showcase:** Movie Maker-ready `res://scenes/cinematics_showcase.tscn` with scripted traversal, grapple, weapon mod, weak-point, and Enraged shots
- FPS player movement and camera mouse look
- modular weapon mods
- hit markers, impact sparks, and damage numbers
- weak-point hitboxes and Rage generation
- Rage/Enraged HUD systems
- first-shot Enraged damage boost
- Rage-only dash
- sticky satchel charge with explosive mobility
- daytime procedural sky and overhauled arena lighting
- Xbox-style controller mapping
- melee and ranged fodder enemies
- rapid-test arena fixtures

## Known Limitations

- No parry system yet (foundation established with Brute projectiles).
- No grapple system yet.
- Controller mapping exists, but controller UI prompts are not fully converted.
- No ammo/reload systems yet.
- Enemy AI is direct and simple, without navigation meshes.
- Weak points are prototype hitboxes, not final enemy anatomy.
- No audio pass yet.
- No animation system yet.
- No wave manager yet.

## Current Tuning Values To Revisit

- Brute charge speed and melee damage
- Hitstop duration and time scale intensity
- Slide friction and momentum carry-over
- Rage gain per weak point hit
- Enraged duration
- satchel impulse and velocity caps
- Scatter mod pellet spread and damage
- Sustained mod damage and fire interval

