# Game studio for Godot 4: read this page, then only what your job needs

**New project: one command.** With Godot 4.7: `godot --headless -s tools/studio.gd -- new side-action ../my-game "My Game"`. In 15 seconds there is a small whole game: hero, foe, room, sound, menus, exports, tests. Go on THERE: its own AGENTS.md says what to change where and which sections to read next. `castle` starts the first row of table A, `side-action` for the next four, `endless-run` for a runner, `run-shoot` for run-and-gun, `sneak-shoot` from above, `duel` for a 2D fighter, `adventure` for 3D, `town` for a 3D town to walk that is made from a sentence, `jazz` for a boss; `-- list` shows all. No kind fits: 07 step 1, then copy the kits of table A into `kit/`.

This studio is a handbook (00 to 45) and tested code (`proof/`) for original 2D and 3D games, together about 150,000 tokens. **Never read it all, never open a whole chapter "to be sure".**

## How to read
1. Find your kind of game in table A and your job in table B. Read those sections, nothing else.
2. `36 §2` means chapter 36, section 2. Get its lines: `grep "^36" CONTENTS.md`, then `sed -n '26,31p' 36-*.md`. Can't run commands? Open the chapter and search for the heading.
3. Need a word that is not in the tables? `grep -i "coyote" CONTENTS.md [0-9]*.md`, then open only those lines.
4. Code: read the comment at the top of a kit file and its block in `proof/arcade/CONTRACT.md`. Open a whole file only to change it.

## A. Kind of game (read once, at the start)
| Game | Read | Kits in `proof/arcade/kit/` | Example in `proof/arcade/games/` |
|---|---|---|---|
| Castle to explore, metroidvania | 42 A5, 38 §1-4, 36 §1 | action draw feel sprite rig sound test | `castle` |
| Roguelite, new run every time | 42 A5, 38 §5-7, 36 §1 | action draw feel sprite rig sound test | `castle` |
| Blade action | 42 A4, 37 part B, 36 §1-2 | action draw feel sprite rig sound test | `blade`, `web/blade` |
| Painted combo action RPG | 18 recipe 3, 45 §1-3, 36 §1-2 | combo tale paint world action feel sound test | `reed_yard`, `reed_village` |
| Run-and-gun | 42 A3, 37 part A, 36 §1 | action draw feel sprite rig sound test | `rungun` |
| 2D fighter | 42 A2, 32 §1-3 | fight rig sprite sound test | `street` |
| 3D fighter | 42 A1, 32 §1-3, 33 §1-4 | fight rig sound test | `arena` |
| Creature RPG | 39 §1-3, 42 A6 | rpg sound test | `monsters` |
| 3D sword adventure (start: `adventure`) | 42 A7, 21 §1-5 | rig action sound test | `warden` |
| 3D town to walk, talk, bring things (start: `town`) | 29 §2-4, 21 §1-5, 22 §1-5 | action sound touch test | `starters/town` |
| Online or co-op | 42 A8, 35 §1-3 | net fight rig sound test | `net_duel` |
| Other 3D game | 29 §1-2, 20 §1-2, 31 (one recipe) | rig sound test | `proof/relay-yard` |
| Other 2D game | 02 (one genre: `grep "^02" CONTENTS.md`) | action sound test | `feel_room` |

## B. Job (read when you do it)
| Job | 2D | More for 3D |
|---|---|---|
| Brief, idea | 01 §1-11, 07 step 0 | 01 §1b |
| Project, input, tests | 07 step 1, 08 §1, 08 §5, 41 §1 | 20 §1-4 |
| Move and jump | 04 §1-2, 04 §7, 36 §1 | 21 §1-5 |
| Hits, combos, shake, freeze | 04 §3, 04 §5, 36 §2-3 | 33 §4 |
| Blade light, dust, cloth, sparks: one line | 36 §8-9 | |
| Camera | 04 §4, 36 §6 | 21 §5, 33 §2 |
| Foes and bosses | 36 §4-5, 34 §4-5 | 34 §6 |
| Levels | 11 §1-6, 36 §7 | 29 §2-4 |
| Art style | 24 §1-5, 03 part 2, 03 (one style) | 25 §1-3, 27 §1-2 |
| Animation, judging motion | 04 §6, 19 §4-6, 41 §9 | 28 §1-5 |
| Pixel heroes painted by code, 25 moves ready | 40 §7 | |
| Pixel sprites from 3D bodies, blade smears | 40 §1-4 | |
| Drawn sprites and sheets | 19 §2-3, 19 §8, 13 §3-6 | 26 §1-5 |
| Sound and music | 05 §1-4, 05 §7, 40 §5-6, 40 §8-9 | 30 §2 |
| Story, quests, talk; kit `tale`: also shop, crafting, levels, map | 22 §1-5, 23 §1-4 | |
| HUD, menus, settings | 12 §1-7 | 30 §1 |
| Saves | 08 §9 | |
| Playtest, balance | 14 §1-4, 41 §3-4 | |
| Accessibility | 15 §1-6 | 21 §7 |
| Speed, phones | 07 step 14, 13 §9 | 30 §3 |
| Export, store | 08 §10, 09 §1-5, 16 §1-4 | |
| Names, licences, what not to copy | 10 §1-4 | |

## Always
- The person's idea leads. Games they name are references for feel, never for names, looks, levels or music.
- Kits in a game's `kit/` stay unchanged. The people and places of our example games stay here.
- `godot --headless -s tools/studio.gd -- check` in the game before every pull request. "Could not find base class": `godot --headless --import` once. Any SCRIPT ERROR is red, also with exit code 0.
- Gray boxes first. Art only after moving and hitting feel good.
- Motion is judged from pictures, not from code. The kit `look` belongs in every game: film a move with `kit/look/film.gd` (41 §9), read `faults` in `facts.json`, LOOK at `film.png`, mend one thing, film again and compare. "No faults" does not mean beautiful.
- Every blow names its `weight`; freeze, shake, spark and sound follow from it (36 §3). Measure speed and jump in body heights: `feel.in_bodies()` (36 §1). Picture size is a setting (36 §6): a bigger picture needs hero, foes and bosses `.scaled(k)`.
- All tools in one list: `node tools/godot/cli.mjs list` (Godot, `blender`, `library` for free surfaces, skies and models, `studio shelf` for tried add-ons). Blender once: `node tools/setup.mjs blender`.
- Make, do not draw by hand: a person `people/*.json` (`tools/pictures/people.py`: pixels, or a 3D body with the same moves), a thing `things/*.json` (`things/THINGS.md`), sounds and music `node tools/kit.mjs list`.
- Copying kits by hand: `kit/<name>/kit.json` says under `needs` which others come along.
- Every feel number has a name and a unit. Rules get tests that run without a screen; never weaken a test.
- One step, one pull request, about 400 lines. Say what was not checked.
- Chapters 32 on have "Not proven": read it before you promise something.

## Changing the studio
Run `node design/source/make-contents.js` after any change of a chapter, then `node design/source/check-chapters.js`, `node --test design/source/*.test.js` and `proof/run-tests.sh <word>`. A new kind of start, or the ready game that people copy on GitHub: `starters/README.md`.
