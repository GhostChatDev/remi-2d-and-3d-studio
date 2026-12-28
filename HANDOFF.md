# Handoff: Remi 2D and 3D Studio 🐸

As of 28 December 2026. It takes the place of the one of 23 December (still in git; [REMI-STUDIO.md](REMI-STUDIO.md) and [PLAN.md](PLAN.md) are plans of that time, not the state of today). Read this page, then [AGENTS.md](AGENTS.md), then only the sections it names for your job.

**What it is:** a studio for 2D and 3D games in Godot 4.7: a handbook, tested kits, starters, and Remi, a web page (`web/remi`) on which anybody makes a small game. Art comes out of formulas (Python, Blender), sound out of numbers.

**Merging into `main` changes the live page by itself** (Vercel). Use a **git clone**: the ZIP leaves out the painted heroes in `web/remi/heroes`, and without them the page cannot be built.

## Rules that hold
- The owner decides what is merged. Small pull requests, with pictures and an honest "not checked". Say in each whether merging changes the live page.
- "Limit your task to 3. Finished first before moving to other task." Before you begin look at the open pull requests and branches: several agents work here.
- The owner is no programmer and reads on a phone: short plain words, pictures and films, one question at a time.
- Never weaken, skip or delete a test. Never raise a limit silently. Kits stay unchanged inside a game.
- Original names, looks and tunes only. A game somebody names is a feeling. Outside code only with a clear free licence and its notice.
- The accepted look: arcade fighters of the 1990s in pixels, thin dark line, few white lights, solid as if 3D. Do not change it. Every move is filmed, looked at enlarged, mended, filmed again.
- The repo is public: nothing private goes in.

## Done
- Five kinds of 2D game, nine heroes in the arcade look with sheets for each way of playing, hands with fingers for heroes and foes, a weapon picker.
- Ten combos, held guard, blows thrown back (`starters/side-action/game/combos.gd`); arts (`arts.gd`): all of them in side-action and castle, some in run-shoot and endless-run (`ARTS` in their `data.gd`), four as blows of the duel (`bout.gd`).

## Next, in this order
**The goal, in the owner's words:** "a game studio that proofs it works. That completes the game". **The rule:** "Every new tool must help the one boss. If it doesn't, it waits." **The one boss:** a jazz musician in 2D, three phases, parried on the beat, with the weight of a big fighting game in every hit.

Each number is a small pull request of its own, tests first.
1. 3D on the page (#46).
2. The two red tests in `tools/godot/tests`.
3. Connect Remi: the command (#47), then the page `/connect` (#48).
4. `playtest run`: a bot plays N times without a screen, with seeds and three skills; a report in plain words: won how often, died where and by what, how long, stuck places, buttons never used, too hard or too easy. Standing still must never win. First castle, side-action, duel.
5. `look score`: one number for the feel of a hit out of measured facts, by kind of game, the weakest thing named; and forgiving controls in ms (a press too early, a jump too late, the parry window).
6. `add hero`, `add foe`: into a game by one call, with moves, sounds, tests. A foe warns before it strikes.
7. `design boss`, the jazz musician as its proof. A list of beats (JSON: bpm, bars, each beat and accent in ms), the first jazz piece by code in three strengths, the delay of sound on web and phones measured or tapped by the player. The bot of usual skill wins 30 to 70 of 100, never by standing still or mashing. Gray boxes first: the owner plays it before any art is made.
8. `design level`: rooms from words, proved by the bot.
9. Easy mode and colours for the colour-blind in every starter.
10. Story scenes, on the kit `tale`.
11. FSR 2.2 for 3D on PC: it works only in Forward+. Web, phones and 2D stay as they are.
12. A guide for agents, "from a sentence to a finished boss", tried by a fresh agent.

Not here: a score for art, one style sheet, players' numbers, boards, the director. Comet Kit is built by others. Workflow files are not touched by builders.

Branches: `claude/paintings` (hero sheets in full colour, moves as bones, desk scripts, never merge), `films/new-art` (pictures and films).

## Painting a sheet
Needs Blender as a Python module (`node tools/setup.mjs blender`) and Python 3.13; Blender's folder must be in `PYTHONPATH`. On 4 cores side-action took 10 to 12 minutes for one hero. `bones/` is on `claude/paintings`.

```
cd tools/pictures/arcade
python3.13 -B bake.py rook <bones>/du_hero.json <out> part=0/4 clips=$(cat <bones>/du_hero.clips)     # parts 0 to 3, side by side
python3 sheet.py <out> <bones>/du_hero.json <sheets>/rook-duel
cd ../../..
python3 web/remi/tools/heroes.py rook duel <sheets>/rook-duel <bones>/du_hero.json
```
Run-and-shoot: `rs_hero.json`, without `clips=`, and the word `run-shoot`. No Blender where you work? Do steps 3, 4 or 6 first.

A move that one sheet has and another of the same person lacks: `join.py` carries it over, nothing is painted twice.

## Tests
```
godot --headless -s tools/studio.gd -- new side-action ../try "Try"     # then, in ../try:  godot --headless -s tools/studio.gd -- check
proof/run-tests.sh test_from_remi                                       # a game made from the page's text
node --test web/remi/tests/*.test.js
node web/remi/tools/build.js --out <page> --work <work>                 # some minutes
node web/remi/tests/browser.cjs <page> <pictures> desk                  # also: phone
node --test design/source/archive.test.js                               # the ZIP stays under 40 MB
```
The full proof on GitHub takes about 25 minutes.

## Traps
- The web needs Godot's Compatibility renderer: no built-in volumetric fog, no built-in depth of field. Use the shaders of `proof/vista`.
- After a change in `game/moves.gd` the hero's sheet no longer fits and `test_base` turns red: write the bones down anew, paint, pack.
- A sheet needs **all** its clips: once the Wanderer was packed without his kicks. Every side-action sheet of the page has 57 moves, 703 pictures.
- New heroes and weapons go to the **end** of the lists in `web/remi/tools/make_choices.py`: shared links count positions. Then run that file.
- The brief for the page's helper (`web/remi/page/hands.js`) stays under 9,000 letters, `AGENTS.md` of a made game under 3,000.
- Make starters one after the other: two at once disturb each other.
- Kits (`proof/arcade/kit`) stay unchanged inside a game. Never weaken a test, never raise a limit silently.

## Never checked
A real phone. Sound by ear (measured: no distortion, no gaps, all games within 3 dB). The page's tool for own moves and its project download with the new heroes.
