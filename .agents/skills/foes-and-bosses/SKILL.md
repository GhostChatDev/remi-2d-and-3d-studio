---
name: foes-and-bosses
description: Makes enemies that warn before they hit, a second and third kind, and a boss with phases. Use when somebody says "add an enemy", "make a boss", "the foes are boring", "unfair" or "too easy".
---
# Foes and bosses

Each foe asks the player one clear question, says it in time, and is open afterwards.

Calls are written for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`. In 3D the same warnings hold; the walking: 34 §6.

## Do this
1. **Say the question of the new foe in one sentence.** "He throws over your head: come closer." Kinds: walker, shooter, flyer, charger, shield, jumper (`KINDS` in `kit/action/act_foe.gd`).
2. **Test first,** `tests/test_<foe>.gd`: `check(ActBoss.problems(<table>).is_empty(), "the boss can be read")`, then that he stands in `"warn"` for at least 30 steps before `"attack"`, and that he can be beaten.
3. **Second kind, as a gray box.** Data in `game/data.gd`, one free letter in `ROOM`, and in `_init` of `game/room.gd` beside the loop that fills `foes`:
```
for place: Vector2 in map.spawns.get("s", []):
	var foe := ActFoe.make("shooter", {"hp": 10, "pattern": {"type": "lob", "warn": 32, "steps": 50, "recover": 50}}).scaled(GameData.feel().tall())
	foe.position = place
	SndLayers.listen(foe, {"as": "foe"})
	foes.append(foe)
```
   `foes` there, and the two types in `tests/bot.gd`, become `ActFoe` instead of `GameFoe`.
4. **The boss is a table** in `game/data.gd`:
```
{"hp": 80, "size": Vector2i(20, 40), "damage": 2, "speed": 0.7, "stay": 40, "touch": false,
"patterns": {"oar": {"type": "strike", "warn": 34, "recover": 46, "box": Rect2i(0, -36, 42, 36), "weight": "heavy"},
	"tide": {"type": "wave", "warn": 40, "recover": 44}, "tow": {"type": "charge", "warn": 44, "dizzy": 80}},
"phases": [{"from": 1.0, "order": ["oar", "oar", "tide"], "rest": 44}, {"from": 0.5, "pick": ["oar", "tow", "tide"], "rest": 28}]}
```
   Names and patterns are yours; 14 types stand on top of `kit/action/act_pattern.gd`. Into the room like step 3, with `ActBoss.from(<table>)`; `boss.start()` when the hero stands on his floor; `reached()` waits until he is gone.
5. **See the warning,** then count what the hero could do in it:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump"
node tools/godot/cli.mjs game eval "scene.room.hero.place(scene.room.boss.position - Vector2(150, 0))"
node tools/godot/cli.mjs game until "scene.room.boss.st == 'warn'"
node tools/godot/cli.mjs game strip count=8 every=8 to=shots/boss.png
```
6. **Now a body.** Copy `game/foe_body.gd`, change `ramps`, `bones` and shapes (for a brother of the first: only those two), bake it (`hero-by-code`), then `SprSkin.wear(foe, SprSheet.open("res://art/<foe>"))`. A pattern may name its picture: `"clip": "hook"`. Beaten he flies apart into what he is drawn of: `FxPieces.shatter`, two lines in `game/foe.gd`, for each new foe too.
7. `test run`: the bot must win with health left.

## Good looks like
- Small foes warn 20 to 34 steps, bosses 30 to 60; after a blow they stand open for 30 or more.
- The black shape of the warning is not the shape of standing.
- First phase `order`, so he can be learned. At the change 70 steps of peace, all shots gone.
- The bot wins with 2 of 12 health or more. Less is too hard.
- A person who loses says "my fault".

## Traps
- `KINDS` and patterns are px of a hero of 26. Without `.scaled(...)` he is a dwarf beside yours. `FOE` in `game/data.gd` alone is in px of the picture.
- A sleeping boss answers every blow with "miss": somebody forgot `start()`.
- Nobody limits how many strike at once: give two foes on both sides different `rest`.
- His head flies off at every hit? In `foe_body.gd` the parts of the head have `fly`. Take it out, and he keeps it.
- His blow throws the hero off a ledge: no pit in a boss room.
- More health is no better boss, only a longer one. Change `warn`, `rest` or the order.

## Read more
- `handbook read "36 §4"`: the six kinds
- `handbook read "36 §5"`: bosses as data
- `handbook read "34 §5"`: fairness in steps
- `handbook read "37 part A"`: bosses that come apart
