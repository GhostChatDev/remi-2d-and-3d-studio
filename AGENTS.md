# Game studio for Godot 4: read this page, then only what your job needs

**New project: one command.** With Godot 4.7, in this folder: `godot --headless -s tools/studio.gd -- new side-action ../my-game "My Game"`. One to three minutes later a small whole game is there: hero, foe, room, sound, menus, tests, exports. Go on THERE, by its AGENTS.md. `side-action` starts the first five rows of table A. All other rows: `new empty ../my-game "My Game" kits=fight,rig,sound`, with the kits of the row.

**Skills: one short page for each job.** Yours stands in table B: open `.agents/skills/<name>/SKILL.md`.

Behind them: a handbook (00 to 44) and tested code (`proof/`), about 150,000 tokens. **Never read it all, never a whole chapter "to be sure".**

## How to read
1. Table A has your kind of game, table B your job. Open the skill, then only the sections you still need.
2. `36 §2` means chapter 36, section 2: `node tools/godot/cli.mjs handbook read "36 §2"`, or `grep "^36" CONTENTS.md` for its lines. No commands? Open the chapter and search for the heading.
3. Another word: `handbook find "coyote"`, or `grep -i` in `CONTENTS.md [0-9]*.md`.
4. Code: read the comment at the top of a kit file and its block in `proof/arcade/CONTRACT.md`. Open a whole file only to change it.
5. **Hands and eyes in Godot** (44): `godot` in your app or `node tools/godot/cli.mjs list`.

## A. Kind of game (once, at the start)
| Game | Skill | Read | Kits in `proof/arcade/kit/` | Example in `proof/arcade/games/` |
|---|---|---|---|---|
| Castle to explore, metroidvania | rooms-and-levels | 42 A5, 38 §1-4, 36 §1 | action draw feel sprite rig sound test | `castle` |
| Roguelite, new run every time | rooms-and-levels | 42 A5, 38 §5-7, 36 §1 | action draw feel sprite rig sound test | `castle` |
| Blade action | game-feel | 42 A4, 37 part B, 36 §1-2 | action draw feel sprite rig sound test | `blade` |
| Painted combo action RPG | hero-from-pictures | 18 recipe 3, 36 §1-2, 43 §6 | action pic sound test | `blade` (pixels) |
| Run-and-gun | foes-and-bosses | 42 A3, 37 part A, 36 §1 | action draw feel sprite rig sound test | `rungun` |
| 2D fighter | fighting-game | 42 A2, 32 §1-3 | fight rig sprite sound test | `street` |
| 3D fighter | fighting-game | 42 A1, 32 §1-3, 33 §1-4 | fight rig sound test | `arena` |
| Creature RPG | creature-rpg | 39 §1-3, 42 A6 | rpg sound test | `monsters` |
| 3D sword adventure | three-d | 42 A7, 21 §1-5 | rig action sound test | `warden` |
| Online or co-op | | 42 A8, 35 §1-3 | net fight rig sound test | `net_duel` |
| Other 3D game | three-d | 29 §1-2, 20 §1-2, 31 (one recipe) | rig sound test | `proof/relay-yard` |
| Other 2D game | start-a-game | 02 (one genre: `grep "^02" CONTENTS.md`) | action sound test | `feel_room` |

## B. Job (when you do it)
| Job | Skill | 2D | More for 3D |
|---|---|---|---|
| Brief, idea, a new game | start-a-game | 01 §1-11, 07 step 0 | 01 §1b |
| Project, input, tests, play, look | play-and-look | 07 step 1, 08 §1, 08 §5, 41 §1, 44 §1-5 | 20 §1-4 |
| Errors, crashes, slow frames | fix-errors | 08 §14, 07 step 14, 13 §9 | 30 §3 |
| Move and jump | game-feel | 04 §1-2, 04 §7, 36 §1 | 21 §1-5 |
| Hits, combos, shake, freeze | game-feel | 04 §3, 04 §5, 36 §2-3 | 33 §4 |
| Camera | game-feel | 04 §4, 36 §6 | 21 §5, 33 §2 |
| Foes and bosses | foes-and-bosses | 36 §4-5, 34 §4-5 | 34 §6 |
| Levels | rooms-and-levels | 11 §1-6, 36 §7 | 29 §2-4 |
| Art style | look-and-light | 24 §1-5, 03 part 2, 03 (one style) | 25 §1-3, 27 §1-2 |
| Lit rooms, blade light, dust, cloth | look-and-light | 24 §9 (`kit/stage`), 36 §8-9||
| Hero from a picture | hero-from-pictures | 43 §1-7||
| Pixel hero by code | hero-by-code | 40 §7||
| Animation, judging motion | moves-and-animation | 04 §6, 19 §4-6, 41 §9 | 28 §1-5 |
| Baked and drawn sprites | moves-and-animation | 40 §1-4, 19 §2-3, 13 §3-6 | 26 §1-5 |
| Sound and music | sound-and-music | 05 §1-4, 05 §7, 40 §5-6, 40 §8-9 | 30 §2 |
| Story, quests, talk | story-and-talk | 22 §1-5, 23 §1-4||
| HUD, menus, settings | menus-and-saves | 12 §1-7 | 30 §1 |
| Saves, accessibility | menus-and-saves | 08 §9, 15 §1-6 | 21 §7 |
| Playtest, balance, review | review-a-game | 14 §1-4, 41 §3-4||
| Export, store | ship-it | 08 §10, 09 §1-5, 16 §1-4||
| Names, licences, originality | ship-it | 10 §1-4||

## Always
- The person's idea leads. Games they name are references for feel, never for names, looks, levels or music.
- Kits in `kit/` stay unchanged. The people and places of our example games stay here; their code may be copied.
- **Before you draw or model anything:** `studio.gd -- shelf [words]` (free bodies, moves, shaders, add-ons), then `-- add <item> [game]`.
- `godot --headless -s tools/studio.gd -- check` in the game before every pull request. "Could not find base class": `godot --headless --import` once. A SCRIPT ERROR is red, exit code 0 or not.
- Art only after moving and hitting feel good: `side-action` does already, an empty start begins with gray boxes.
- Motion is judged from pictures, not from code (41 §9): film a move, read its `faults`, LOOK at `film.png`, mend one thing, film again.
- Every blow names its `weight`; freeze, shake, spark and sound follow from it (36 §3).
- Every feel number has a name and a unit. Rules get tests that run without a screen; never weaken a test.
- One step, one pull request, about 400 lines. Say what was not checked.
- Each chapter from 32 on has "Not proven": read it before you promise something.

## Changing the studio itself
After a change of a chapter `node design/source/make-contents.js`, of a skill `make-skills.js` there. Then `node design/source/check-chapters.js`, `node --test design/source/*.test.js` and `proof/run-tests.sh <word>`. A new kind of start: `starters/README.md`.
