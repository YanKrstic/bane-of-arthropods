# Bane of Arthropods

A low-poly dark fantasy combat game with an open test arena and a torchlit cavern. Play a scarred prisoner in an iron helm. Press **C** to switch maps. Spiders die only when you sever the waist or remove all eight legs. Steer a sword through an articulated spider's legs, then watch how its gait and route change. The arena starts empty. Press **G** for a spider or **F** for a centipede. Cutting a long centipede in half can leave you fighting two.

## Standalone releases

Launch the single executable for your platform. Each x86_64 release includes the game data. No Godot editor or separate PCK is needed. Linux users can restore execute permission with ``chmod +x Bane_of_Arthropods_Linux.x86_64`` if it was lost during transfer.

The game starts fullscreen at the desktop resolution. Press **F11** to switch to a resizable window or back, including at game over. Switching maps or restarting preserves the mode. The 1280×720 design size scales the HUD while the game renders at window resolution. Wider or taller screens expand the view without stretching the image.

## Run from source on Linux

Use **Godot 4.6.1 standard** (GDScript, Forward+, Jolt), the tested version. No plugins, asset downloads or build step are required. Import `project.godot` in the editor and press F5, or run from the project root with the installed binary.

```bash
export GODOT=../../Godot_v4.6.1-stable_linux.x86_64
"$GODOT" --headless --import
"$GODOT" --path .
```

If installed on PATH, use `export GODOT=godot`. Import once on a fresh checkout and after regenerating the GLB. The level and actors are assembled at runtime, so the main scene initially looks empty in the editor.

## Export from Linux

Use the matching 4.6.1.stable templates. If needed, open **Editor → Manage Export Templates** in Godot 4.6.1 and install the matching package. The standard Linux template folder is ``~/.local/share/godot/export_templates/4.6.1.stable/``. Use the same data directory for export as for installation.

From the project root, run the following commands to rebuild both release files. The directory spelling **Bulids** is intentional.

```bash
set -e
GODOT=../../Godot_v4.6.1-stable_linux.x86_64
out=/home/yan/subarea/GAMEDEV/Bulids_Bane_of_Arthropods
mkdir -p "$out"
"$GODOT" --headless --import
"$GODOT" --headless --export-release "Linux" "$out/Bane_of_Arthropods_Linux.x86_64"
"$GODOT" --headless --export-release "Windows Desktop" "$out/Bane_of_Arthropods_Windows.exe"
chmod +x "$out/Bane_of_Arthropods_Linux.x86_64"
(cd "$out" && ./Bane_of_Arthropods_Linux.x86_64 --quit-after 420 --max-fps 60)
```

The two ``export_presets.cfg`` presets embed the PCK, exclude ``tests/*`` and omit console wrappers. The Windows executable is unsigned. Confirm the game reaches the arena, test F11 and check a map switch on each target desktop before publishing. On Linux, ``file`` and ``objdump -h`` can verify architecture and the embedded ``pck`` sections.

## Controls

| Input | Effect |
| --- | --- |
| WASD | Move relative to the screen at 5.6 m/s in free movement or 4.5 m/s in combat |
| Mouse | Face the cursor with the blade raised in free movement |
| Press left mouse | Bring the sword down toward the visible cursor with a live damaging sweep |
| Hold and move around the player | Steer the blade. Keep dragging past the arc to turn the body |
| Hold and move inward / outward | Retract or thrust along your current aim |
| Release left mouse | Disable damage immediately, raise the sword and resume cursor facing |
| Right mouse | Throw a Molotov at the terrain under the cursor, including while holding the sword out |
| G | Request a spider near the preferred seven-metre radius |
| F | Spawn a centipede on a clear stretch of terrain |
| F3 | Toggle the live inspection overlay |
| F11 | Toggle fullscreen and windowed mode |
| C | Switch between the test arena and cavern, starting a fresh encounter |
| R | Restart the current map at any time, including after death |

The cursor stays visible. During combat its position on the plane at sword height sets angle and extension independently. Change aim during the descent, combine directions, or reverse mid-swing. Hits come from actual blade travel. The guard, the return movement and a stationary blade are harmless.

Inside the ±78° arc, only the sword turns. A flick outside the arc turns the body at up to 720°/s until the cursor is within reach, even after the mouse stops. Reverse to cancel the remaining turn and keep the new facing. Moving radially past full extension has no steering effect.

## The cavern

The first map is the original test arena. **C** loads a vaulted stone chamber with an open fighting ring. From the center, hold **W+D** to climb eight steps up to the gallery. Lure creatures over the two broad rock faces to either side or head toward the broken ground opposite the stairs. Look for the front of a centipede climbing while its tail is still planted below. Hold **S+A** from the ring to follow the uneven ground through the opening opposite the steps. Two braziers mark the entrance to a continuous second chamber with about 2.3 times the first chamber's footprint. The open center and broad climbable ledges leave room for larger fights. Only thrown fire creates burning ground.

`main.gd` loads either `arena/arena.tscn` or `cave/cavern.tscn` into the same gameplay scene. Only the map choice survives a reload. Health, enemies, debris, occupancy, bottles, fire and stains reset. The cavern uses seeded stone meshes, shared terrain shading, static triangle collision and instanced gravel. Three lane markers help fit long centipedes when the usual radial search fails. Occupied corridors can still reject a spawn.

## Prisoner asset workflow

The exported GLB is included. Blender is only needed for rebuilding the asset. Run from the project root with Blender 5.3.1 and the Godot path set above. The generator overwrites both the editable scene and the game asset. Keep any manual Blender edits in a separate copy.

```bash
blender --background --factory-startup --python-exit-code 1 --python art/source/prisoner.py
"$GODOT" --headless --import
```

`art/source/prisoner.blend` contains the armature, weighted body, a packed 512×512 skin texture with flat painted scars, cloth and metalwork. `art/source/.gdignore` keeps Godot from importing it twice. `art/characters/prisoner.glb` carries two skinned meshes and 16 bones. `player/rig.gd` drives breathing, gait, torso and free arm procedurally. The imported rig and collision capsule are 22% larger than the source measurements. The arm bends to the final grip after contact resistance, keeping the blade at 1.61 m and the horizontal strike plane at 1.05 m. Player → Fill Energy adjusts a soft light restricted to the prisoner. Flames and smoke follow the torso. Burns still cost health and leave the player's materials intact.

## Experiments

- **Place a fire.** Right-click ahead of a pursuer. The bottle spins along a ballistic arc and breaks on its first terrain hit. The default range is 9 m and cooldown is 1.7 s. Try throwing over stairs or against a wall. A patch lasts 5.6 s and leaves a fading scorch.
- **Watch the spread.** Aim near the edge of a group. Each exposed limb section, joint or shell heats separately. Fire can pass to neighbors or to another creature by contact. Cut off a burning leg and watch it keep burning on the floor. Sustained heat can sever a spider leg, destroy the waist or break a centipede cell. Thermal breaks follow the same survival and regrowth rules as cuts. Centipede legs remain attached to their cell.
- **Watch the escape.** Enemies steer around flames and eventually risk a blocked route. Burning enemies interrupt attacks and run in curves with higher steps. A spider in flight finishes its arc harmlessly. Once no attached part is burning, surviving creatures resume their normal behavior.
- **Avoid friendly fire.** Both a burning patch and contact with burning creatures or debris can ignite the player. Leave the flames and keep moving or fighting. One 3.2 s burn deals four ticks of 4 HP by default. Overlapping sources cannot stack the damage or refresh the timer. The player can reignite after 1.2 s of protection. Creature parts exhaust their fuel once and stay charred until removed. R clears all fire, cooldowns, scorch marks and debris.

- **Centipedes.** Follow the teal shells and look for the lime crest and gold claws. The head leads each cell around turns and over walls. At close range, watch for a small head lift and hooks folding back. Step away before they snap shut for 7 damage. A higher rear signals the 14-damage lunge. Sidestep after launch. Both attacks require actual claw contact, hit once and share a cooldown. They can interrupt circling, withdrawal or lunge preparation to bite if you step in front. They can also hold their ground for a follow-up bite after landing a lunge.
- **Splitting.** Slice or thrust through a shell at 12.24 m/s effective speed. Weaker hits resist the sword, twist the struck shell and bend its neighbors. Watch for a brief loss of footing and recovery. Legs support the gait and stay attached. Each run of at least three cells survives with its first cell as head. Destroying cell five of ten leaves independent groups of four and five. A replacement head grows on the first surviving cell over 1.5 seconds. Its crest pulses and changes color while eyes and claws emerge. It can move slowly and take hits but cannot attack until mature. Cutting farther down the chain preserves growth already underway. An original head keeps its attack cycle. Aim for a cut that leaves one or two cells on a side to turn that entire side into debris.
- **Opening strike.** Spawn one spider and let it approach. Press and hold as it enters reach. Change aim during the descent and watch the tip sweep in F3. Release near the spider to check that raising causes no hits.
- **Follow-through.** Sweep across several knees. The first cut slows the rest of that stroke, including inside a single tick. A fast stroke can still cut twice. Pull back or reverse to regain control. Continuing to press through a shell meets heavier resistance. Try clearing a flank before aiming at the waist.
- **Piercing.** With the sword level, move inward to the inner arc and then quickly out to the outer arc on the same ray. Try to meet the spider near the tip during extension. A pure pullback is harmless. Withdraw clear of the part before striking it again.
- **Local damage.** Move slowly across an outer knee to see deflection and recovery. Repeat faster to sever the leg. Sidestep a leap, then cut or thrust at the orange bridge from the side during recovery. Aim toward the abdomen end of the bridge. A frontal swing can spend most of its speed on the shell or a leg first. Front and abdomen hits can recoil or stagger a spider but never kill it. A split throws the two sections apart with the remaining legs attached to the front. Removing the last leg leaves the shells joined.
- **Close bite.** Watch the spider lift its front and spread its fangs. Step sideways or back before they snap shut. A frontal hit deals 6 damage once. Even the last remaining leg is enough for a bite. The bite and pounce share one attack cycle.
- **Dodge a pounce.** Watch for a crouch and a widening amber mark on the abdomen. A healthy spider prepares for roughly a fifth of a second and leads moving targets. Change direction just after launch. It commits to a landing point, can deal 12 damage once during flight, then lands and recovers. Spiders wait for stable footing and a clear landing spot. If an airborne spider loses too much support it completes the arc without biting.
- **Temperament.** Aggressive spiders close directly and retry quickly after a miss. Cautious spiders often stagger after losing a leg or taking a heavy blow, back away facing you, orbit, then attack from another angle. Flankers approach obliquely, circle toward the edge of your sword sector and change sides after a miss. A white abdomen mark indicates stagger and cyan indicates withdrawal. Retreat leaves every remaining part vulnerable. Try a heavy shell hit during preparation to interrupt a launch.
- **Feedback.** Green droplets follow the sword at contact. Stronger cuts throw more droplets in a wider cone. A waist split or a cut leaving two living centipedes produces a larger burst. Player damage sprays red at the hit, including the final blow. Droplets leave matching marks where they land on floors, slopes and walls. Graze a slope to see elongated streaks and smaller satellite spots. Watch the stains outlast debris and fade over their final 7.6 seconds. Look for a short trail on fast swings, amber sparks that grow with limb deflection, blue shell hits, silver waist glances, a wider ring on heavy resistance, cyan rings on piercing contacts, red on severing and pink on body splits.
- **Surface marks.** Heavy glances can leave small flecks. Cuts stain the struck part and can splash nearby shells. Marks follow moving legs and cells into debris. Look for an occasional drip from a fresh cut and a small green mark on the sword for seven seconds.
- **Adaptation.** Back away after severing legs. Look for slower movement, leaning and regrouped steps. By default the spider needs five legs and some support on both sides to climb. Three or four surviving legs can still propel a full leap if they span both sides and front and rear. A narrow or one-sided base produces a shorter, lower lunge. Two legs allow a slow crawl. With one leg the spider stays put. Neither can jump, but both can still bite if you approach the mouth. Its surviving legs remain targets. Incapacitated spiders count toward the enemy cap until killed or reset.
- **Terrain.** From the origin hold W+D for the stairs up the platform. Two slopes flank them. S+A leads to uneven tiles. W+A leads to the orange L wall and S+D to the straight block. Lure a spider across a wall and watch it turn onto the face, round the rim and descend. The floor grid uses two-metre intervals.
- **Crowds and reset.** Mix G and F near a wall. Watch bodies steer around each other, leave space for landings and cut attacks short if another creature blocks the route. Spawn attempts check the terrain, player and both enemy types. If the ring is crowded, nearby radii are tried. Requests fail safely if no site is available or the spider cap of 12 is reached. F checks the entire body corridor and may skip a request if the floor is crowded or fewer than the minimum cells fit the budget. Splits never consume extra cells. Size and pace vary independently. Stand still to test pounce contact and death. R clears all enemies, debris, droplets and stains. Detached limbs and corpses persist for 18 seconds unless the 72-body budget is reached first. Oldest pieces retire first.

## Inspection and tuning

F3 shows the projected cursor, pale blue sector, cyan target and gold actual blade samples. Compare stance, movement speed, pitch, vertical tip speed, body and combat reference yaw, overflow direction, local sword angle and extension. Cut and Pierce show raw tip components. The last contact reports its type, region, result and effective speed after weighting. A red point and short white line mark contact and normal. Arm shows shoulder-to-hand length as a percentage of anatomical length. Resistance shows the fraction of this tick’s intended pose change withheld. Exit is the remaining blade speed at the end of the tick in m/s. Last loss reports the fraction of energy spent on the most recent contact. Severed counts legs during the continuous stroke and resets at rest, on reversal or release. The corpse count is the number of shell bodies and is included in total debris.

Front volumes are blue, abdomen purple, waist orange and leg hitboxes pink. White probes, gold foot targets, green planted feet, cyan normals and orange recovery rings show gait and impact response. During deflection, cyan lines show the procedural limb target and orange lines show the constrained pose. Each spider row shows the limb mask and count, size and pace multipliers, current speed, attack or traversal state and leg / waist thresholds in m/s. Match numbered spiders to the right panel for relative mass, temperament, behavior and seconds remaining, attack state, support mode, mobility percentage, retreat probability and angular displacement since orbit entry. A cyan ring marks the committed landing point. Gold motion lines are capped at two metres.

The HUD shows Molotov cooldown and player burn time. F3 adds fire zone and burning part counts, player heat, the last heat step in milliseconds, zone lifetimes and orange burn timers. Look for Avoid or Panic in the creature readouts.

Centipede labels show live length, action or head growth percentage, local surface mode and head speed. F3 shows persistent cell IDs and volumes, support normals, knees, steps and claw tips. Red tips are active. The left panel shows the live cell budget and break threshold. A teal flash marks a destroyed cell.

| Inspector node | Tuning |
| --- | --- |
| Player in `main.tscn` | Free Speed, Combat Speed, Acceleration, Overflow Degrees Per Second and Overflow Margin Degrees |
| Player → Sword, Control sector | Half Angle Degrees, Attack Height, Min / Max Extension and Inner / Outer Radius. The default 1.05–2.25 m cursor band maps to the Min / Max Extension control values. The arm solver maps this range to 0.48–0.854 m shoulder-to-hand reach at combat height |
| Sword, Inertia and Guard | Angular and Radial Response, speed caps, Guard Degrees, Descend Speed and Raise Speed. Higher response follows faster. Pitch rates use radians per second |
| Sword, Blade and Impact | Minimum Speed for body hits, Push Speed for legs, Cutting and Piercing Effectiveness, Impact Resistance and Feedback Intensity. Set intensity to zero to hide effects |
| Sword → Impact | Sever Energy Loss 0.50, Push Energy Loss 0.28 and Shell Energy Loss 0.85 set baseline fractions. Impact Recovery sets the forward brake interval in seconds (0.075). Impact Resistance (0.45) governs ongoing pressure |
| Centipedes in `main.tscn` → Spawning | Minimum / Maximum Cells (6–12 including the head), Cell Budget (48 live cells) and preferred Spawn Distance |
| Centipedes → Body | Spacing 0.78 m, Radius 0.36 m, Clearance 0.82 m, Break Speed 12.24 m/s and Regeneration Time 1.5 s |
| Centipedes → Impact response | Cell Mass (1.0) affects displacement, resistance and debris. Spring Stiffness (210) restores the pose and Spring Damping (22) controls oscillation |
| Fire → Molotov | Throw Range 9 m, Cooldown 1.7 s, Radius 2.15 m, Patch Lifetime 5.6 s, Patch Limit 5. The oldest zone retires first |
| Fire → Combustion | Flammability 4, Ignition Threshold 1, Burn Duration 4.8 s. Spread Chance 0.48 and Contact Chance 0.76 are per-second probabilities after heating. Panic Speed 1.34 multiplies available movement |
| Fire → Combustion, structural failure | Heat Damage 1 per burning second. Limb Strength 3.1, Waist Strength 4.2, Cell Strength 3.85. These are separate from sword thresholds |
| Fire → Player | Player Duration 3.2 s, Player Damage 4 and Damage Interval 0.65 s. Damage is applied on heat ticks |
| Fire → Effects | Intensity 1, Light Limit 2 and Scorch Lifetime 19 s. Effect density drops in crowds independently of heat propagation |
| Blood in `main.tscn` | Intensity (0–2) scales droplet count. Set to 0 to disable. Color defaults to light green `#A8F56A` and Player Color to red `#FF3439`. Up to 256 airborne droplets |
| Blood → Bloodstains | Stain Lifetime 38 s, Stain Size 0.16 m and Stain Limit 512 at startup. Oldest marks are recycled first |
| Blood → Prisoner | Player Stain Limit 18 (0 disables), Player Stain Lifetime 15 s and Player Stain Size 0.059 in model space. Both red and green spray can mark skin, cloth and iron. Marks flex with the skeleton and fade away. |
| Blood → Surface traces | Trace Limit 192 at startup across creatures, debris and sword. Set to 0 to disable creature and weapon marks. Drip Chance 0.35 per fresh wound and Blade Traces enabled by default |
| Occupancy in `main.tscn` | Margin 0.065 m between bodies, Lookahead 0.52 s for steering and Correction Speed 4.2 m/s |
| Centipedes → Movement | Speed 5.5 m/s, Speed Variation ±13%, Bend Degrees 38° per cell, Undulation and Gait Cycles Per Meter |
| Centipedes → Ambush | Attack Reach 3.65 m, Attack Speed 14.15 m/s, Windup 0.225 s, Recovery 0.245 s, Cooldown 0.74 s, Damage 14, Circle Chance and Retreat Chance after splitting |
| Centipedes → Close bite | Bite Damage 7, Bite Range 1.36 m, Bite Windup 0.115 s, Bite Recovery 0.18 s and Bite Cooldown 0.46 s |
| Spawner → Variation in `main.tscn` | Min / Max Size (0.85–1.15) and Min / Max Speed (0.85–1.20). Set both ends of each to 1 for reference spiders |
| Spawner → Temperament ranges | Profile Weights gives relative chances for Aggressive, Cautious and Flanker in X/Y/Z order (42/28/30 by default). Set one component to 1 and both others to 0 to isolate a profile. Trait pairs bound the profile-specific random values. Aggression affects interruption, retreat and attack timing. Retreat Chance and Circle Chance govern injury and approach decisions. Persistence shortens recovery after misses. Engagement scales the preferred launch range |
| Spawner → Aftermath | Debris Lifetime in seconds and Debris Limit in rigid bodies |
| Spider in `spider/spider.tscn` | Pace, Clearance, Stride, Step Time, Climb Minimum and Climb Factor |
| Spider → Ground mobility | Crawl, Three Leg, Four Leg and Six Leg fractions set final movement capacity at 19%, 65%, 80% and 95% of individual pace. Five and seven legs interpolate |
| Spider → Temperament | Decision Interval 0.65 s, Stagger Time 0.22 s, Retreat Time 1.15 s, Circle Time 2.25 s, Orbit Degrees 90 and Orbit Radius Fraction 0.83. Retreat varies from about 0.8 to 1.5 s and circling from 1.5 to 3 s. Distance, angular progress and obstacles can end either early |
| Spider → Pounce | Pounce Minimum, Attack Range, Windup Time, Jump Height, Jump Speed, Minimum Flight, Lunge Range, Prediction Time, Intercept Extension, Commitment, Landing Recovery, Bite Interval (0.75 s), Bite Damage (12) and Contact Radius. Higher commitment retains more of the original wind-up aim |
| Spider → Close bite | Light Damage 6, Light Reach 1.13 m scaled by spider size plus player radius, Light Windup 0.15 s, Light Recovery 0.24 s and Light Interval 0.60 s before individual timing adjustments |
| Spider → Limb impacts | Sever Speed, Deflection Distance, Recovery Time, Leg Stiffness, Leg Damping and Joint Compliance. Higher compliance allows more relative length change |
| Spider → Body impacts | Waist Radius (0.215 m before scaling) controls the mesh and capsule. Body Sever Speed controls waist splits only. Base Mass times size squared gives effective mass, clamped to 0.65–1.65 |

Pursuit starts at 3.6 m/s with a 0.105 s step time adjusted for size and pace. Reference pounce values are 4.5 m range, 0.19 s preparation, 11 m/s travel with a 0.12 s minimum flight, 0.25 s recovery and 0.75 s cooldown from landing. A low lunge has 2.65 m base range. Size, timing, engagement preference and lost support modify these values. Prediction is capped at 0.46 s. A lateral interception can add up to 0.60 m to a full leap after preparation.

Impacts spend energy according to the result, effective mass and contact geometry. For example, losing 60% of the energy leaves about 63% of the incoming speed. The remaining time in the same physics tick uses that reduced motion. Holding a distant target limits catch-up speed. New steering progressively releases the brake.

Transverse motion, including the descending strike, uses a default multiplier of 1. Forward piercing ramps up over the distal blade, reaching 1.85 at 90% of blade length. The stronger component determines the hit. A retreating limb reduces effective speed. Default leg contact starts at 0.5 m/s, deflects up to 8 m/s and severs above 8 m/s. The waist must be hit above 12.1 m/s. Light contacts never accumulate toward a split.

Set part defaults and light counts before running. A new enemy can register meshes with the Fire node, connect neighboring parts and provide callbacks for structural failure. The mount passed to register must move from the live actor to the debris body on detachment. The mesh keeps its heat, timer and char through that change.

## Automated checks

```bash
GODOT="$GODOT" bash tests/run.sh
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/display.gd --quit-after 140
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/view.gd --quit-after 80
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/fire_view.gd --quit-after 80
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/pose_view.gd --quit-after 100
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/marks_view.gd --quit-after 120
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/cave_view.gd --quit-after 100
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/hollow_view.gd --quit-after 100
```

The first command runs 49 headless suites with synthetic inputs and fixed routes. The display test checks cursor aiming at six sizes through 3840×2160. Its separate graphical run checks the native framebuffer, F11 during play and pause, and HUD bounds at four window sizes. It saves ``/tmp/bane-display-*.png``. Close combat checks cover bites with one to three legs, melee priority, recovery and blocked attacks. Player marks are checked against the animated elbow, chest and helmet, including fading and recycling. The rig check samples 424 grip poses and compares the rendered blade endpoints to the sweep during movement. Map tests cover C/R cleanup, mixed spawns, player stair ascent and eight original cave routes. The hollow test walks the player through the passage, checks spawns in four locations and runs both species through the opening in both directions and over a 2.1 m shelf. Centipede checks cover F spawning, terrain and gait, repeated splits and same-sweep transfer, cursor hits on a distant tail, independent attacks, reset and a 48-cell mixed encounter. Three additional checks exercise spring propagation, head regrowth and interruption, debris settling and world-space droplets. Bite, stain and occupancy checks cover dodges, attack interruption, wall blocking, mixed crowds, split ownership, surface alignment, fading, recycling and lethal hits. The centipede bite and trace tests include point-blank and regenerated bites, diagonal cuts, debris transfer, pool limits and glancing terrain strikes. Five fire suites exercise throws and wall hits, localized ignition, contact occlusion, char, burn damage and restart, panic, thermal failures and a mixed crowd. The six view scripts require a display. Compare `/tmp/marks-0.png` and `/tmp/marks-1.png` for stains in guard and across the body. They write normal and F3 frames to `/tmp/bane-{false,true}.png` and `/tmp/bane-fire-{false,true}.png`, plus five poses in `/tmp/prisoner-0.png` through `-4.png` and five gameplay frames in `/tmp/cave-0.png` through `-4.png`. The hollow review writes `/tmp/hollow-0.png` through `-4.png` and `/tmp/hollow-map.png`. These checks do not measure subjective mouse feel or sustained graphical frame rate.

## Limits

Bottles collide with terrain. Creatures ignite from exposure to the fire. Heating samples contact every 0.1 s, so a very brief brush can be missed. The irregular footprint checks the struck face and nearby support. Fuel does not flow around corners. Panic uses local steering and can run into another hazard. High fire counts thin the visuals and can cause short frame spikes. Simultaneous structural failures are processed in batches of four.

Centipedes spawn on straight, flat corridors. Their heads record turns and surface transitions. Followers sample the same path at fixed chord distances. Tight turns can briefly accelerate trailing cells. Occupancy checks cover each cell, including nonadjacent links on the same chain. Crowded chains may pause while a route clears. Claws and legs may clip steep corners. Each dead cell shares the spider cleanup limit and uses a convex shell plus two lower-leg capsules.

The surface controller targets static arena geometry. It uses local probes and short detours, so narrow ledges, complex corners or a moving target doubling back can cause hesitation or a repeat climb. There is no ceiling gait or global path planner. Feet can briefly tuck, stretch or clip during abrupt transitions. Body proxies approximate shells and cells. Legs may overlap and sharp turns or recoil can briefly bring bodies into contact. The blade and screen-space effects can visually cross scenery. Terrain rays still block damage. The one-handed solver and compliant living legs use analytical poses. The sweep refines capsule entries within short sampled intervals. Very shallow grazes can be missed. Resistance slows the driven pose and yields to sustained pressure. The player can still walk through a contact. These are gameplay approximations. Retreat and circling use local probes on gentle ground. A crowded launch can be abandoned during preparation. Detached legs use two collision capsules. Flattened convex shell proxies can sit slightly into the ground. Impact position and direction set the initial tumble. Debris collides with terrain only. Stains shrink near ledges. Player droplets use up to ten nearby skin sweeps per tick, so dense bursts can skip marks. The overlay shares the rig and leaves the base materials intact. Creature marks sit on a single low-poly face and may cross a facet edge. Nearby splashes use body proximity and line of sight. Old marks are recycled at the configured limits. Pounces use a sampled ground corridor and avoid steep terrain or walls. The test arena keeps its original visibility. In the cave, a dithered cutaway hides foreground stone around the player and up to seven nearby spider bodies or centipede heads. Tails and very crowded fights can still be partially obscured. The cutaway leaves solid collision intact. Small rubble and hanging spikes are decorative. The prisoner's stride follows speed without individual foot probes, so feet can clip steps and slide during sharp changes of direction.
