---
name: story-and-talk
description: Gives a game a reason, people who talk, choices that are remembered, quests and endings. Use when somebody says "add a story", "an NPC that talks", "dialogue", "a quest", "different endings".
---
# Story and talk

Somebody in the game wants something, the player decides, and the world shows what he did.

Calls are written for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`.

## Do this
1. **Five lines before any code,** and show them to the person. The story is his:
   - The question of the game, with two good answers ("keep what you love on a string, or let it fly?").
   - Who asks: what she wants, what she does not say, how she sounds.
   - The verb of the quest, one the game already has. Its turn. What is different to see afterwards.
2. **Fetch the reader of talks:** `node tools/godot/cli.mjs studio kit_add kit=rpg`. `MonStory` runs a talk that is plain data:
```
const TEXT: Dictionary = {"kite": "There's a kite in the lamp. Eleven yards of string on it.", "who": "Whose kite is it?"}
const SCRIPTS: Dictionary = {"mabel": [["set", "met"], ["say", "kite"],
	["choose", ["go", "who"], [[["say", "mind"]], [["set", "kind"], ["say", "knot"]]]]]}
```
   All its words stand at the top of `kit/rpg/mon_story.gd`. In a game made of talk, or above 5,000 words, look at an add-on: `godot --headless -s tools/studio.gd -- shelf dialogue_manager`.
3. **The test first,** `tests/test_<talk>.gd`:
   - `MonStory.problems(scripts, {"text": texts})` is empty, and finds a mistake you plant.
   - Every way through every talk is played by code: all endings are reached, never more than 5 boxes in a row, no line above 100 letters, every letter is in the font (`SprFont.has`).
   - In the game: the clock and the foes stand still, the press that closes the box is no jump, a new run has forgotten everything, and the game can be won without a word to anybody.
4. **The box.** `next()` gives one line at a time; when `peek()` is "choose", show the answers with the words. `SprFont.wrap` breaks lines, the option `shown` types them. First press: the whole line. Second: the next. An answer counts only when the line stands there in full. In 3D: a box of buttons, 23 §3.
5. **Into the starter:** a mode TALK in `game/main.gd` with `get_tree().paused = true`, as PAUSE does it. The clock stops too. Back through `_go_on`.
6. **The change that one sees:** `flags` of the talk are read where the world is drawn: a kite flies off, a light is on, somebody stands elsewhere. One line on the HUD says the goal in under 8 words.
7. **Play it,** each ending once, and look: `game input "tap up"`, `game step n=100`, `game shot to=shots/talk.png`, `game until "scene.mode == 3"`. Read every line aloud, or say that nobody has.

## Good looks like
- He may play again after 5 boxes at most. Two answers or three, each under 40 letters.
- Cover the names: you still know who speaks.
- Each answer changes something somebody remembers later. Neither is marked as the good one.
- Small game: 200 to 1,000 words in all.
- The people who talk are seen beside the box, and look at each other.

## Traps
- "Welcome, traveller! I am the keeper of" is a sign, not a person. Cut the first line you wrote.
- The box lies at the bottom, where the floor and both people are. In a game from the side it belongs at the top.
- In a pause the world does not draw itself anew. What hangs in it ("Up: talk") stays on the picture: draw it in the HUD, and only in play.
- He presses quickly through the last box, and the end screen takes that press as "again": he never sees his ending. After a talk the end waits 40 steps.
- A person with the sheet of the hero in another colour looks like his twin. Good for a test, not for the game: skill `hero-by-code`.
- `ActText` has no small letters and no accents. For talk use `SprFont`.

## Read more
- `handbook read "22 §5"`: quests, their turn and their choice
- `handbook read "22 §3"`: people who change
- `handbook read "23 §1"`: writing a line
- `handbook read "23 §4"`: scenes with a camera
