---
name: rooms-and-levels
description: Draws rooms and levels as text, teaches one idea in four beats, and lets a bot prove the way. Use when they say "add a level", "next room", "make it longer", "too hard", "too easy", or ask for a map.
---
# Rooms and levels

A room is a picture of signs: read in a pull request, changed in seconds, played to the end by a bot before a person sees it.

Calls are written for a shell in the folder of the game. The room is `ROOM` in `game/data.gd`; 1 sign = 1 tile.

## Do this
1. **One sentence and one new idea:** "over the stakes of the old ferry, up, and back above to the lamp". Idea: stakes. Everything else is known already.
2. **Measure the hero in tiles,** never guess:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump"
node tools/godot/cli.mjs game input "press right"
node tools/godot/cli.mjs game step n=30 show=hero.position
node tools/godot/cli.mjs game input "press jump"
node tools/godot/cli.mjs game until "hero.on_floor" show=hero.position
node tools/godot/cli.mjs game stop
```
   Ours at 24 px a tile: 5.7 up, 11 wide, 16 with a dash at the top. Gaps of a first level: 40 to 60 % of that.
3. **Draw it in gray:** `#` wall, `-` platform to jump through, `^` spikes, `%` wall that breaks, `|` ladder, `P` start, `f` foe (two side by side: two), `G` goal, letters for `SIGNS`. The way first, then its dangers, secrets last.
4. **Four beats for the idea:** alone and safe; once with a small price; mixed with something known; a short chain of all. A calm place after it.
5. **Marks for the bot:** the digits 1 to 9 are the way a player runs. One before each change of height, one at the foot of each climb, two tiles away from edges.
6. **Prove it:** `godot --headless -s tests/test_play.gd`. The line "the bot:" says how long, how much health, and where it stood. `test_rules.gd` plays in a bare room of its own, so no room of yours turns it red.
7. **A second room** is more columns in the same text and one more place for the camera, in `_ready` of `game/room.gd` before `camera.follow(hero)`. It slides over when he goes through:
```
camera.rooms = [Rect2i(0, 0, 1104, 576), Rect2i(1080, 0, 1080, 576)]
```
   Write a test first: every room was visited, the hero is in the picture in every step (41 §4).
8. **Look at each place** where one decides: `game call hero.place "with=[[1150,528]]"`, `game step n=45`, `game shot to=shots/r1.png`. Where does the eye go first? Is that the way?
9. `node tools/godot/cli.mjs studio check`. Only now art: `look-and-light`.

A castle with skills as keys: 38 §4. New rooms in each run: 38 §5. Painted tiles in a scene: the tool `tiles`.

## Good looks like
- The first picture shows where one wants to go; the way there is a loop, not a corridor.
- The bot is there in 15 to 60 seconds, with health left, and used every verb you name in `WAY_NEEDS`.
- After each danger 3 tiles or more to stand on, and nothing deadly in the first 2 tiles of a room.
- He who falls loses seconds, not the level: a hole leads back to a lower way.
- Three words tell the room: "the moon, the low roof, the lamp".

## Traps
- The bot kicks off the same wall for ever: its next mark is higher and behind that wall. A mark at the foot of the climb cured ours.
- It sees no spikes in flat floor, breaks no walls and rides no platforms. Put spikes into pits; for the rest play yourself with `game input`.
- The check wants the goal in the first picture. That is a rule for good rooms, no fault of the test.
- Words over a lamp or the moon can not be read. Give them calm wall.
- A room is as large as `PICTURE` or larger, all lines equally long: the check says which line is not.
- A painted room (`kit/stage`) must grow with the text: `size` in its place, then bake.
- A bot proves that it can be done, not that it is fun or clear. Say so and let a person play.

## Read more
- `handbook read "11 §1"`: teaching without words
- `handbook read "11 §6"`: difficulty in numbers
- `handbook read "11 §5"`: landmarks, fair dangers
- `handbook read "38 §3"`: ask the real hero
