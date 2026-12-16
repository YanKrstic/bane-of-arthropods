# Bane of Arthropods
Read this file and PROGRESS.md before significant changes. Update PROGRESS.md at milestones and session end with tests, limitations and next work. Update this file for durable changes.

Linux Godot 4.6.1 / GDScript technical sandbox for direct melee and eight-legged surface locomotion. Preserve without substitution unless approved by the user
- Orthographic follow, camera-relative WASD and mouse facing. Free movement is faster than combat. Keep a raised, harmless guard. Press LMB to descend procedurally toward the live aim point with active blade sweeps. Release disables damage immediately and raises the blade.
- During combat, preserve a persistent yaw reference. Only outward angular cursor travel at the sector limit may rotate the body. Stop on reversal or stationary input. Ignore radial excess, camera motion and WASD for turning. Keep the cursor visible and unrestricted. Project its absolute position onto the horizontal sword plane every physics tick. Player-relative angle and radius independently set direction and extension. Slashes and thrusts emerge from continuous weighted motion. Never capture, recenter or classify mouse gestures.
- Weak impacts deflect the specific limb procedurally and can lift its foot. Strong impacts above the per-contact threshold can sever individual legs. Never accumulate weak contacts into a cut.
- Preserve distinct front, abdomen and narrow waist volumes. A split requires a physical waist hit above its separate higher threshold. Keep shell health contact suppression separate from waist severing.
- Swept motion-based localized hits, independent severing, functional gait changes, climbing and planted procedural feet. No authored attack or gait clips.
- Multiple pursuers, G spawn, health, restart, reproducible terrain and F3 inspection. Keep assets original and dependencies minimal.

Use small focused scripts, tabs, snake_case, exported tuning and physics ticks for simulation. Main scene assembles runtime primitives. Y is up and local -Z is forward. Terrain uses physics mask 1.
Run Godot with --headless --quit-after 120 then play the checks in README.md. Manual feel and complex terrain require visual review.

## Architecture and validation
- main.tscn connects arena/arena.gd, player/player.gd, player/camera.gd, player/sword.gd, spider/spawner.gd and ui/hud.gd. forms.gd builds simple shared geometry. Player is a CharacterBody3D on layer 2. HUD runs during pause for R reload.
- Keep the arena and spawner at identity. Spider roots and top-level legs use world coordinates. spider/spider.tscn exports tuning. spider.gd owns pursuit and stance, traversal.gd moves the surface anchor, leg.gd solves planted and swinging limbs, damage.gd updates world capsules and removes legs from the live list.
- combat/sweep.gd samples blade segments against the spiders group's parts dictionaries. Both segments share one limb ID for contact suppression. Keep terrain occlusion and local motion gating. Resolve movement then angular overflow before posing and sampling the blade. Separate transverse cuts including descending velocity from distal forward piercing. Reject axial retraction. Use realised contact speed and blade direction. Interpolate the two segment endpoint velocities to discount a retreating limb. Solve recovery before refreshing hit capsules. ui/combat_feedback.gd draws short-lived tip traces and localized impacts. ui/inspect.gd projects the same geometry for F3.
- spider/damage.gd reserves negative IDs for front, abdomen and waist. Non-negative IDs address legs. Both shells share one health hit per uninterrupted contact. Retain the strike result strings consumed by feedback and inspection.
- Local probes can hesitate at corners. Geometry can clip on fast transitions. Avoid assuming general navigation or rigid limb physics.
- Run GODOT=../../Godot_v4.6.1-stable_linux.x86_64 bash tests/run.sh here. See README.md for the graphical capture and manual checks. Record failures as well as fixes in PROGRESS.md.
