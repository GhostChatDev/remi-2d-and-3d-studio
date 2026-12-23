---
name: three-d
description: Starts a small 3D game of your own with a person who runs and jumps, a camera on an arm, gray boxes in metres and light. Use when they say "3D game", "third person", "low poly", "a world to walk in" or "add 3D models".
---
# Start a 3D game

One gray room in metres, somebody you like running through it, light that says what time it is.

Step 2 is for a shell in the studio folder, all others for one in the folder of the game; `<studio>` stands in its `AGENTS.md`. In an app with tools `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`.

## Do this
1. **One place, one person, one wish** from the person's idea: "the last warm night, the porter closes the windows of the glass house". Small adventure, walking story or puzzle rooms first (29 §1).
2. **An empty game** beside the studio (`,action` too for a sword), then go on in its folder:
```
godot --headless -s tools/studio.gd -- new empty ../my-3d "My 3D" kits=rig,sound
```
3. **Legs and camera are there:** copy `player.gd`, `camera_rig.gd`, `input_setup.gd` from `<studio>/proof/relay-yard/scripts/` to `game/` and give `YardPlayer` a name of your own. 5 m/s, a jump of 1.2 m, an arm of 3 m. `InputSetup.setup()` first in `_ready()`.
4. **Gray boxes by code,** 1 unit = 1 m, as `_add_box` in `proof/relay-yard/scripts/yard.gd`: a room of 16 x 16 m, a cube of 1 m to compare, doors 1.4 x 2.4 m. World on layer 1, player on 2.
5. **The rules as a test,** `tests/test_<room>.gd`, `extends TestKit`: 5 m in 60 steps, the jump, no wall lets him through, the camera is never outside while `look()` turns it once around.
6. **A body.** Own: `RigBody3.build(look)`, looks as in `kit/rig/rig_looks.gd`; it hangs 0.9 m under the middle of the capsule. Each step `pose("run", "loop", part)`; `part` grows by metres walked / `RigClips.stride("run")`: no sliding feet. Or from the shelf, free also for selling: `godot --headless -s tools/studio.gd -- shelf`, then `-- add knight`; the answer shows the lines to use.
7. **Light in this order:** sky, ambient (cool against a warm sun), sun from the side, thin fog, then few lamps that mean something (27 §1 has the numbers).
8. **Play and LOOK:**
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game strip do="hold move_forward for 100,tap jump at 60" count=12 every=6 to=shots/run.png
```
   Then stand in a corner, `hold look_left for 60`, `game shot`.
9. **Next:** the wish itself, then a style (25 §3), sound and menus. The person plays before you dress more rooms.

## Good looks like
- 5.0 m in one second, 1.2 m high, measured by the test.
- In all 12 pictures you see the hero, his shadow and where he can go.
- The brightest, warmest spot is where to go.
- Two feet, no sliding: one round of the run is as long as the way he made.
- Under 150 draw calls (`game perf`) in the first room.

## Traps
- In a corner the arm is 0.2 m long and you look out of his neck. Say `rig.body = <what one sees of him>`: it is hidden while the arm is under 0.9 m. A light he carries must hang elsewhere.
- A lamp of energy 2 half a metre from a light wall burns it white. Darker walls first, then weaker lamps.
- After `kit_add` and `add`: `godot --headless --import`, or new classes are unknown.
- A drawn body and a shelf body side by side look like two games. Choose one kind.
- Milliseconds of the picture mean nothing without a graphics card. Say "not measured on a phone".
- Real-looking 3D is where a small team loses. Choose one simple style and keep it.

## Read more
- `handbook read "21 §3"`: gravity and the jump
- `handbook read "29 §2"`: how big is everything
- `handbook read "27 §1"`: light, step by step
- `handbook read "28 §3"`: feet that do not slide
