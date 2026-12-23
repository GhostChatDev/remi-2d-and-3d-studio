---
name: fix-errors
description: Finds and mends what is broken, from red text and crashes to a slow or frozen game. Use when somebody says "it crashes", "there is an error", "it lags", "the hero is gone".
---
# Fix errors

See it break, write it down so that it breaks again on command, mend the cause, and prove both.

Calls are written for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs game errors` is the tool `game` with `op=errors`.

## Do this
1. **Does the code read?** `node tools/godot/cli.mjs script check warnings=false`. One missing sign gave 21 errors in five files. All that begin with "Could not" are echoes; the file they name holds the real one, a plain sentence like `Unexpected "Indent"`.
2. **See it happen,** with the hands of the person who told you:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump, hold right for 90 at 10"
node tools/godot/cli.mjs game errors
node tools/godot/cli.mjs game record file=tests/played/<bug>.json
```
   `errors` names file and line. Can you not make it happen? Say so and ask for the file `godot.log` of his machine, in `logs` under the folder that `OS.get_user_data_dir()` names. Do not mend by guess.
3. **Why is it so at this line?** Look at the values there: `game get "scene.room.hero.st"`, `game tree match=foe`, `game eval`. The line that breaks is often not the line that is wrong. What the words mean:
   - "previously freed": it was removed, and somebody still holds it. Ask `is_instance_valid` first.
   - "in base 'Nil'", "of type 'Nil'": the thing was never found or not made yet. Look one line up.
   - "flushing queries": shapes changed inside a hit signal. `set_deferred`.
   - "Could not find base class": Godot was started by hand in a fresh copy. `godot --headless --import` once.
   - "kit/action was changed": `git diff kit/action`, take it back, write the rule in `game/`.
4. **A red test for it** in `tests/test_<bug>.gd`, one check for each bug. Red with the same words as in step 2, or it tests something else.
5. **Mend one thing,** the cause, in `game/`. Never in `kit/` or `addons/`, and never the test.
6. **Prove it:** `game replay file=tests/played/<bug>.json`, then `game errors`, then `test run`, at last `studio check`. A replay that says things stand elsewhere is right only when the mending was to move them.

**Slow:** `node tools/godot/cli.mjs game perf n=300`, twice, where it is slow. `_physics_process` near 16 ms: look for loops over everything in each step. More nodes the second time: something is made and never freed, and `game tree match=<class>` shows what. "picture" counts only on a machine with a graphics card. 3D: the order to look in is 30 §3.

**It stands still:** `game step` stops an endless loop after 20 seconds and names its line.

## Good looks like
- Test red before, green after, and red again if you take the mending out.
- You can say the cause in one sentence without the word "somehow".
- A step under 5 ms on average on your machine, the number of nodes steady over 600 steps.

## Traps
- An error ends its function, so the lines below never ran. The next bug shows only after the first is mended: play it again, measure again.
- `godot` ends with exit code 0 although the main script did not load. Read the words, not the number.
- A figure without its sheet is just not there, and no test is red. `game errors` has it as a warning: "nothing to wear".
- `if x != null` around the bad line makes the red text go and leaves the bug.
- Green tests are no proof that it plays. Look at a picture.
- Same failure after two tries: no third try of the same idea. Take a `strip` of the moment.

## Read more
- `handbook read "08 §14"`: twenty usual mistakes
- `handbook read "44 §5"`: what not to believe
- `handbook read "13 §9"`: how big pictures may be
