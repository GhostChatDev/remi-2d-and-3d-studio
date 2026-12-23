---
name: play-and-look
description: Plays the running game with real buttons, takes pictures and films, runs the tests, so you know instead of hope. Use when asked "does it work", "test it", "show me", and after every change of code.
---
# Play and look

One small change at a time, proven three ways: the code can be read, the game does it when you play, the picture looks right.

Calls are written for a shell in the folder of the game. In an app with tools `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`; the other words are its keys.

## Do this
1. **Know before you write.** An outline instead of the whole file, and the manual of this Godot instead of your memory:
```
node tools/godot/cli.mjs script outline game/main.gd
node tools/godot/cli.mjs docs member CharacterBody2D.move_and_slide
```
2. **Write the test that fails today:** `tests/test_<rule>.gd`, `extends TestKit`, in it `check(high >= 160, "he jumps %d px" % high)`. See it red: `node tools/godot/cli.mjs test run words=<rule>`.
3. **Something that moves? Film it now,** before the change: `node tools/godot/cli.mjs look move combo`. All names: `look moves`.
4. **Change one thing,** then `node tools/godot/cli.mjs script check`: every error of the whole game in about 5 seconds. Red comes first, before you play.
5. **Play it.** Nothing moves between two calls, so think as long as you like; 60 steps are a second.
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump"          # off the title of our starter
node tools/godot/cli.mjs game until "hero.position.x > 390" do="hold right,tap jump at 40" show=hero.position,hero.hp
node tools/godot/cli.mjs game strip do="release right,tap attack at 1,tap attack at 13" count=8 every=4 to=shots/cut.png
node tools/godot/cli.mjs game errors
```
6. **Look.** Open the picture and say in words what is there: who, where, what is cut off, what nobody can read. Only then say that it is good. Film the move again: `pair.png` in `look_film/combo` has before above after; mend what `faults` in `facts.json` says, one thing, film again.
7. **Keep it.** `game record tests/played/<name>.json` and later `game replay` with the same file tell whether a change of the rules sends the hero another way. Then `game stop`.
8. **All tests** with `test run`; before a commit `studio check` (1 to 3 minutes; `studio check tests/` runs only your own).

The same failure twice? No third version of the same idea. Get facts: `game errors`, `game get hero`, a `game strip` around the moment. Then `fix-errors`.

## Good looks like
- `script check` says "No errors". Warnings of `game/` are worth a look, those of `kit/` are not yours.
- `until` answers "True after 52 steps". "Not true in 600 steps" is red: look where he stands.
- In `film.png` you see the wind-up, the hit, and the hit pose standing still while the world stops.
- `CHECK: PASS`, with at least as many tests as before.
- Your report has a picture, the numbers, and one line on what you did not check.

## Traps
- `around=hero` cuts a square around his feet, so the head is missing. Leave it out for jumps and tall bodies.
- Three foes are three names: `foe#1`, `foe#2`. A bare `foe` is refused.
- A button that is still held gives no new press: `release right`, or `hold jump for 20`, before the next one.
- `set` and `eval` change only the running game. A changed file needs a new `game start`.
- A strip of 8 pictures hides a flaw of one step. Motion is judged from `look move`, step by step.
- A green bot says the goal can be reached, not that it is fun. You hear nothing: say so, and ask the person to play.

## Read more
- `handbook read "44 §2"`: which tool for which moment
- `handbook read "41 §3"`: a bot that plays to the end
- `handbook read "41 §9"`: judge a move from its film
- `handbook read "44 §5"`: what not to believe
