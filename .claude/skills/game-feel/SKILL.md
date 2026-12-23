---
name: game-feel
description: Makes running, jumping, hitting and the camera feel right, by numbers and films. Use when somebody says "it feels floaty", "stiff", "make him heavier", "hits have no punch", "the camera is annoying".
---
# Game feel

A hero whose weight a player feels in the thumbs, before any new picture is drawn.

Calls are written for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs look move combo` is the tool `look` with `op=move move=combo`. In 3D the order is the same.

## Do this
1. **Ask for the wish in one word** (heavy, nimble, floaty) and one moment in which it is missing. Know where you stand:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game eval "GameData.feel().in_bodies()"
```
   In body heights: run a second (heavy 3 to 4, nimble 5 and more), jump, reach, dash.
2. **Film it before you touch it:** `node tools/godot/cli.mjs look move start,run_jump,combo`. From now on `first.png` shows this one above the newest.
3. **Write the wish as a test,** see it red: `tests/test_<wish>.gd`, `extends TestKit`, in it `check(GameData.feel().in_bodies().run < 4.0, "runs like someone heavy")`.
4. **Run and jump,** in `HERO` of `game/data.gd`; every name of `kit/action/act_feel.gd` may stand there.
   - Heavier: `run_speed` down, `run_steps` 7, `stop_steps` 6, `fall_ratio` 1.9, `hard_rest` 4.
   - Nimbler: `run_steps` 3 to 4, `air_steps` down, `jump_cut` 0.35.
   - Too floaty: `apex_part` towards 1, `rise_steps` down, `fall_ratio` up.
   - Presses get lost: `coyote` and `buffer`, 6 each.
5. **Blows,** in `MOVES`. Copy the whole line of the preset (`_pixel480` in `kit/action/act_feel.gd`) and change it:
   - `weight`: "light", "mid", "heavy", "finisher". Freeze, shake, spark and sound follow from it; the last blow of a chain is the heaviest.
   - `startup` is the wind-up: 3 is quick, 7 has weight, 11 is a hammer. Move `cancel` and `cancel_hit` along.
   - A changed `startup` stretches the picture: more than 2 steps, and the move needs new poses (`moves-and-animation`).
   - **A blow that is held and let go:** `gather` in `HERO`: `wait` steps until he winds up, `full` until it is ready, `move`, and `early` for half a gathering. Ours is `crush`. `final` (down + X) costs nothing: take it away, or nobody holds.
   - A game of duels, not crowds: `ActWeight.crowd = false` in `_init` of `game/hero.gd`. The world stops 8 to 16 steps.
6. **Camera:** `look_ahead` in `HERO`, 0.15 to 0.25 of the picture's width. Look what he sees of his way:
```
node tools/godot/cli.mjs game input "tap jump"
node tools/godot/cli.mjs game step n=60 do="hold right"
node tools/godot/cli.mjs game shot to=shots/ahead.png
```
7. **Film the same moves again:** `pair.png` has the last film above this one. One thing at a time.
8. **Can the room still be won?** `node tools/godot/cli.mjs test run words=play`: a bot walks it with the new legs. Then `test run`, commit.

## Good looks like
- Measured: he rises `jump_height` px, and is at full speed after `run_steps` steps.
- In `film.png` two or three pictures of wind-up stand before HIT, and the blade lies on a foe already bent.
- FREEZE grows along the chain: light 2, mid 4, heavy 6 steps, a finisher 8 and more.
- Running, he stands in the back third of `shots/ahead.png`.

## Traps
- A line in `MOVES` with the name of an old blow takes its place whole. `{"name": "cut_1", "weight": "heavy"}` has lost box and lunge and hits nobody.
- `run_steps` 9 made `feet_slide`: the picture of the first step is only 6 steps long. Up to 7 was clean.
- More damage is not more punch: that is weight, wind-up and the pose in the freeze.
- Shake for everything hides everything. `FxFeel.off("ghost")` and its like switch one layer off.
- `jump` in the faults of `run_jump` is known: he lands running.
- A higher jump or a faster run breaks rooms: step 8 after each change.
- You saw pictures. Whether it feels good only a thumb knows: let the person play, and ask for one sentence.

## Read more
- `handbook read "36 §1"`: four heroes in numbers
- `handbook read "36 §3"`: how long the world stops
- `handbook read "04 §2"`: the jump, also without our kit
- `handbook read "36 §6"`: camera and size of the picture
