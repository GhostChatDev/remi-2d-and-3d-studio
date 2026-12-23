# The painted combo adventure: the plan of its tools

The owner's wish: "a Dust: An Elysian Tail; all tools of making that game available on our studio." That game is a reference for feel only: long flowing combos in a warm painted world, a hero with a chatty small companion, a village with jobs, loot that becomes gear. Nothing of it is copied: no name, animal hero, sword, place, line, tune or layout. Our own example is recipe 03 in `18-GAME-RECIPES.md`: *Reedwake*, with Kesra (a ferrywoman, human, long oar-blade) and Mote (a small lantern moth). Its numbers are the starting targets.

**A tool is:** a kit with tests, or a command, that somebody who can't program can steer by changing data, and that an agent finds in `node tools/godot/cli.mjs list`, `studio kits` or the handbook. Every kit works with the gray `ActDoll` first, so that no kit waits for the art of another.

| Part | Folder, prefix | What it can |
|---|---|---|
| 1 Combos | `kit/combo`, Cmb | strings with other endings for up, down and a pause; launcher, air combos that hang in the air, juggles that always end, slam, roll; counter with rewards; crowds that take turns; the companion's sparks that mark, the spin that gathers and pops; a lab to try and film a move; a check that no loop is endless |
| 2 Tale | `kit/tale`, Tal | talk with portraits, faces, choices; people of a village; quests with a log and markers; bag, gear, patterns and crafting, shop, drops; levels with points; chests and keys; a map that opens as one walks, with doors that need a skill, and quick travel; saves; a check that every quest can be finished and every pattern made |
| 3 Painted figures | `kit/paint`, Pnt; `tools/pictures` | a hero about 240 px tall out of painted parts that bend at the joints, with cloth and hair that follow, faces that change, key poses and drawn smears for the big blows, a rim light that fits the place; from pictures (`hero.py`) or painted by code alone |
| 4 Painted worlds | `kit/world`, Wld; `tools/pictures/place.py` | places from a few pictures or painted by code: sky, far, middle, play layer, things near the eye; haze, sun shafts, water that mirrors, rain, snow, leaves, fireflies, wind; day into night; big painted pieces over simple walls; memory measured for phones |
| 5 The start | `starters/painted-action` | `studio.gd -- new painted-action`: a small whole game: village, one area, three kinds of foe, one boss, three jobs, one thing to craft, with a bot that finishes it |
| 6 Knowing it | a chapter, tables A and B, the tool list, a card in Remi | whoever opens the studio finds it |

## Rules for all parts
- Kits that are there stay unchanged; the new ones stand on them (`action` for bodies, foes, camera and weight of a blow; `feel`, `sound`, `sprite`, `stage`, `pic`, `touch`). What is missing there is told to the leader, not patched in.
- Rules are steps of 1/60 s and whole numbers where a fight depends on them, and run without a screen. Same input, same result.
- Words of a game live in one language file; kits hold ids.
- 1920 x 1080 painted, linear filter; body heights as the measure (36 §1). Works in the browser's renderer, with touch and a pad. For 4 GB machines: at most 160 MB of pictures in memory in one place, 60 pictures a second on the web build's own terms, told as numbers.
- Calm mode, big letters, no information by colour alone, hold instead of mash for the spin and the string.
