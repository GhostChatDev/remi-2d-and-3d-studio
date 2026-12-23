---
name: start-a-game
description: Turns an idea into a small game that already plays, in the person's own colours and words. Use when they say "make me a game", "I have an idea for a game", "new project", or name a game they love.
---
# Start a game

From one sentence of a person to a small whole game that runs, is tested, and looks like nobody else's.

Calls are written for a shell in the studio folder. In an app with tools, `node tools/godot/cli.mjs studio kinds` is the tool `studio` with `op=kinds`.

## Do this
1. **Listen.** At most three questions, each with two or three answers to pick from: what do you do all the time, how shall it feel, what must not be in it. If they name a game, ask what they love about it: that feeling is yours to build, its names, looks and music are not. Nobody answers? Take the table below, write "(guess)" behind it, go on.
2. **Say the game back in one sentence** a child understands, with at most 3 verbs.
3. **Make it** in a new, empty folder beside the studio. Give it 3 minutes, in the background:
```
godot --headless -s tools/studio.gd -- new side-action ../my-game "My Game"
godot --headless -s tools/studio.gd -- new empty ../my-game "My Game" kits=fight,rig,sound
```
   The first is whole: hero, foe, room, bot. It starts the first five rows of table A in `AGENTS.md`. The second is a green start for all others; their skill (`fighting-game`, `creature-rpg`, `three-d`) goes on from there.
4. **Go on in the new folder**, never in the studio. Read its `AGENTS.md`, fill `GAME-BRIEF.md`, `git init`, first commit.
5. **See it before you change it** (more: `play-and-look`):
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game input "tap jump"
node tools/godot/cli.mjs game step n=30
node tools/godot/cli.mjs game shot to=shots/first.png
```
6. **Make it theirs, in this order.** The start moves and hits well already, so looks may come first; in an empty one gray boxes do.
   - The feeling, in `game/data.gd`, one line of the table.
   - The hero, then the foe: `hero-by-code`; they have a picture: `hero-from-pictures`.
   - The place: `look-and-light`, steps 5 and 6. Other `COLOURS` alone leave our pillars standing.
   - `SIGNS`, title, tune.
7. **Close the round.** `node tools/godot/cli.mjs studio check`, commit, show the person `shots/first.png` and one of today, and ask which one thing should be next.

| They love | `game/data.gd` |
|---|---|
| fast, crowds fall | `FOE`: `hp` 8 (one chain), `speed` 1.9; two `f` side by side in `ROOM` |
| heavy duels | `HERO`: `run_speed` 4.5, `run_steps` 7, `stop_steps` 6; `FOE`: `hp` 40, `warn` 24 |
| nimble, one mistake counts | `HERO`: `run_speed` 6.5, `run_steps` 3; `FOE`: `hp` 6, `touch` true |

The bot won all three. More: `game-feel`.

## Good looks like
- `CHECK: PASS`; a bot has played the room to its goal.
- After the first hour no colour of hero, foe and wall is the one we shipped.
- With half closed eyes you find the hero in the picture within 1 second.
- One room, at most 3 verbs. "Monsters" means two kinds: the second may wear the same body in other colours and size, but asks another question (`foes-and-bosses`).

## Traps
- `new` refuses a folder with anything in it but `.git`.
- After a change of `game/hero_body.gd` the check is red until you baked and imported.
- The start has no buttons for thumbs (`ship-it`), and its tune is ours (`sound-and-music`).
- Tell them honestly: a bot played it, you saw pictures; no person has felt or heard it yet.

## Read more
- `handbook read "01 §9"`: a game they love, as a feeling
- `handbook read "10 §1"`: style or copy
- `handbook read "24 §1"`: five decisions about the look
- `handbook read "07 step 5"`: the first real level
