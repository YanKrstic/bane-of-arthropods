# Bane of Arthropods

A small 3D combat and creature locomotion lab. Steer a sword through an articulated spider's legs, then watch how its gait and route change. The arena starts empty so you can practice the controls before pressing **G**.

## Run on Linux

Use **Godot 4.6.1 standard** (GDScript, Forward+, Jolt), the tested version. No plugins, asset downloads or build step are required. Import `project.godot` in the editor and press F5, or run from the project root with the installed binary.

```bash
export GODOT=../../Godot_v4.6.1-stable_linux.x86_64
"$GODOT" --path .
```

If installed on PATH, use `export GODOT=godot`. The arena and models are assembled at runtime, so the editor viewport initially looks empty.

## Controls

| Input | Effect |
| --- | --- |
| WASD | Move relative to the screen at 5.6 m/s in free movement or 4.5 m/s in combat |
| Mouse | Face the cursor with the blade raised in free movement |
| Press left mouse | Bring the sword down toward the visible cursor with a live damaging sweep |
| Hold and move around the player | Steer the blade. Keep dragging past the arc to turn the body |
| Hold and move inward / outward | Retract or thrust along your current aim |
| Release | Disable damage immediately, raise the sword and resume cursor facing |
| G | Request a spider near the preferred seven-metre radius |
| F3 | Toggle the live inspection overlay |
| R | Reload the arena at any time, including after death |

The cursor stays visible. During combat its position on the plane at sword height sets angle and extension independently. Change aim during the descent, combine directions, or reverse mid-swing. Hits come from actual blade travel. The guard, the return movement and a stationary blade are harmless.

Inside the ±78° arc, only the sword turns. At the edge, continued outward dragging rotates the body just enough to follow, subject to a speed limit. Stop or reverse and the body keeps its new facing. A quick flick followed by a stationary cursor can leave the sword against the limit. Continue dragging to turn further. Moving radially past full extension has no steering effect.

## Experiments

- **Opening strike.** Spawn one spider and let it approach. Press and hold as it enters reach. Change aim during the descent and watch the tip sweep in F3. Release near the spider to check that raising causes no hits.
- **Piercing.** With the sword level, move inward to the inner arc and then quickly out to the outer arc on the same ray. Try to meet the spider near the tip during extension. A pure pullback is harmless. Withdraw clear of the part before striking it again.
- **Local damage.** Move slowly across an outer knee to see deflection and recovery. Repeat faster to sever the leg. Aim a fast cut across the orange bridge behind the head for a body split. The front and abdomen share health and take at most one health hit per continuous contact. The abdomen takes 15% extra damage before the damage cap. A split instantly kills the spider and throws both shells apart.
- **Feedback.** Look for a short trail on fast swings, amber sparks and brief resistance on pushes, cyan rings on piercing contacts, red on severing and pink on body splits.
- **Adaptation.** Back away after severing legs. Look for slower movement, leaning and regrouped steps. By default the spider needs five legs and some support on both sides to climb. With fewer than three legs it collapses and cannot bite. Disabled spiders still count toward the cap until killed or reset.
- **Terrain.** From the origin hold W+D for the stairs up the platform. Two slopes flank them. S+A leads to uneven tiles. W+A leads to the orange L wall and S+D to the straight block. Lure a spider across a wall and watch it turn onto the face, round the rim and descend. The floor grid uses two-metre intervals.
- **Crowds and reset.** Tap G repeatedly. Spawn attempts check the terrain, player and other spiders. If the ring is crowded, nearby radii are tried. Requests fail safely if no site is available or the cap of 12 is reached. Stand still to test bites, death and R.

## Inspection and tuning

F3 shows the projected cursor, pale blue sector, cyan target and gold actual blade samples. Compare stance, movement speed, pitch, vertical tip speed, body and combat reference yaw, overflow direction, local sword angle and extension. Cut and Pierce show raw tip components. The last contact reports its type, region, result and effective speed after weighting.

Front volumes are blue, abdomen purple, waist orange and leg hitboxes pink. White probes, gold foot targets, green planted feet, cyan normals and orange recovery rings show gait and impact response. Each spider row ends with the leg and waist thresholds in m/s.

| Inspector node | Tuning |
| --- | --- |
| Player in `main.tscn` | Free Speed, Combat Speed, Acceleration, Overflow Degrees Per Second and Overflow Margin Degrees |
| Player → Sword, Control sector | Half Angle Degrees, Attack Height, Min / Max Extension and Inner / Outer Radius. The default 1.05–2.25 m cursor band maps linearly to 0.34–0.78 m extension |
| Sword, Inertia and Guard | Angular and Radial Response, speed caps, Guard Degrees, Descend Speed and Raise Speed. Higher response follows faster. Pitch rates use radians per second |
| Sword, Blade and Impact | Minimum Speed for body hits, Push Speed for legs, Cutting and Piercing Effectiveness, Impact Resistance and Feedback Intensity. Set intensity to zero to hide effects |
| Spider in `spider/spider.tscn` | Sever Speed, Body Sever Speed, Body Damage Scale, Durability, Deflection Distance and Recovery Time |

Transverse motion, including the descending strike, uses a default multiplier of 1. Forward piercing ramps up over the distal blade, reaching 1.85 at 90% of blade length. The stronger component determines the hit. A retreating limb reduces effective speed. Default leg contact starts at 0.5 m/s, deflects up to 8 m/s and severs above 8 m/s. The waist must be hit above 14 m/s. Light contacts never accumulate toward a split.

## Automated checks

```bash
GODOT="$GODOT" bash tests/run.sh
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/view.gd --quit-after 80
```

The first command runs eleven headless suites with synthetic inputs and fixed routes. The optional second command needs a display and writes two Vulkan frames to `/tmp/bane-false.png` and `/tmp/bane-true.png`. These checks do not measure subjective mouse feel or sustained graphical frame rate.

## Limits

The surface controller targets static arena geometry. It uses local probes and short detours, so narrow ledges, complex corners or a moving target doubling back can cause hesitation or a repeat climb. There is no ceiling gait or global path planner. Feet can briefly tuck, stretch or clip during abrupt transitions. Spiders use soft separation and can overlap in crowds. The blade and screen-space effects can visually cross scenery. Terrain rays still block damage. The split uses two temporary shell bodies and removes remaining legs. Hit volumes are mathematical capsules and debris uses a small collision sphere. The camera has no automatic occluder fading.
