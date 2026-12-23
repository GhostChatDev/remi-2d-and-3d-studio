---
name: menus-and-saves
description: Makes title, pause, settings, health on the screen, own keys and a save that survives a crash. Use when somebody says "add a menu", "save the progress", "change the controls", "the text is too small".
---
# Menus and saves

The player reads everything at a glance, sets what his hands and eyes need, and finds it all again tomorrow.

Calls are written for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs game start saves=keep` is the tool `game` with `op=start saves=keep`.

## Do this
1. **Write down what is kept:** progress (best time, rooms, things) in one file, settings (volume, keys) in another. Nothing that the game can work out again.
2. **Test the file before the menu,** `tests/test_<save>.gd`, with a path of its own (`static var file` in the class, the test sets another). Written and read; the file cut in the middle gives the copy; both broken give a new start. All three without any error in the log.
3. **The save,** `game/<save>.gd`, as in 08 §9: write `<file>.tmp`, rename the old one to `<file>.bak`, rename the new one to its place, put a `version` in. Read with an own reader:
```
var json := JSON.new()
if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
```
   Take each known key with a start value, numbers through `int()`: a save of last month must still open. Save at the goal and at every checkpoint, not in every step.
4. **The menu.** The starter has one in `game/main.gd`: a word in `menu` (new ones at the end), its start value in `settings`, its branch in `_menu`, what it does in `_apply`, its text in `menu_word`. A game without: `ActMenu` (kit `action`) brings pause, volumes and less motion, and remembers them. Buttons for the mouse: 12 §4. A duel needs: title, choice of fighters, pause with the list of moves, once more.
5. **Own keys.** Take the next `InputEventKey` in `_input`, keep its `physical_keycode`, exchange it in `InputMap`. Escape cancels. One key for each action always stays (space jumps), so nobody locks himself out. Every hint on the screen reads the key of today, also the "Z, SPACE OR A" on our title (`game/hud.gd`).
6. **What is shown while playing** stands in corners, `_draw` in `game/hud.gd`: only what he must know in this second. In a duel: two bars and rounds won at the top, the clock between them, big words over the legs.
7. **Close the game and open it again,** as a player does, in two window sizes:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump,tap game_pause at 10,tap down at 20,tap down at 30,tap left at 40"
node tools/godot/cli.mjs game shot to=shots/pause.png
node tools/godot/cli.mjs game stop
node tools/godot/cli.mjs game start saves=keep size=1280x800
node tools/godot/cli.mjs game shot to=shots/title.png
```
   Look at both pictures: is a word cut off, does one lie on another, is SOUND 7 still there? Then `test run`.

## Good looks like
- Keyboard alone, controller alone: every word can be reached, and one is always marked.
- A change is heard or seen at once. No "apply".
- Letters at least 24 px tall on a screen of 1080 lines. In the starter: `_big` with 2.0 or more (40 px); size 1 is 20 px and only for hints.
- After "LESS MOTION: ON" nothing shakes. After a lost fight he plays again within a second.
- A save cut in half costs one run, never the game.

## Traps
- `JSON.parse_string` calls a broken file an engine error, and the test is red although you caught it.
- A start value that is `const` is read only. Give back `EMPTY.duplicate()`, or the first goal stops the game.
- `tests/test_play.gd` wins the game: with your save its bot writes into the save of the person. Give it a file of its own too.
- `game start` begins with an empty `user://`. Only `saves=keep` shows that something was remembered.
- `ActText` has capitals and digits only: é, ü, ñ vanish without a word. `SprFont.draw` has them.
- Colour alone says nothing to some players: add a sign, a shape or a word.

## Read more
- `handbook read "08 §9"`: save files
- `handbook read "12 §6"`: menus every game needs
- `handbook read "12 §7"`: each setting and how it works
- `handbook read "15 §2"`: hold or toggle
