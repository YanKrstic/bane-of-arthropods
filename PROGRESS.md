# Development record
Inspected empty 4.6 starter with Jolt. Confirmed Linux Godot 4.6.1 executable two directories above project. Foundation underway. Combat, gait, terrain, damage, climbing and debugging pending.

1. Arena, primitive humanoid, camera, movement and aiming implemented. Main scene started for 10 headless frames without errors. Input and steps need exercise.

2. Captured mouse deltas drive local yaw and extension through a damped controller. Analytic arm, subdivided blade sweep and terrain occlusion implemented. tests/sweep.gd passed slash, thrust, stationary, persistent contact and wall checks. Fixed a GDScript type inference error in sword.

3. Eight independent two-link legs, opposing groups, pursuit, separation and bounded spawn implemented. Flat test recorded 54 stationary and 36 moving frames for one foot, verified approach and random spawn.

4. Added terrain probes, fallback footholds, stride timing and smoothed body tilt. Headless terrain test reached platform by both inclines and stairs. Visual clipping still needs review.

5. Per-leg capsules and body damage, temporary physics debris, support regrouping, lean, speed changes and collapse added. Health, bites, death pause and R scene reload passed tests/damage.gd together with direct limb and body strikes.

6. Surface anchor, wall probes and rounded rim traversal implemented with leg distribution limits and local detours. Four crossing routes passed including L corner and seven-leg case. Stair regression from detecting second riser resolved by raising probe to 0.56 m. Both ramps and steps passed again.

7. Vulkan snapshots reviewed in normal and debug modes. Added F3 hit volumes and probes. Synthetic events exercised G/F3/W+D, stairs, LMB yaw lock, slash, release and thrust. First stress run saturated the fixed ring at four. Nearby-radius fallback reached twelve. Added crowd spacing and detour commitment. Uneven route and four-leg detour passed. Final regression and docs pending.

## Session close · 2026-12-16

All seven phases implemented. No unfinished code milestone. Solid ramp hulls prevent entry beneath slopes. Planted feet contribute to stance tilt, knee and swing probes reduce clipping, and the overlay distinguishes a valid landing from an intended target. R now has a synthetic input check while paused. A cursor projection test initially used the default 64×64 headless window with viewport coordinates. Matching the test window to 1280×720 fixed the invalid ray and verified mouse facing.

Final verification on Godot 4.6.1 Linux
- Editor import succeeded using temporary XDG directories after sandbox socket/settings restrictions. Main scene ran 120 headless frames. Reviewed normal and F3 Vulkan frames with two spiders.
- All eight scripts in tests/run.sh passed without reported errors. Sweep checked terrain occlusion and contact gating. Controls verified facing, normalized W+D, stairs, yaw lock, G, F3, real blade motion against stationary spider geometry, release and thrust. Damage verified health, cooldown window, limb removal, collapse, body death and R reset.
- Gait, terrain, climb and routes verified planted intervals, two slopes, stairs, both walls, corner, seven-leg crossing, uneven terrain and four-leg detour. Seeded swarm reached 12, rejected more and inflicted damage over 580 observed ticks.

Pending manual validation and recommended next work
- Playtest mouse response at different sensitivities, sustained GPU performance and visual gait quality through reversals. Screenshots and headless simulations cannot establish feel.
- Local routing can repeat at complex corners. Feet and bodies may intersect briefly on tight transitions or in a crowd. Sword geometry can cross walls visually and debris collision approximates the knee. Reproduce any stalls as fixed routes in tests before adding a surface graph or more detailed collision constraints.

## Cursor and limb refinement · 2026-12-16
Inspected the existing captured delta controller and blade capsule sweeps. Replaced mouse capture with absolute projection at sword height, independent damped angle and extension, velocity limits, arm reach and a centre/rear dead band. Retained physics sweeps. Impact integration and validation follow.

Impact integration uses actual planar blade velocity at the closest point. Motion of the contacted segment can reduce effective speed. The 8 m/s threshold is per limb contact. Weaker hits produce a bounded knee reaction, with stronger pushes borrowing a gait step. Updated existing damage fixtures to exceed the new threshold.

F3 now shows the projected cursor, control limits, desired and actual blade pose, impact speed, sever threshold, knee displacement and recovery. Updated README and durable context. The read-only run crashed during startup. Using writable temporary data exposed a GDScript type inference error in sweep.gd, corrected with an explicit float. A recovery assertion using exact equality failed with about 0.000002 m of landing drift. Switched to a 0.01 m tolerance. All nine headless suites then passed. Reviewed the Vulkan F3 frame with two spiders and an induced knee reaction.

Final refinement removes the fixed damage timeout so a slow-response controller can finish a wide swing. Motion disarms on settling, release, invalid projection or rear/centre input. Added slow absolute-cursor sweep and relative segment velocity checks. Final regression completed below.

### Refinement verification
Godot 4.6.1 Linux completed editor import, 120 headless startup frames, all nine tests/run.sh suites and the Vulkan view capture. Synthetic absolute input verified visible mode and unchanged cursor coordinates on grip/release, projection while moving up stairs, yaw lock, centre and rear limits, simultaneous angle and extension, rate bounds, return to ready and body damage from extension. The slow arc pushed six legs and severed none on a fixed spider. The fast reverse arc on a fresh fixed spider severed six. The isolated knee test verified one sever, contact suppression, foot lift and replant, repeated pushes without cumulative severing, and recovery of the collision geometry. Moving-segment and pullback checks passed. Existing traversal, gait, health, restart and twelve-spider checks passed.

No implementation milestone remains open. Manual follow-up should evaluate mouse feel, the 8 m/s threshold against moving spiders, and reactions during climbing. A broad cut can still sever many limbs in one pass. Default straight extension from rest favours pushes and body hits. The overlay reports the last contact when several occur. System cursor visibility was checked through Godot input state, not by a human operator.
