# Changelog

## Unreleased

- Created two-zone mechanic showcase map (`scenes/showcase_map.tscn`): Zone 1 is a 12-wide combat corridor with 3 cover blocks, a step ramp, an elevated spawn platform, and 3 floor-level spawn buttons (melee, ranged, brute); Zone 2 is a traversal gauntlet entered through a gap in the east wall — satchel section requires blasting up onto a 3.5m-high platform unreachable by normal jump, followed by a grapple section across two tall pillars to a final reward platform with rage/health reset pads. Dark atmospheric sky with warm orange combat lighting and cool cyan traversal lighting. All decorative emissive meshes use `gi_mode = 0` to prevent SDFGI bleed.

- Implemented playable grapple hook (E key): raycast pull with first-person cable visuals; pressing E again mid-air redirects velocity through the bisector of both cable vectors (slingshot maneuver); Jump releases with additive upward boost. No cooldown. Additive strafe control preserves swing momentum. HUD shows ACTIVE/READY.

- Redesigned cinematic showcase as fully first-person (no external camera): 4 FPS shots — satchel throw + grapple swing, weapon mod showcase with body pan, weak-point close-up approach, enraged state with dash and rapid fire. Added `trigger_satchel` to `CinematicActor`, body-yaw and head-pitch animation tracks, and simplified the showcase controller to a single play-and-quit loop.
- Further refined cinematic showcase choreography:
  - Grapple swing (2.5–4.0s) now switches to first-person POV, then back to external for landing.
  - Fixed `perform_dash` — was tweening position against the AnimationPlayer track (silent no-op); now applies a FOV kick and weapon recoil only.
  - `set_enraged(true)` now triggers a FOV pulse (96° spike → 82°) for visual punch.
  - Added `trigger_burst(count, interval)` async method to `CinematicActor` for clean burst-fire sequencing.
  - Shot 02: Precision fires 2 shots, Sustained fires a 10-shot burst (0.085s interval) instead of a single shot.
  - Shot 03: Switches back to Precision mod at t=12s, fires 3 hits (0.3s apart) for hitstop/flash build-up.
  - Shot 04: Boosted first shot fires before the dash (consuming the 3× multiplier correctly), then 5 Precision shots during the orbit.
- Refined the cinematic showcase capture scene: fixed `CinematicActor` weapon compatibility, added visible grapple hook support, and added a late Enraged orbit camera handoff.
- Implemented "The Brute" elite enemy: a centaur-like heavy with a ranged wind-up attack, close-range charge, and 3 unarmored weak points.
- Overhauled game feel with "Game Juice":
  - Implemented procedural weapon animations (Spring-based sway, bob, and rotational recoil).
  - Added combat hitstop (time-freeze) on landing weak-point hits.
  - Added 1-frame white damage flashes to all enemies.
  - Enabled Volumetric Fog and implemented a bullet decal system.
- Redesigned in-game Debug and Options menu as a sidebar HUD overlay for better visibility during testing.
- Implemented high-speed Crouch-Slide mechanic with FOV and camera height juice.
- Added dynamic weapon visuals: mod-specific barrel attachments and color-coded indicator lights.
- Enabled high-fidelity rendering features: TAA, 4x MSAA, SDFGI (Global Illumination), and SSR (Reflections).
- Significantly increased satchel blast impulse and loosened player velocity caps for improved explosive mobility.
- Switched arena to a bright daytime blue procedural sky with tuned lighting.
- Made FPS counter permanently visible in the top-right corner of the HUD.
- Added Debug cheats (God Mode, Infinite Rage) and actions (Spawn enemies, Reset Player).
- Added Options sliders (Mouse Sensitivity, FOV, Master Volume).
- Fixed "Invalid call to function 'take_damage'" errors in projectiles and player controller by aligning function signatures.
- Fixed GDScript shadowing and colinear vector warnings.
- Added Xbox-style controller mapping and right-stick camera look.
- Added D-pad direct selection for Precision, Scatter, and Sustained weapon mods.
- Added LB aim prototype behavior with FOV reduction.
- Added satchel explosion feedback and camera shake systems.
- Improved prototype arena lighting, glow/tonemap settings, and neon readability markers.
- Created initial prototype documentation set.
- Added FPS movement and modular weapon prototype.
- Added melee and ranged fodder enemies.
- Added weak-point system and Rage system.
- Added satchel charge with sticky timed shockwave behavior.
- Added prototype arena test fixtures.
