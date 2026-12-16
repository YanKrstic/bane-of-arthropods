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
| WASD | Move relative to the screen, including while attacking |
| Mouse | Face the point under the cursor at foot height |
| Hold left mouse | Lock facing and aim with the visible cursor |
| Move around the player | Change blade angle within the forward arc |
| Move closer / farther along that direction | Retract / extend the arm |
| Release | Stop damage, restore cursor aiming and ease back to ready |
| G | Request a spider near the preferred seven-metre radius |
| F3 | Toggle the live inspection overlay |
| R | Reload the arena at any time, including after death |

While held, the pointer projects onto a horizontal plane at sword height. Its position relative to the player controls both angle and reach, including while walking. Combine them or reverse at any time. Slashes and thrusts emerge from the actual blade path. Pressing, releasing and walking with the sword at rest deal no damage. Separate from a part before striking it again.

Use F3 to see the input sector. Inside the inner arc the wrist is retracted. Beyond the outer arc it is extended. At the centre the sword keeps its last direction. Behind the player it eases toward the nearest side of the forward arc and remembers the previous side near the rear centreline. Rearward cursor movement cannot cause hits.

## Experiments

- **Reach and damage.** Spawn one spider. Face it, hold, move inward, then push outward quickly along the same line. Try a slow arc through an outer knee and watch it bend back and recover. Repeat faster to sever it. Each part crossed can take a hit. A torso kill removes the spider. Detached legs tumble for three seconds.
- **Adaptation.** Back away after severing legs. Look for slower movement, leaning and regrouped steps. By default the spider needs five legs and some support on both sides to climb. With fewer than three legs it collapses and cannot bite. Disabled spiders still count toward the cap until killed or reset.
- **Terrain.** From the origin hold W+D for the stairs up the platform. Two slopes flank them. S+A leads to uneven tiles. W+A leads to the orange L wall and S+D to the straight block. Lure a spider across a wall and watch it turn onto the face, round the rim and descend. The floor grid uses two-metre intervals.
- **Crowds and reset.** Tap G repeatedly. Spawn attempts check the terrain, player and other spiders. If the ring is crowded, nearby radii are tried. Requests fail safely if no site is available or the cap of 12 is reached. Stand still to test bites, death and R.

## Inspection and tuning

- F3 shows the projected cursor as a white ring, the input sector in pale blue, the target sword in cyan and actual blade samples in gold. Read target and actual yaw and extension, fastest blade endpoint speed and last effective impact speed separately.
- White probes, gold foot targets, green planted feet, cyan normals, pink joints and capsule outlines show the gait. Orange marks knee displacement and a ring fills during recovery. Each row lists intact legs, speed, traversal state and the severing threshold. A dash marks a missing leg.
- In `main.tscn`, select Player → Sword for sector limits, wrist travel, independent angular and radial response rates, speed limits and push sensitivity. Lower response rates add weight. Default cursor radii are 0.65–2.65 m with a 78° limit on either side.
- In `spider/spider.tscn`, tune Sever Speed, Deflection Distance and Recovery Time. Effective speed uses the blade's sideways motion or forward tip motion at contact. A retreating limb reduces it. At default settings, below 0.5 m/s the limb ignores contact, up to 8 m/s it deflects, and above 8 m/s it severs. Repeated pushes do not accumulate. A broad fast cut can strike several legs. A straight thrust from rest is better suited to body hits and pushing limbs.

## Automated checks

```bash
GODOT="$GODOT" bash tests/run.sh
"$GODOT" --audio-driver Dummy --fixed-fps 60 --script tests/view.gd --quit-after 80
```

The first command runs nine headless suites with synthetic inputs and fixed routes. The optional second command needs a display and writes two Vulkan frames to `/tmp/bane-false.png` and `/tmp/bane-true.png`. These checks do not measure subjective mouse feel or sustained graphical frame rate.

## Limits

The surface controller targets static arena geometry. It uses local probes and short detours, so narrow ledges, complex corners or a moving target doubling back can cause hesitation or a repeat climb. There is no ceiling gait or global path planner. Feet can briefly tuck, stretch or clip during abrupt transitions. Spiders use soft separation and can overlap in crowds. The blade can visually pass through scenery, while terrain rays block damage. Hit volumes are mathematical capsules and debris uses a small collision sphere. The camera has no automatic occluder fading.
