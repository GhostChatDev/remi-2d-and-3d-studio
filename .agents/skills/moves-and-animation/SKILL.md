---
name: moves-and-animation
description: Makes a new move from key poses, or mends a stiff or sliding one, and proves it on film. Use when they say "add an attack", "better animation", "the run looks wrong", "it feels floaty or stiff".
---
# Moves and animation

A move is a few strong poses and step numbers. The kit fills in the rest; you judge the film, never the code.

Calls are written for a shell in the folder of the game. It has 28 moves already; new ones stand in `own_moves` in `game/hero_body.gd`. A name of the library there replaces that move. For a foe: `game/foe_body.gd`.

## Do this
1. **Something is there? Film it now,** before you touch it: `node tools/godot/cli.mjs look move <move>`. All names: `look moves`.
2. **Say the move in one sentence** out of who he is: "she scoops low from far behind, as one takes a boat off the bank". Then its weight and steps: light 3 / 4 / 12, heavy 6 to 9 / 5 / 18 (startup / active / recovery).
3. **Write five poses,** in `own_moves` of `BODY`. Feet at 0, 0; x forward, y DOWN; hip in leg lengths, hands in arm lengths. The guide on top of `kit/draw/drw_moves.gd` has all words.
```
"scoop": {"phases": {"startup": 9, "active": 5, "recovery": 18}, "keys": [
	[-1, "ready"],
	[4, {<wind-up: against the way of the blow>}, {"ease": "out", "hold": 3}],
	[8, {<hips there already, blade far behind>}, "in"],
	[9, {<CONTACT: one long line from back foot to tip>}, {"ease": "linear", "hold": 3}],
	[14, {<through, further than you think>}, {"ease": "out", "hold": 5}],
	[31, "ready", "out"]]}
```
4. **Look in seconds:** `godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd look=shots/scoop.png clips=<move>`. Wind-up, contact and end must be told apart as black shapes.
5. **Give it a rule:** a line in `MOVES`, `game/data.gd`, with the same three numbers, `"clip"`, `"box"`, `"weight"`; then its name in `chain`, `air_chain` or `specials`.
6. **Bake (1 to 3 minutes, in the background), import, film.** The bake is done when "DRAW: ... pictures" stands there; an old sheet makes `look move` red:
```
godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd out=art/hero
godot --headless --import
node tools/godot/cli.mjs look move <move>
```
   A blow with a press of its own: `look move <move> do="hold attack for 70"`.
7. **Open `film.png` and tell it step by step.** Then read `faults` in `facts.json`. Mend ONE thing, bake, film again: `pair.png` has the last film above this one, `first.png` the very first.
8. `node tools/godot/cli.mjs test run words=rules`, and `studio check` before the commit.

Another way in: a drawn sheet from outside becomes `SpriteFrames` with `resource frames`. Bodies in 3D: 95 moves on the shelf, `godot --headless -s tools/studio.gd -- shelf moves`.

## Good looks like
- Wind-up reached in the first half of the startup, held, and against the way of the blow.
- The step before HIT does not show the hit yet. In the step of the HIT the hand has gone 0.4 body heights or more.
- The contact stands 2 or 3 steps, and through the whole FREEZE.
- A foot that stands stays on its place; hair and cloth come late and settle last.
- The end is held 4 or 5 steps, then home slowly.

## Traps
- `feet_slide` in a blow: `lunge` (px a step) pushes him while his feet stand still in the pose. Make it smaller, and put `foot_n` back by the way he goes. 5 to 3 px cured ours.
- Many pictures do not help a weak pose. Mend the pose first.
- `blade` counts on: 170 and -190 are the same place, the number says which way round it goes.
- Keep the steps in `own_moves` and in `MOVES` the same: else the pictures are stretched over the steps of the rule, and your holds with them.
- "Does not fit on its paper" from the bake is a fault: a weapon is cut off.
- "stiff" at the end of a move is a hint, no order. "No faults" does not mean beautiful. Let a person see it at full speed: `look move <move> clip=true`.

## Read more
- `handbook read "41 §9"`: what to look for in a film
- `handbook read "04 §6"`: the principles, for sprites
- `handbook read "19 §5"`: wind-up and smear
- `handbook read "28 §3"`: no sliding feet, in 3D
