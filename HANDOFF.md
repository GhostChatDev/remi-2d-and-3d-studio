# Handoff: Remi 2D and 3D Studio 🐸

As of 28 December 2026, 15:30 UTC. It takes the place of the one of 23 December (still in git; [REMI-STUDIO.md](REMI-STUDIO.md) and [PLAN.md](PLAN.md) are plans of that time, not the state of today). Read this page, then [AGENTS.md](AGENTS.md), then only the sections it names for your job.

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

## Done and on main
- Five kinds of 2D game, nine heroes in the arcade look with sheets for each way of playing, hands with fingers for heroes and foes, a weapon picker.
- Ten combos, held guard, blows thrown back (`starters/side-action/game/combos.gd`); arts (`arts.gd`) in every 2D kind (`ARTS` in their `data.gd`), four as blows of the duel (`bout.gd`).
- **3D on the page** (#46): `web/remi/page/3d.html`, four heroes, three lands, day, evening, night. Bodies light enough for phones (`toon.gd`, `tools/pictures/figure/lighten.py`).
- The owner on 28 December, after the pictures of the 3D page and of /connect: "its good i like it the design". Leave both looks as they are.

- **For other AI apps** (#47, #48): `tools/connect.js`, one line that connects Remi's tools to seven AI apps, and the page `/connect/` with a film. Never tried on Mac or Windows, nor inside a real AI app.
- **`test playtest`** (#51): a test player plays a game many times and says whether it is too hard or too easy. The crash while baking on many threads is gone (#50); the tools have tests (#49).

## New on branch `claude/builder-3d-worlds` (31 December): the same work as six small pull requests, merged in the order of their numbers
- **Start `town`**: a 3D town to walk, made from a sentence (`studio place "..."`): plans thrown, measured, walked in gray boxes, then dressed.
- **Kit `home`**: a floor plan in signs or a small picture of a sketch becomes a house one walks into, without Blender.
- **Comet heroes**: `studio hero <name> comet=<sheet.json>` in side-action; any GLB with idle, walk and strike in `adventure` and `town` (chapter 43 section 6).
- **Painted hero with bones**: `tools/painted/frog.py` makes a 3D hero from numbers, painted skin and 20 bones; it plays in the 3D games and, as pixels, in side-action (chapter 43 section 9). Off in all our games until one asks for it.
- Merging touches the live 3D page a little: its game is the start `adventure`, whose `actor.gd` and `toon.gd` changed (our own bodies pass through unchanged) and which has the new `guest.gd`. Compared on 31 December: both pages built, the 3D game photographed 60 times with a fixed clock (four heroes, all moves, three lands, day to night, three looks): 58 pictures the same to the last pixel, two differ in one point by 1 of 255.
- Not checked: a real phone, a real photograph of a sketch, sound by ear, a person playing. Not read, for want of access: hd2d-world-builder and Nyxera0x/blueprint, whose licence is therefore not checked either; nothing of them is in here.

## Plans for every kind of 2D game (31 December)
- **Chapter 48**: a plan with a ready prompt for 44 kinds. `handbook routes game="farming"` finds one by plain words, also with typing errors. Each was checked against the files; seven were tried by an AI that had only the prompt, and gave small games that play.
- **Starts `blank`** (an empty 2D game that runs) and **`platform`** (run and jump, nobody fights). Pictures of the name hero are worn at once.
- **3D as the helper of 2D**: `tools/pictures/sprites.mjs` turns a 3D body or a still thing into flat pictures, pixel or painted, from all sides. It is also in every new game.
- A song that a game makes from the text of kit `sound` no longer counts as a change of the kit.
- **Studio Light** (GhostChatDev/remi-studio-light) takes all of this from here: `node tools/make_light.mjs --from <this studio>` there.
- Not checked: a real phone, sound by ear, most of the 44 plans as a finished game.

## The whole plan at a glance

| | Step | It is done when |
|---|---|---|
| ✓ 1 | Finish the test player | a good player wins more often than a usual one, in the duel too, and it plays run-and-shoot and endless-run (#51, #54) |
| ✓ 2 | Hit score (in `look move`) | one number for the feel of a hit, the weakest thing named, before and after |
| ✓ 3 | `add hero`, `add foe` | one call puts them into a game with moves, sounds and tests; a foe warns before it strikes |
| 4 | **The boss** (`design boss`) | the owner has played it in gray boxes and likes it; three phases, parried on the beat; then the art |
| ✓ 5 | `design level` | rooms from words, and the test player gets through |
| ✓ 6 | Easy mode, colours for the colour-blind | both in every starter |
| ✓ 7 | Story scenes | a talk before and after the boss, on the kit `tale` |
| ✓ 8 | FSR 2.2 | in the 3D adventure on a PC: a switch on the title, off by default; web, phones and 2D unchanged |
| ✓ 9 | Guide for agents | a fresh agent gets from one sentence to a finished boss with it |

Step 4 is the proof that the studio works; what does not help it waits. After it: the first small game on itch.io, then the third studio (director, judge, players' numbers), in a place of its own.

**How to work through it:** one step at a time, in small pull requests of about 400 lines, tests first. Before each: `git fetch`, look at the open pull requests, read the step below and only the chapters that `AGENTS.md` names for it. After each: say in the pull request what was not checked, change this table (a tick and the number of the pull request), and stop for the owner's yes. **First words for a new session:** "Read HANDOFF.md, then AGENTS.md. Build step 1. Show me what you found before you change any difficulty."

## The steps in full
**The goal, in the owner's words:** "a game studio that proofs it works. That completes the game". **The rule:** "Every new tool must help the one boss. If it doesn't, it waits." **The one boss:** a jazz musician in 2D, three phases, parried on the beat, with the weight of a big fighting game in every hit. Each number is a small pull request of its own, tests first.

1. **Finish `playtest`:** done (#51, #54). Open for the owner: run-and-shoot, castle, side-action and the duel are too easy for a usual test player by our aims, and in side-action mashing wins 3 of 20 (red). Change no difficulty without a yes.
2. **`look score`:** one number for the feel of a hit out of measured facts (startup, freeze, shake, spark, sound), by kind of game, the weakest thing named, before and after; and forgiving controls in ms (a press too early, a jump too late, the parry window). Say where each aim comes from.
3. **`add hero`, `add foe`:** into a game by one call, with moves, sounds and tests. A foe warns before it strikes.
4. **`design boss`,** the jazz musician as its proof. Work as `TEAM.md` of the starters says (the owner, 28 December: "Everyone had their own files, there was one list, and only one joined it all together. That's what we need to do."): a builder, a maker of art and sound, a judge who alone joins. A list of beats (JSON: bpm, bars, each beat and accent in ms), the first jazz piece by code in three strengths without a gap, the delay of sound on web and phones measured or tapped by the player. The usual test player wins 30 to 70 of 100, never by standing still or mashing. **Gray boxes first: the owner plays it before any art is made.**
5. `design level`: rooms from words, proved by the test player.
6. Easy mode and colours for the colour-blind in every starter.
7. Story scenes, on the kit `tale`.
8. FSR 2.2 for 3D on PC: it works only in Forward+. Web, phones and 2D stay as they are.
9. A guide for agents, "from a sentence to a finished boss", tried by a fresh agent.

**Before 3 and 4 make room:** the list of tools that every app loads may have 14 000 characters and has 13 989.
**Later, for 3D:** the arcade look for the 3D heroes, and the five looks (light shafts, mirrors in water, haze, blur; branch `claude/five-looks`).
**Not here:** a score for art, players' numbers, boards, the director. Comet Kit is built by others. Builders do not touch `.github`.

**Small things asked for and not done:** a text for Godot's makers about the crash, as a file for the owner, posted by nobody (the project that shows it: branch `claude/paintings`, `tools/session-28-december/crash`); two lines for the workflow (`node --test tools/connect.test.mjs`, `node --test tools/godot/tests/*.test.mjs`), which wait for the owner; maybe one 3D hero as a single GLB for Comet Kit's page (`web/remi/godot3d/people/` has them, 700 KB each).

**Only the owner can check:** all buttons on a real phone, upright and sideways; still smooth after five minutes, 2D and 3D; music and hits by ear; the connect line on a Mac or Windows computer.

Branches: `claude/paintings` (hero sheets in full colour, moves as bones, desk scripts, helpers of 28 December; never merge), `films/new-art` (pictures and films).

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
- A copy of the studio may have 40 MB and has 39.7: something new and big needs a line in `.gitattributes` and the command that makes it anew (`design/source/archive.test.js`).
- Untyped sums on many threads can crash Godot 4.7.2 at their very first run (#50): do the first one alone.
- The web needs Godot's Compatibility renderer: no built-in volumetric fog, no built-in depth of field. Use the shaders of `proof/vista`.
- After a change in `game/moves.gd` the hero's sheet no longer fits and `test_base` turns red: write the bones down anew, paint, pack.
- A sheet needs **all** its clips: once the Wanderer was packed without his kicks. Every side-action sheet of the page has 57 moves, 703 pictures.
- New heroes and weapons go to the **end** of the lists in `web/remi/tools/make_choices.py`: shared links count positions. Then run that file.
- The brief for the page's helper (`web/remi/page/hands.js`) stays under 9,000 letters, `AGENTS.md` of a made game under 3,000.
- Make starters one after the other: two at once disturb each other.
- Kits (`proof/arcade/kit`) stay unchanged inside a game. Never weaken a test, never raise a limit silently.

## Never checked
A real phone. Sound by ear (measured: no distortion, no gaps, all games within 3 dB). The page's tool for own moves and its project download with the new heroes.
