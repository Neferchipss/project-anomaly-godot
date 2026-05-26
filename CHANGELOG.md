# Changelog

## Unreleased

### Enemy Death VFX & Cinematic Fixes (2026-05-22)

- Added `scripts/death_burst.gd` + `scenes/death_burst.tscn`: one-shot GPUParticles3D explosion spawned at enemy death position. 60 particles, full-sphere spread, 0.4 s lifetime, scale 0.45–1.1, emission energy 8×, OmniLight burst (energy 14, range 8 m) that fades over the first 35% of lifetime.
- Wired `death_burst_scene` into all five enemy scenes: `patrol_melee.tscn`, `patrol_ranged.tscn`, `fodder_melee.tscn`, `fodder_ranged.tscn`, `brute.tscn`. Brute spawns at 2.2× scale.
- Enemy death is now instant (`queue_free()` immediately after hitstop + screen shake + burst spawn) — no shrink/slide animation.
- Added `_hide_hud()` to `day_night_controller.gd`: hides `$HUD` and `$DebugUI` canvas layers at cinematic map start so no gameplay UI appears during recording.
- Fixed letterbox covering entire screen: switched from anchor-based layout to absolute pixel positions (`ColorRect.size`/`.position`) with `await get_tree().process_frame` so viewport size is resolved before bar heights are computed.
- Fixed stray `e` character on line 204 of `scripts/prototype_weapon.gd` that was breaking the `if target.has_method("take_damage")` block and causing five parse errors on cinematic map load.

### Cinematic Map — Rendering & Look (2026-05-21)

- Switched cinematic map day sky from `ProceduralSkyMaterial` to `PhysicalSkyMaterial` — realistic atmospheric scattering that tracks the DirectionalLight3D sun angle automatically.
- Added dark `ProceduralSkyMaterial` for night sky; day/night toggle now swaps the full sky material on the shared `Sky` resource instead of mutating colour properties (fixes toggle reliability).
- Fixed day/night '0' key: moved from `_unhandled_input` to `Input.is_action_just_pressed` in `_process` — no longer silently consumed by the player controller.
- Enabled SSIL (screen-space indirect lighting) for ambient bounce fill.
- Enabled SDFGI energy 1.5, bounce feedback 1.0 for brighter indirect light.
- Set sun `shadow_opacity = 0.75` — shadows are lighter and less harsh.
- Added environment color grade: contrast 1.1, saturation 0.82 for a muted film look.
- Applied cinematic camera setup at runtime via `day_night_controller.gd`:
  - FOV reduced from 82° → 65° (film lens feel); `_base_camera_fov` patched on the player so the feedback loop respects the new value.
  - `CameraAttributesPractical` attached to the camera for far depth-of-field blur: starts at 28m, fully blurred at 42m, max amount 0.08.
- Added 2.39:1 letterbox (CanvasLayer 13): two black `ColorRect` bars computed from actual viewport size at runtime.
- Added `shaders/cinematic_lens.gdshader`: fullscreen vignette + radial chromatic aberration (CanvasLayer 12, above HUD and debug UI).
- Added cinematic player cheats applied at scene start: god mode, infinite rage, R key fills and triggers Enraged immediately.

### Cinematic Map — Initial Setup (2026-05-18)

- Created `scenes/cinematic_map.tscn`: mixed open+enclosed layout for recording placeholder gameplay footage. Outer zone (40×40) with cover blocks and concept.fbx as centrepiece; inner zone (20×20) accessible through an 8-unit gap in the dividing wall. Day/night toggle on key '0' — daytime uses sky+sun only, night disables the sun and enables 4 OmniLight3D fixtures (warm orange outer, cool cyan inner). Uses SDFGI, SSR, glow, and volumetric fog.
- Added `scripts/day_night_controller.gd`: root node controller for the cinematic map.
- Added `toggle_day_night` input action (key '0') to project.godot.
- Added `scripts/patrol_enemy.gd`: unified patrol AI with PATROL → CHASE → ATTACK state machine, works for both melee and ranged via `enemy_type` export. Compatible with existing damage, rage, hitstop, and blast impulse interfaces.
- Added `scenes/patrol_melee.tscn` and `scenes/patrol_ranged.tscn`: humanoid primitive enemies (head + torso + arms + legs) replacing plain capsules. Melee is dark red, ranged is dark blue with a gun arm. Both have weak points, health bars, and damage labels.
- Added `scripts/concept_body.gd`: generates exact trimesh collision at runtime from all MeshInstance3D children of an FBX instance using `create_trimesh_shape()`. Used for concept.fbx in both showcase and cinematic maps.


- Made `concept.fbx` solid and grappable in showcase_map Zone 2: set `nodes/root_type="StaticBody3D"` in the FBX import settings and added a `CollisionShape3D` scene override. Player and enemies now collide with the mesh; the grapple hook (E) attaches to its surface. Box collision shape size (10×8×10) is a placeholder — resize in the Godot editor to match the mesh.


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
