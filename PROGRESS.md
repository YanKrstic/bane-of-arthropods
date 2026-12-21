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

## Combat overhaul · 2026-12-16
Replayed the prior 60 Hz radial controller. Full travel took a two-metre cursor change and peaked at 5.34 m/s for an instant input or 4.46 m/s over five frames. The 6 m/s cap was above that peak. The axial contact gate covered only the last 14% and even harmless overlap latched. Added free/combat speeds, procedural high guard, live descending pitch, input-only angular overflow and initial radial tuning. Headless validation follows.

The first guard test caught an inferred boolean error. Fixed it and observed a descending collision before horizontal, with a -17.35 m/s vertical tip velocity. A radial test changed the local angle after an intentional turn. Corrected it to maintain the same absolute ray. Added midpoint-axis cutting, weighted distal piercing, vertical travel compensation on stairs, and separate front, abdomen and waist volumes. The 14 m/s waist threshold is 1.75 times limb resistance. Added temporary physical shell debris and weak-hit resistance.

Guard and steering checks passed. The first segmentation run revealed that the waist hit volume overlapped the front shell too far, causing an unintended split on the wide frontal sweep. Limited it to the exposed bridge and reduced the isolated-test probe size to exclude neighbouring legs. The front took damage at 18, waist resisted 11 and split at 17, and the abdomen took its own scaled hit. The new five-frame thrust reached 5.12 m/s axial and 9.47 effective, dealing 18.94 HP. Added localized feedback, a short tip trail, F3 measurements and extended steering and close-swing coverage.

### Overhaul integration
A close full-length swing initially hit both shells and killed the spider before reaching its waist. The front and abdomen now share one continuous health contact. The waist retains its own ID and threshold. Both the close cursor sweep and the synthetic overlap test passed. Raised the guard to 80° and moved the wrist out slightly after Vulkan review. All eleven suites passed, including left and right steering through yaw wrap, no turn from stationary or radial input, release safety, weak deflection, new body regions and all existing terrain, climbing, death, reset and swarm checks.

Defaults are 5.6 / 4.5 m/s free and combat speeds, 78° half arc, 300°/s overflow cap, linear 1.05–2.25 m radii, 64/s radial response, 1.85 distal piercing gain, 8 and 14 effective m/s leg and waist thresholds. No global hit pause. Contact resistance affects only sword following. Added a direct knee piercing check with the measured tip speed for the final run.

### Session close · combat overhaul
Godot 4.6.1 on Linux passed editor import, 120 headless startup frames and all eleven suites after final changes. The focused knee fixture first checked the wrong ID after removal reordered the live array. It now selects the first survivor and asserts its stable ID. Replaying 5.12 m/s at that knee gave 9.47 effective piercing speed and removed only its two capsules. The separate cursor-driven close swing reported Waist / Split. The final descent hit before level at -17.71 m/s vertical tip speed. Reviewed Vulkan guard and descending F3 captures. Git diff whitespace check passed.

No open code milestone. Next, playtest the default arc and overflow speed with rapid reversals, guard readability at different headings, comfortable thrust distances, waist targeting against moving and climbing spiders, and the trail / resistance intensity in crowds. These subjective checks remain unverified. A flick ending before the blade reaches the limit can leave the aim clamped until dragging resumes. Terrain occlusion prevents damage but visible blade and trail clipping remain possible. Split debris uses two shell spheres and removes remaining legs. Ordinary corner routing and gait limitations remain as documented above.

## Physical interaction refinement · 2026-12-16
1. Replaced the offset wrist arc with a shoulder-relative two-link solution and a moving cross-body shoulder. Added a grip mesh and sector-wide arm test. Existing input springs and overflow unchanged.

Stage 1 passed the entire suite including 9,559 arm poses, full reach at 99.3%, real cursor thrust and split. Stage 2 removed durability. Shell hits only recoil. Waist splits keep surviving legs attached to the front shell. The last severed leg leaves an intact two-shell corpse. Added an 18-second sleeping debris budget and two capsules per leg.

Stage 2 passed 13 suites, including 100 rounds of repeated front and rear contact, incapacitation, loss of the last leg, waist debris, cleanup, cap and reset. Stage 3 bakes independent size and speed multipliers into G spawns, keeps unit transforms, scales the top-level leg solver and probes, and raises the smallest visible waist to remain in plane. Explicit create() defaults stay deterministic for test routes.

Stage 3 passed all 14 suites. Both extreme sizes planted feet, climbed and descended. The varied swarm reached 12. Stage 4 replaces proximity bites with telegraphed launches, swept contact against the player capsule, one damage latch per leap, airborne tuck and recovery. The isolated impact fixture suppresses attacks via cooldown so it can still check a stationary planted foot.

Stage 4 initially needed an explicit GDScript float on attack height. After correction all 15 suites passed, including dodge, hit, recovery, injured and interrupted pounces. Review found a rear collision offset multiplied the entire world transform by size. Moved scaling inside the transform and added a remote abdomen-centre assertion. Stage 5 uses substepped, damped knee impulses, contact leverage, compliant length projection, foot release and pressure on cursor pose changes before blade sampling.

Stage 5 passed 15 suites including spring recovery, pierce, resistance under continuous pressure and blade catch-up. Changing the rear radius while retaining capsule length initially overlapped the waist fixture. Switched to an exact abdomen sphere. Stage 6 adds F3 contact and population diagnostics, a growing amber wind-up mark, shorter preparatory steps and landing placement without flight velocity lookahead.

### Session close · physical interaction refinement
All 16 headless suites passed on Linux Godot 4.6.1. Final checks covered arm IK, recoil-only shell contact, both death paths, retained corpse geometry, cleanup and reset, contact response, horizontal finishing sweeps at all three sizes, normal and injured launches, missed and interrupted attacks, terrain routes and 12 simultaneous variable spiders. Both size extremes traversed both ramps, stairs, uneven tiles and the vertical block. The original climbing and damaged detour checks passed. The slow cursor arc registered up to 35% resistance, pushed seven legs and caught up. The five-frame cursor thrust still pierced at 8.46 effective m/s, and the close sweep split the waist. The separate focused knee fixture uses a controlled 5.12 m/s axial sweep.

The first updated graphical fixture had an indentation error. Corrected it and inspected both Vulkan captures showing size variation, guard, wind-up, deflection and F3 counters. Editor import, 120-frame main scene startup, sweep smoke test and git diff whitespace checks also passed. The fixed-step 12-spider run reported a worst observed frame interval of about 5.6 ms in the final run. This is a headless measurement, not a sustained rendering benchmark.

No open implementation stage. Living limbs remain IK-driven with bounded spring displacement and compliant projection. Blade resistance uses previous contact pressure, so short overlaps can occur and sustained input can push through. This avoids transform feedback from rigid bodies. Static ground corridor sampling limits pounces to gentle surfaces. Crowds can overlap and debris only collides with terrain. Next manual checks should cover the arm silhouette at extreme left reach, push feel against moving knees, dodging at different frame rates, contact during landing, and performance with a full debris budget. Earlier notes about shell health, proximity bites and short-lived debris are historical.

## Impact weight and adaptive behavior
Stage 1 moves posing after time-ordered contact resolution. A fractional pose path preserves player translation while spending blade speed at the first capsule entry in each subdivision. Added reversed-order close-contact and high-speed follow-through fixtures. Validation in progress.

The momentum fixture passed, including a second cut from sufficiently high entry speed. The prior close swing no longer split through intervening legs. Retained it as a screened-target test and added an exposed waist approach. Stage 2 adds mass-scaled shell losses and sustained pressure, bounded recoil and support compression. Mass follows size squared with clamps.

An initial-overlap fixture exposed equal-time shell and waist entries. Ties now favor the contact nearest the hilt. The first crosswise approach still hit protecting legs. The waist fixture now clears the near legs before striking. Stage 3 sets pursuit to 2.3 m/s, flight to 7 m/s with a 0.19 s floor, preparation to 0.29 s, recovery to 0.36 s and cooldown to 1.05 s. Step duration follows size and pace.

All 17 suites passed with mass, ordered contact and faster movement. On a held cursor the screened target survived, while the exposed bridge split. Stage 4 samples independent temperament traits on successful random spawns and derives attack commitment distance, individual timing and missed-pounce recovery. Explicit fixtures keep direct pursuit defaults.

Stage 4 passed all 17 suites. Stage 5 adds timed decisions, stable-ground withdrawal and circling, mass-dependent stagger, launch capacity checks, and deferred reactions on landing. Added seeded tests for temperament differences, retreat, nearby walls, circling, and losing one, four or six legs in flight.

Stage 5 passed 18 suites including deferred reactions and the 12-spider swarm. Stage 6 adds F3 energy loss, exit speed, continuous sever count, mass, traits and reaction timers. The swing direction check now uses signed joint travel, and angular overflow follows the same realized fraction as the blade. Updated the graphical fixture to include a stagger.

All 18 suites passed after integration. Inspected both Vulkan captures and checked startup. Added an overflow-contact and immediate reversal test plus mass-dependent interruption and ledge avoidance. The brake now progressively yields to new steering during recovery.

All 19 checks passed with immediate reversal and mass-dependent interruption. Crowded landing positions in the seeded swarm motivated testing a shorter reach into the player capsule and a local clearance check against occupied landing spots.

### Session close · impact weight and adaptive behavior

Implemented the six stages. The sweep advances player time and weapon pose separately, refining the first overlapping capsule entry within each sample by bisection. Each outcome reduces remaining speed by the square root of retained energy. Cuts default to 62% energy loss, pushes to 28% and shell contacts to 94% before geometry, force and mass adjustments. The 0.10 s directional brake permits immediate withdrawal. The full cursor goal, WASD and independent world simulation remain active. F3 reports speed, loss, resistance, continuous sever count, mass, traits and timers.

Godot 4.6.1 Linux passed all 19 headless suites, editor import, 120-frame startup, separate sweep smoke and both Vulkan captures. Reviewed the guard, wind-up, deflection and F3 stagger display. An early HUD UID warning disappeared after import. Focused results follow.

- In the same slice a mid-blade cut at 11 m/s left 6.94 m/s at the next leg, which deflected. At 24 m/s the next contact still had 15.15 m/s and severed. A third contact beyond the realized path was untouched in both cases. The loaded overflow test measured 0.0646 radians of a requested 0.0873. Reversal released the brake within two ticks.
- The slow arc pushed seven legs. The fast cursor sweep removed two. A five-tick thrust registered 8.50 effective m/s. An exposed bridge split at 17.30 m/s while the screened approach glanced. Both death paths, incapacitated targets, debris and reset passed.
- Seeded behavior checks covered wind-up interruption, different mass and temperament responses, withdrawal and resumption, circling, wall and edge rejection, occupied landings, and losing one, four or six legs in flight. Both size extremes still traversed ramps, steps, uneven terrain and walls.
- The 12-spider fixed-step run observed a worst interval of 6.34 ms. The revised landing check reduced damage from 588 to 192 in the 580-tick observation with a stationary target. This is one seeded scenario and gives no sustained rendering or balance guarantee.

No pending implementation stage. The model uses sampled contacts, a scalar speed budget along the proposed pose and compliant pressure. Shallow grazes, visual overlap under continued pressure or player translation, and crowd overlap remain possible. Retreat and repositioning depend on gentle local footing. The next manual pass should compare the forward brake against rapid reversals, shell pressure at both sizes, waist accessibility, dodge timing, and whether occupied landing checks leave enough pressure in crowds. Evaluate temperaments and the decision interval with several moving targets and check performance with a full debris budget.

## Minor combat responsiveness
Overflow now starts from cursor demand at 720°/s. A flick finishes its remaining angle unless reversed or released. Passive alignment cannot arm a hit by itself. Sever and shell losses are 0.50 and 0.85, recovery 0.075 s and pressure resistance 0.45.

Godot 4.6.1 passed 120-frame startup and brake, stance, momentum, regions, sweep, impact and controls. The old fixed speed assertion failed and now checks retained energy and angular speed against tuning. The fast cursor sweep removed two legs. At 11 m/s the next contact deflected at 7.89 m/s. A HUD UID warning fell back to the script path. Manual flick and resistance feel remain unverified.

## Aggressive spider overhaul
Pursuit now uses a single mobility curve, faster steps and a recentered footprint. Prepared attacks use bounded velocity lead, a 0.12 s minimum flight and a low one-sided lunge. Crawl, damage, gait and climb checks passed. The old short hop exceeded the frame displacement bound, so jump height now scales down for short flights. Widened the physical and visual waist opening and started broadside cursor checks.

The first broadside thrusts showed the rear legs screening the bridge. Repositioned the two rear pairs laterally and kept their normal live capsules. Cursor thrusts then split intact and three-leg targets at 0.85, 1.0 and 1.15 scale. The frontal control remained screened. Pounce timing, dodge, finishing sweeps and both terrain sizes passed. Added profile-weighted spawns, committed retreat and orbit movement, and F3 profile and attack inspection.

A lateral runner initially outran the lead. Bounded prediction now permits up to 0.60 m extra lateral interception reach. The same WASD run was hit, and a post-launch reversal dodged. Measured 95%, 80%, 65% and 19% travel with six, four, three and two legs. Three- and four-leg tests landed both balanced leaps and one-sided lunges. Seeded profile checks passed after updating the former Reposition expectation to Circle. Reengagement now persists after an orbit. Added cursor cuts and thrusts during the normal recovery window.

All 22 headless suites passed including 12 recovery-window cursor splits. Vulkan review showed overly long velocity lines, so the overlay now caps those lines and marks the committed landing separately. Exposed the injury curve in Ground mobility with the same speed fractions.

### Session close · aggressive spiders · 2026-12-17
Godot 4.6.1 Linux passed import, 120-frame startup and the final 22-suite run. Reviewed Vulkan frames for both size extremes and the updated F3 markers. Player and sweep code are unchanged. The wider visible waist, revised leg spread and 12.1 m/s threshold preserve actual chronological occlusion and the two death paths.

- The committed moving-target leap covered 4.87 m in 0.443 s. A steady lateral run took one bite and a reversal after launch took none. Three and four legs still attacked with both broad and one-sided support. Two legs crawled and one remained damageable while down.
- The seeded aggressive spider stayed committed after injury. The cautious spider retreated to 4.32 m, orbited about 89° and reengaged. The flanker orbited about 88° and switched sides after a miss. All three profiles appeared in the 12-spider run, which dealt 348 damage over 580 observed ticks. Worst observed headless interval was 9.49 ms.
- Cursor-driven cuts and thrusts split intact and three-leg spiders at 0.85, 1.0 and 1.15 scale during staged broadside landing and recovery. The prior frontal fixture still glanced. Climbing, damaged detours, terrain, pressure, ordering, controls, health and reset passed.

No open implementation stage. These tests establish repeatability, not live balance. Manually check the shortened telegraph, lateral lead, waist openings against moving crowds, one-sided gait and profile readability. Local probes can interrupt or reverse an orbit near hazards. Landing checks consider nearby bodies but cannot guarantee separation throughout flight. Rendering performance needs sustained playtesting.

## Centipede and waist refinement
Shortening the spider waist initially screened a lateral cut on small targets and moving the abdomen too far forward blocked a large-target thrust. The 0.73 m bridge now uses shared mesh and capsule endpoints and radius, with a small shell seating adjustment. All twelve existing waist inputs passed at 12.1 m/s. Added cell models, head claws and F spawning with full corridor checks and a live cell budget.

- F spawning passes 6/12-cell placement and budget checks. Added independent planted legs with distance-based phases and a recorded surface path sampled by chord length. Turn, wall and stairs passed on the first run. Tile seams returned invalid support, prompting offset probes.

- Corrected support normal rejection. All five movement routes pass. Shared damageable targets now include live cells, whose IDs, feet and trail survive ownership transfer. The split and restart fixtures passed, including promotion during ascent and a synthetic cursor thrust on a distant tail at 15.19 m/s with 53% loss.

- Added committed approach, withdrawal, orbit, wind-up, claw lunge and recovery. Two surviving three-cell fragments each hit once in the independent attack fixture. A sidestep after launch avoided the next attack. Added mixed HUD counts and F3 cell, support, claw and behavior inspection.

- First 27 suites passed and Vulkan normal/F3 captures showed both creatures. Added a 48-cell mixed fixture and an explicit within-tick transfer check. The initial test stroke grazed past the intended first cell. Corrected the entry alignment and measured 11.46 m/s on the break, 7.86 on the surviving head, with no contact reset.
- Saw a 29.2 m/s follower spike when a lunge pulled the tail off a wall. Rounded the inside bends. The first ascent arc used a displaced center, causing a 38.7 m/s head step. Anchoring it at the incoming position restored the 10 m/s peak in the seeded run. Maximum recorded follower speed was 20.9 m/s and worst spacing deviation was 0.065 m including attacks.

### Final verification
- One unseeded spider terrain rerun failed the final height/slope assertion. Four instrumented retries all reached the 2 m platform, with sampled body height varying by attack phase. The original failing pose was not captured. Seeded that fixture, kept its original checks and added an anchor check at the same deadline. Spider movement and attack parameters are unchanged.
- Godot 4.6.1 Linux import, 120-frame headless startup and all 28 suites passed on the final run. The six added suites cover F and the live budget, surface routes and planted feet, splitting and promotion during climbing, contact ordering, cursor-driven tail damage, mixed restart, independent hits, dodges, head loss during a lunge and crowd motion. The 12 original cursor waist cases passed. Mixed normal and F3 Vulkan frames were inspected.
- Four 12-cell chains and one spider ran for 660 fixed ticks. All four heads lunged, with zero recorded head overlaps below 0.6 m against their own nonadjacent cells. Peak measured interval after warmup was 6.62 ms on this headless run. This excludes setup and does not establish sustained graphical performance.

Implementation complete. Check real-time telegraph readability, live sword break difficulty at 10.2 m/s and crowded corners manually. F requires a clear flat starting corridor. Local probes can hesitate at tight edges and trailing cells may briefly accelerate during a climbing turn. Separate creatures can overlap. Centipede legs remain attached to cells. Each dead cell uses one terrain-only sphere with the existing 18-second lifetime and shared debris cap.


## Centipede impact and regeneration refinement
- Added contact-weighted spring translation and rotation, two-link recoil propagation, spacing projection and temporary foot release. New leaders grow over 1.5 seconds while moving slowly and keeping their original ID and damage volume. Initial leaders remain fully formed. Validation in progress.

- An inferred impulse weight failed compilation. Added an explicit float. Targeted motion, split, blade, response and attack tests passed. Measured 13.7 / 5.7 / 2.4 cm displacement at the strike and first two neighbors with the weak sweep. The same-tick transfer still spent 53% of energy before the second hit. Began debris tuning with flattened convex shells, lower-leg support capsules and contact-derived momentum.

- All nine pieces in the mixed drop test slept within 274 ticks. The off-center tests produced opposite spin on opposite strikes. Existing expiry, cap, pose transfer and reset checks passed. Added one shared world-space droplet pool fed at successful strike sites using the sweep contact and impact vector.

- Contact-point, gravity, color, burst count and cleanup checks passed, including a split into two living chains and suppressing the effect at zero intensity. Reviewed both Vulkan captures with green droplets and an emerging head. F3 displayed growth progress. Added a duplicate waist contact guard before final regression.

### Verification and remaining checks
- Linux Godot 4.6.1 passed import, the 120-frame startup check and all 31 suites. The original 28 include cursor combat, both species' terrain routes, arm and sword controls, waist accessibility, claw and pounce attacks, debris limits and restart. Updated timing checks require the new head to remain harmless while growing and then land its own attack.
- New checks cover local twist and recoil falloff, foot release and replant, unchanged growth after another cut, repeated decapitation, opposite impact torques, nine sleeping pieces, one burst per cut and world-space trajectories. Four 12-cell chains and one spider recorded a 5.26 ms peak interval after warmup. Two live fragments with the 72-piece debris limit and initially full 256-droplet pool recorded 2.89 ms after setup. These fixed-step headless samples exclude rendering and creation spikes.
- No open implementation milestone. Keep the 10.2 m/s cell threshold, 8 m/s leg threshold and 12.1 m/s waist threshold. Manually assess recoil and the 1.5 s vulnerability window against moving enemies, droplet readability under rapid cuts and piles on slopes. Debris uses approximate terrain-only collision. Droplets have no surface collision. Visual captures do not establish sustained frame rate or gameplay feel.

## Blood, occupancy and spider melee
- Increased the default bursts to 15 / 24 droplets and added terrain sweeps, a bounded surface print pool and configurable red player feedback. Player damage receives the bite, pounce or claw contact once per hit.

- Headless MultiMesh readback returned zero positions. The stain check now uses the transforms submitted for rendering. Floor, slope, wall, fade, red hit, lethal pause and restart passed. Shared shell and cell occupancy, trajectory reservations and procedural movement guards are under integration.

- Early full-budget runs showed gridlock and follower speed spikes at abrupt pivots. Switched to steering around predicted contacts, shortened occupied lunges, preserved the incoming tangent on oblique climbs and shifted local, floor-supported route sections together. Retained extra tail history after a 0.42 m spacing error. All four heads attacked in the next run with a maximum 0.069 m gap error. A shift type inference failure was fixed. Added scaled mandibles and a shared attack lock for bites and pounces.

- Close attacks passed 6 vs 12 damage, dodge, three- and four-leg bites and support loss. The old 1.6 m launch fixture walked into bite range before its initial cooldown expired. It now starts ready just outside bite range and retains its short flight assertion. The damage fixture now expects a light hit at 1.3 m. Fixed the swarm measurement's scene reference. Added checks for a mid-flight blocker, split volume transfer and a wall across closing jaws. A 0.39 m overlap involved a rotating abdomen at a rim, prompting an angular constraint there too.

- The first constrained rim run exposed basis drift. Re-orthonormalized interpolated poses. Import, 120-frame startup and all 34 headless suites passed. Sampled proxy penetration was zero for both the 12-spider and 48-cell mixed runs. Added a graphical readback check and explicit stain recycling coverage.

- Final Linux Godot 4.6.1 checks passed. The expanded stain test cycled 768 droplets through 512 slots, checked floor, ramp and wall placement, persistence at 24 s, fading at 36 s, expiry at 39 s, lethal spray and restart. Inspected normal and F3 Vulkan captures. Rendered stain readback was within 12 mm of the terrain hit.
- The two seeded crowd checks sampled every fourth physics tick. Peak headless intervals were 10.74 ms for 12 spiders and 14.12 ms for 48 cells plus a spider. All four heads launched in the latter. The mixed debris and droplet check peaked at 4.53 ms after setup with a 72-body debris budget and 256 initial droplets.
- Manual follow-up remains for bite readability across sizes, stain visibility in sustained combat and graphical performance around busy wall rims. Occupancy uses approximate body volumes and local steering. Crowds can hesitate and legs, recoil or tight surface changes may briefly overlap.

## Faster centipedes and directional blood
- Raised base speed to 4.225 m/s, lunge to 12.5 m/s and break threshold to 12.24 m/s. Increased foot lead while retaining distance phases. Added a planted closing bite sharing the lunge cooldown and regeneration gate.

- Bite hit, dodge, blocked snap and delayed replacement attack passed, as did the five gait routes and independent lunges. At 12.95 m/s a sweep broke a cell, spent 53% energy and pushed its newly promoted neighbor at 8.88 m/s. First crowd check exceeded tolerance at 0.131 m. Capping the last lunge tick at the reserved distance brought it to 0.091 m. Added a clearance check before committing lateral yields.

- Both occupancy checks passed after validating the shifted trail. Mixed run saw zero sampled overlap, 12.5 m/s peak head speed and 0.0655 m worst spacing deviation. The sweep now passes the realized point velocity separately from effective damage to drive a bounded spray cone. Terrain marks use droplet size and tangential velocity at the actual ray hit.

- Blood, stains, spider bites, sweep and cursor-driven tail checks passed. Added pooled mesh-local traces using each primitive's actual triangles. Surfaces retain marks through reparenting. Successful cuts can leave a short blade trace and one delayed drip per fresh wound.

- Local trace checks passed through detach and reparent. The new glancing ground test initially sampled its post-restart scene before the first physics step. Added the usual settling frames and extended the bite check to point-blank closure with folded hooks.

### Verification and follow-up
- Linux Godot 4.6.1 passed import, 120 headless startup frames and all 36 suites. The planted bite dealt 7 once at 0.40 and 1.08 m, missed behind a wall and after a dodge, and worked after regrowth. Committed lunges retained 14 damage. Cell hits at 12 m/s yielded and 12.3 m/s broke the cell. A cursor-driven tail thrust broke it at 15.19 m/s with 53% loss.
- Tests verified oblique spray alignment, real droplet landing and streak direction, persistent local marks on severed legs and cells, blade feedback, drips, bounded recycling and restart. Inspected both Vulkan captures and checked rendered mark positions against the moving mesh transforms.
- The final seeded 48-cell mixed run saw four attacking heads, zero sampled overlap and a 13.06 ms peak interval after warmup. The full debris and droplet fixture peaked at 4.27 ms after setup. These are headless samples and exclude creation and rendering costs.
- Playtest the faster approach, 0.14 s bite tell, severing effort and splatter readability in prolonged crowds. Local avoidance can still pause at tight corners. Attached flecks approximate one face and may cross edges. Nearby splash is sampled at the cut. The 192-slot local pool retires the oldest marks first.

## Procedural fire
- Added a scene-owned Molotov, terrain-sampled fields, heat graph, capped effects, single player burn clock and species adapters. Structural failure uses the existing leg removal, waist retirement and cell split paths without manufacturing blade impacts. Validating integration before steering changes.

- Corrected a grid vector inference error. Startup and seeded localized knee, detach and 3+3 thermal split checks passed. First headless RMB check failed to launch. Using the sword input stage and explicit viewport yielded a 0.5 mm landing error. Overlapping sources caused one 16 HP burn. Extended the test deadline to include lethal restart. Added committed avoidance and panic through the existing traversal and gait paths.

- Cross-species, debris-to-player ignition, thin-wall isolation, avoidance, panic interruption and recovery passed. Normal and F3 Vulkan captures showed the throw and localized flames. The first 48-cell, eight-spider stress run peaked at 469 burning parts. Profiling found 31 ms in terrain sample scans and 17 ms in contact checks. Replaced sample scans with a shared irregular footprint and support rays, hashed cold capsules only and bounded deferred debris creation.

- Revised stress pass measured 34.5 ms peak, 14.1 ms mean and up to 401 burning parts. Terrain checks fell to about 2–5 ms and contact/spread to 3–5 ms per active heat tick. Removed temporary profiling, retained last simulation time in F3. Added throw range, wall interception, scorch expiry, waist failure and short contact checks.

### Verification and follow-up
- Linux Godot 4.6.1 import, 120-frame startup and all 41 suites passed. Inspected normal and F3 Vulkan captures from tests/fire_view.gd. They show localized flames on both species, a burning player, a bottle with a spark trail, terrain scorch and smoke. RMB and sword grip worked together with a visible cursor. Flat landing error was under 1 mm. A tall wall intercepted a throw, the range clamp held at 9 m and the cooldown rejected a second click.
- The five additional suites cover delayed knee spread, leg and waist failure, a 3+3 thermal split, sword-detached burning debris, player and cross-species contact, wall isolation, avoidance, cancelled attacks, recovery, expiry, lethal pause and restart. Three overlapping fields caused a single 16 HP burn. Char stays on exhausted parts. New player ignitions have a 1.2 s grace period.
- The final 340-tick headless stress run began with 48 cells, eight spiders and five active patches. It reached 401 simultaneous burning parts and the 72-piece debris limit. Mean interval 13.12 ms, peak 31.18 ms. These fixed-step samples exclude sustained graphical rendering. Heat uses 0.1 s steps and can miss very short contacts. Up to four queued structural failures resolve per physics frame. Under load some decorative flames are omitted.
- Follow up with live testing of crowded wall transitions, close self-ignition risk, danger readability over blood and scorch, and sustained frame pacing at high fire counts. Local detours can enter a second hazard. No fuel flow around corners or independent centipede leg amputation.

## Prisoner and cavern
- Confirmed Godot 4.6.1 and Blender 5.3.1. The sandbox blocked Snap confinement, so Blender runs in approved background mode. Added the original mesh, armature, scar projection and GLB generation source.
- Exported 5,916 triangles with 16 bones and two skinned meshes. The runtime pose follows final blade motion after resistance. Added a moving chest anchor for player flames and synthetic grip checks.
- Arm and rig checks passed including 424 sampled grip orientations and 48 live moving frames with both blade endpoints aligned. Inspected five rendered views across guard, back, wide attacks and thrust. Added independent test and cavern scenes and C/R reload routing.
- Built a seeded stone cavern with an irregular rim, gallery, stair, climbable outcrops and folded floor. Fixed a script quoting error and a GDScript mesh type inference error. Reviewed Vulkan views of the center with and without fire, the gallery and a foreground cutaway. Both species crossed the two cliffs, stairs and rough floor in eight route checks. The first C/R integration check failed simultaneous G/F spawning. The original radial search could not place a complete chain.
- Added optional spawn lane markers and widened the gallery. Both C switches and a paused R reload passed with G and a 12-cell F spawn in the cave. A support gap introduced by widening the gallery sent a chain down at the top step. Closed the seam and reran the eight creature routes successfully. W+D also reached the 2 m gallery. A 36-trial spawn sample succeeded 36 times per species alone and 35 times with a spider already present. Occupied lanes still reject a spawn.
- Corrected the fire mount for the nested skinned character to keep the player heat capsule. Added an assertion for the actor and upper endpoint. Darkened the outer cliff tops, added gallery inlays and moved chain rim steering ahead of contact.
- Godot import, 120-frame startup, rig, maps, cave and cave_spawn checks passed. Captured five close views without arena obstructions and five cave frames in Vulkan Forward+. Inspected guard, back, full extension, raised gallery, side lanes, foreground cutaway and combat with both species and fire. Reviewed the fire scene on the new player as well. All 45 suites passed on Linux Godot 4.6.1, including all 41 prior suites. No script errors or warnings in the suite output.
- Rebuild from the project root with `blender --background --factory-startup --python-exit-code 1 --python art/source/prisoner.py`, then run Godot --headless --import. C swaps the map on a clean scene reload and R restarts it. Only the SceneTree map preference persists.
- Follow up with manual crowd fights behind rocks, long frame pacing checks, and strafing through the stairs. The cutaway prioritizes the player and seven nearby enemy heads. Tails, gravel intersections and hidden solid rock edges can still be noticeable. The player gait has no foot probes and can slide or clip on abrupt turns or steps. Extreme guard angles can crease the elbow. Scripted renders do not establish subjective combat feel.

## Larger prisoner and connected cavern
- Scaled the rig and capsule by 1.22, kept blade length and horizontal attack geometry in world metres, adjusted the raised grip and refitted the visual arm. Updated enemy contacts, throw origin and fire anchors. Added a mesh-only fill light and disabled char accumulation just for the prisoner.
- Rig, arm, stance, bite, centipede bite, heat and fire checks passed. The initial 600-frame check ended fire and bite prematurely. Reimporting cleared the HUD UID cache warning and a 2,000-frame budget let both tests complete. Inspected the new guard at gameplay zoom and the wide grip in Vulkan.
- Added a connected southern hollow, open passage and local pursuit waypoints. Replaced the absolute arena climb and spawn bounds with map geometry and area tests.
- Fixed an incomplete arena helper edit and a centipede steering type inference error. The first seeded spawn check lost one previously clear corridor. Added a validated lengthwise lane in the passage. Player travel reached z=40.79 and both species covered both directions plus the new 2.1 m shelf. The route exposed near-parallel normal interpolation errors first in the head and then the trail. Switched tiny angles to linear blending before normalization. Vulkan review showed flames hidden inside the enlarged torso, so their anchor now follows its camera-facing surface.
- Reimport, 120-frame startup and the revised hollow and spawn checks passed without interpolation errors. Full regression stopped at the pounce travel check. The enlarged contact radius had inadvertently shortened the committed jump. Restored the original aiming stand-off while retaining the new physical contact capsule.
- A second run identified the initial separation step turning a spider away from a valid close bite. Made it back up facing the player in bite range and fixed a GDScript boolean annotation. Damage, bites, pounce, moving-target interception and dodge, and cursor controls passed without changing those test expectations.
- Reviewed gameplay and overhead captures from tests/hollow_view.gd. The broad opening opposite the stairs leads into a 22.5 m nominal radius chamber from the 14.9 m original, roughly 2.28 times the footprint before rock intrusions. Confirmed the raised blade, full extension, restricted fill, combat contrast, foreground cutaway and visible flames. The player fire check confirms 16 HP lost, no char metadata and unchanged albedo after extinction. The heat test still checks permanent char on an enemy joint.
- Final Linux Godot 4.6.1 run passed all 46 suites without engine warnings or errors. Includes 424 grip samples, 48 moving sweep frames, C/R reload, original cave routes, both directions of the opening, both species climbing the new shelf and mixed spider plus 12-cell spawns at four hollow sites. Reviewed Vulkan frames at gameplay zoom and a separate overhead layout capture. git diff --check passed.
- Manual follow-up remains for sustained crowd performance, combat feel at the larger contact radius and visibility near the passage walls. The two waypoints guide pursuit without global pathfinding. Crowds may hesitate, occupied corridors may reject spawning, and the cutaway still prioritizes the player and seven nearby heads.

## Prisoner surface and close combat
- Replaced offset scar ribbons with a generated front/back diffuse map packed in the Blender source. Broadened the waist, rib cage and shoulders while preserving bone positions and sword geometry. Investigating hit response and close attack selection.
- Blender 5.3.1 generated 5,356 triangles and a packed 512 px diffuse map. Reviewed front and back poses in Vulkan. Added a bounded player overlay driven by the imported skin weights, impact triangle coordinates and the existing terrain-clipped droplet paths. Validating its attachments and expiry.
- Verified the player blood overlay in guard and cross-body poses and tested stain expiry without material replacement. The spider bite suite now covers one, two and three legs, a cut during closure and an anchored single-leg snap. All dealt 6, pounce dealt 12, dodging prevented damage. Occupancy and lethal reset checks passed. Shared contact scale is 1.23.
- Centipede bites were gated by Pursue, a narrow heading and forced repositioning after every lunge. Prioritized planted snaps in range during ground maneuvers or preparation, retained committed flight, cooldown, recovery and regrowth locks. Increased travel, turning and attack pace. Testing integrated behavior.
- Faster lunges initially exceeded the follower speed check. Holding after every lunge also blocked an approaching second fragment, while always withdrawing left one attacker stalled in a crowd. Settled on 14.15 m/s and a tail clearance check after a hit. The mixed 48-cell check recorded four attacks and no overlap. Independent fragments both hit. The new melee scenarios verified orbit, retreat, preparation interrupted by a bite, lunge then bite for 14 then 7, and no hit through another body.
- Final defaults are 5.5 m/s travel (+30%), 38° bend per cell, 1.08× orbit pace, 0.225 s lunge preparation and 0.115 s bite preparation. Kept 14 and 7 damage. Switched two timing checks from a fixed frame to the actual launch state. Fixed a type inference error in the new melee test. Restored Crawl or Incapacitated after bite recovery and reran bite and damage/reset checks successfully.
- Godot 4.6.1 on Linux passed startup (120 frames) and all 48 suites without engine errors or warnings. Includes rig and sweep alignment, injured bites, melee priority and blocking, regeneration, splitting, cave traversal, fire and reset. Reviewed Vulkan renders of front and back, raised guard and cross-body strike. Verified red and green droplets, a moving elbow, timed fade and pool reuse. git diff --check passed.
- Player marks default to 18 slots and 15 s. Limit nearby droplet checks to ten per physics tick, so dense spray can skip spots. The overlay assumes the generated four-weight meshes share the prisoner skin. Playtest fast frontal bites, dodge timing and pressure against mixed groups, especially near tight cave walls. Headless checks do not establish relative difficulty or sustained rendering performance.

## Standalone releases
- Found matching Linux and Windows 4.6.1.stable x86_64 release templates already installed. Added native desktop fullscreen, F11 via the pause-safe HUD, expanding canvas coordinates and input rebasing on resize. Added reusable embedded PCK presets. Validating viewport behavior and exported artifacts.
- The first X11 launch had a 1600×831 client on a 1600×900 desktop. Added a single post-map fullscreen retry. Waiting for borders on exit also fixed 37 px of lost client height. Verified the 1600×900 framebuffer, window resizing and F11 while paused, plus cursor-to-blade agreement at six sizes up to 3840×2160. Rebuilding both releases with those fixes.
