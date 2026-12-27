# Handoff: Remi Studio, 27 December 2026

For the AI that goes on with this. Read this page, then `AGENTS.md` in the repo, then only the sections it names for your job. Never read the whole handbook.

**Repo:** https://github.com/GhostChatDev/remi-2d-and-3d-studio (`main`, f995569d, all green)
**What it is:** a studio for 2D and 3D games in Godot 4.7: a handbook, tested kits, starters, and Remi, a web page on which anybody makes a small game. Art comes out of formulas (Python, Blender), sound out of numbers.
**Merging into `main` changes the live page by itself** (Vercel).

Use a **git clone**. The ZIP of `main` leaves out the painted heroes in `web/remi/heroes`; without them the page cannot be built.

## Done and live
- Nine heroes in the arcade look: Remi, Wanderer, Tin, Nettle, Mira, Bram, Ysa, Rook, Vesper. Pictures for side-action and castle.
- Ten combos of light and heavy (`starters/side-action/game/combos.gd`), held guard, blows thrown back.
- Arts (`arts.gd`): balance of a foe and the last word, duck, lean back, throw, shove, fist to the ground, drawn cut, wheel kick.
- Magic for two weapons (`magic.gd`): Rook's storm, Vesper's light and shadows.
- Weapon picker, page with fetched heroes, Heavy button for thumbs.

## The person you work for
- Writes short and casual, reads on a phone, is no programmer. Answer in short plain words, show pictures and films, ask one question at a time.
- Accepted look: 1990s arcade fighter in pixels, thin dark line, few white lights, solid as if 3D, anime faces, round chin. **Do not change it.** Not Cuphead.
- Wants: "check each frame and zoom in to see what's wrong and improve it". So film every move, look at it enlarged, mend, film again.
- Fighting in the feel of Sekiro and Sifu. Games they name are a feeling: never copy names, characters, looks or music.
- Art, characters, sound and music by code and math: Python, Blender, Godot. Look things up in Context7 when it is connected.

## Next, in this order
Each is a pull request of its own, small, with pictures and an honest "not checked".

1. **Heroes for the duel and for run-and-shoot.** Eight have none and borrow the Wanderer's body there.
   Done when: `web/remi/heroes/<who>.duel.png/.json` and `<who>.run-shoot.png/.json` exist for Remi, Rook, Vesper, Mira, Bram, Ysa, Tin and Nettle, and each was seen in the page.
2. **Hands with fingers for the other seven.** The code is there (`Figure.hand` in `tools/pictures/arcade/wardrobe.py`); side-action has to be painted anew. Rook and Vesper have them.
3. **New small pictures** of the kinds of game (`web/remi/page/kinds/*.jpg`) and `web/remi/page/card.jpg`: they show the old look.
4. **The arts in the other games.** `test_arts` and `test_magic` run only in side-action (see `without` in each `starter.json`). Try them in the castle first: the code is there, nobody has checked it.
5. **Five looks in the 3D game** `starters/adventure`: light shafts through leaves, PBR surfaces with roughness, metal and normals, water that mirrors, blue haze far away, blur behind the hero. All five work in one scene: branch `claude/five-looks`, folder `proof/vista`. Measure the speed on a phone before it goes in.
6. **Small mends in `adventure`:** foes stand 2 m from things, what stands between camera and hero fades, several greens and a path.
7. **3D on the page:** branch `claude/three-on-page`, begun, not finished.
8. **Then:** character maker, more sound and music out of numbers, places by code, tests on real phones, finished apps.

## Branches
| Branch | What |
|---|---|
| `claude/paintings` | all hero sheets in full colour, the moves as bones, desk scripts, `NOTES.md`. Never merge |
| `claude/five-looks` | work in progress for step 5 |
| `claude/three-on-page` | work in progress for step 7 |
| `films/new-art` | pictures and films to look at (35: new moves, 33: five looks) |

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
- A sheet needs **all** its clips: once the Wanderer was packed without his kicks. Every side-action sheet has 57 moves, 703 pictures.
- New heroes and weapons go to the **end** of the lists in `web/remi/tools/make_choices.py`: shared links count positions. Then run that file.
- The brief for the page's helper (`web/remi/page/hands.js`) stays under 9,000 letters, `AGENTS.md` of a made game under 3,000.
- Make starters one after the other: two at once disturb each other.
- Kits (`proof/arcade/kit`) stay unchanged inside a game. Never weaken a test, never raise a limit silently.
- The repo is public: nothing private goes in.

## Never checked
A real phone. Sound by ear. The arts in the castle. The page's tool for own moves and its project download with the new heroes. `browser.cjs phone` since the new heroes. The live page after the last merge.
