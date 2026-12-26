# The Drowned Map: from the first ten minutes to the shops

For every builder, also in Ghost Code: read this page first. It says what is there, what comes next, whose files are whose, and how a build is made. The owner's words, 25 December 2026: stories 1 and 2 complete, with enemies, bosses, achievements, full settings and combos worth practising; then Steam, Android, iOS, itch.io. It is the owner's first game. What they say about how it feels goes before everything here.

**Rose, mana and the 30 skills: `SKILLS.md` says what is built and what is open.** The owner also wants: attacks animated in full and fluid, a duel in which the repel is everything, and a ring of metal at each repel that one loves to hear.

## What is there (played by the owner once, in the browser: "I love it")
| Part | State |
|---|---|
| Remi | 18 strokes and combos, two rows on the ground and in the air, dart, cartwheel, fountain, great round, whirl, tongue, wheel, whirligig, repel, roll, walk. Sounds for the newest moves are missing |
| Story 1 | **whole, from the title to the feast** (rooms 1.0 to 1.10; 1.9 the night market with three shops, 1.10 the mill wall with the Lamp Warden; 1.8 The nets: eel hands, Nerin joins; 1.7 The toll house: lancers, first duel; 1.6 The jetties: planks over water, Odo's compass, waves of 5, 9 and 12). `STORY.md` has all of them on paper, 71 minutes |
| Story 2 | **whole**: paper wood, the clearing of the Folded Stag, ink vaults, high stair, the roof with the Light Fisher and Ardith. Shorter than on paper (`BUILD-LOG.md` says what there is) |
| Foes | nibblers (three sizes, the old one), two flitters, lancer, eel hands, and folded ones: fox, crane, stag, blot |
| Bosses | toll keeper, Lamp Warden (end of story 1), Folded Stag, Light Fisher (end of story 2) |
| Two heroes | Remi, and Nerin from 1.8 on: one button changes them (`scripts/nerin_form.gd`), each with an own list of blows and 30 skills; the other walks along and fights |
| To come back for | letters C to S for every fight, Fight again, harder for twice the gold, 28 deeds |
| Around it | title, three saves, talk, jobs, bag, music, noises, voices; settings: volumes, letters, calm pictures, easy fights, hold, graphics (by itself, fine, middle, fast), 30 fps, speed shown, own buttons; page of all moves |
| Controllers | names of PlayStation, Xbox and Switch; the real game is played in a test with events of a controller |
| Phones | the picture is drawn smaller and made large and crisp again (`ActScaler`, `act_upscale.gdshader`); textures about 200 MB, the rest about 170 MB. What a fight needs is loaded behind the dark curtain (`MapWarm`); a slow machine lays his bones once a picture, not once a step (`PntSkin.thrifty`). Speed on real phones not measured by us: "Show the speed" tells pictures a second, size of the picture and milliseconds of reckoning |

## Added 26 December (session 2), and how it is made
- **Bodyguards** before each boss: `art/bailiff`, `huntsman`, `shutter_guard`, `rusthull`, duelists in `data/duel.json` (they borrow another's `poses.txt`), beats `guards` in `data/beats.json`; Rose heals before them and the boss.
- **Foes:** cinder, stilt, moon husk; big waves come in halves, at most eight at once (`map_waves.gd`). Five difficulties (`map_hard.gd`): 1 to 3 open, 4 and 5 won; 3 is the game as drawn, with help after repeated falls.
- **Items:** two potion slots (`map_quick.gd`: Q, R, a tap, a flick of the right stick), chests `V` in eleven rooms, loot that jumps out (`map_loot.gd`), Moll the seller and two jobs in story 2.
- **Feel:** a blow shows a white star, thrown ink and a squash (`map_impact.gd`), a red seal on a duelist who can be finished; a pencil health bar that loses its piece in chips.
- **Controller:** laid out as for a sword fight (`map_keys.gd` PADS, `map_game.gd` `_on_a_pad`; see GAME.md). Proof: `test_pad_use`, `test_map_pads`.
- **A fight's beginning:** a foe crouches and springs up when it first sees him, he spins his pencil (`map_impact.gd`, `map_waves.gd`).
- **Title and first page:** Remi sits, strolls, spins his pencil; the page plays a film recorded from the game (`tools/play/film.gd`, then `film.py`, then `FILM=folder build.sh`).

## Speed: what was found on a slowed-down browser, 25 December
- One picture sent about 480 small packets to the graphics card while he ran (dust, drops, strings of kites). `ActBatch` puts all of a node into one. **New effects use it, never draw_colored_polygon() or draw_line() in a loop.**
- Remi's bones are 60 % of the reckoning. On phones they are reckoned in every second step and shown halfway in the ones between (`PntBody.halves`); foes take turns (`PntSkin._takes_turns`).
- What a fight needs is loaded behind the dark curtain (`MapWarm`). 30, 60 or as many pictures as the screen: `ActScaler.paces`.
- Open: `test_remi_hands` is red since the combos (206 of 201 moves in part 1, similar in 2 to 4). Nothing was measured on a real phone.

## Dodge and dash
Roll at the last moment (13 steps before the blow can hit) = a perfect dodge, `scripts/remi_dodge.gd`: under a leaping bite, over a sweep or somebody large, aside from a thrust or a dive; slow motion, 12 mana, a sharper next stroke. Every new foe gets its line in `RemiDodge.WAYS`. Stick away from the nearest foe or down, and the roll: a flip backwards. `test_remi_dodge`, and `test_remi_air`: the air hangs on the pencil in each blow.

## Steps, in this order. Each one ends playable, tested, in a new build
| | Step | Done when |
|---|---|---|
| 1 | **Ferry Road:** 1.6 jetties (done), 1.7 toll house (done), 1.8 nets and eels (done), 1.9 mill wall. New foes: lancer, eel. The toll keeper as the first duel of the story | a bot plays from the title to 1.9, good and clumsy |
| 2 | **Rusthull** (1.10), first boss; the landing at night, first gear, shop | a person beats him in at most 6 tries, the good bot in 3 |
| 3 | **What brings one back:** achievements, ranks for each fight, the moves learned one after the other with practice goals, levels and gear that change how one fights, a list of what is still to find | each has a page; nothing has to be ground to finish the story |
| 4 | **Drowned Yard:** 1.11 to 1.14, new foes | as 1 |
| 5 | **Below, Old Gulp, the feast** (1.15 to 1.17): story 1 is whole | played by the owner from beginning to end: 50 to 75 minutes |
| 6 | **Demo:** story 1 up to Rusthull on itch.io; people who never saw it play it, we watch | what they stumble over is mended before story 2 |
| 7 | **Story 2**, in the same steps: Paper Wood and Folded Stag, Press, Stair and Ardith | as 5 |
| 8 | **Shops** | see below |

## Whose files
- **Remi's session (branch `claude/frog-game`):** everything that is there now, the rooms of the stories, bosses, kits.
- **Builder 2 in Ghost Code (branch `builder2/arena`, from `claude/frog-game`):** only new files `scenes/arena*`, `scripts/arena_*`, `data/arena*`, `tests/test_arena_*`, `handoff/ARENA.md`: waves, ranks, best times, training. Wishes for changes in other files go into that page.
- One place is changed by one builder only. Nobody pushes into another one's branch.

## A build
- Tests: `./make.sh test map_rules` (words choose files; `map_game` plays all of it).
- Project to open in Godot 4.7.2: `./make.sh project <folder outside the repository>`.
- Browser: `./make.sh web <folder>`; without the official templates put `tools/web/web_3d.zip` as `custom_template/release` into `export_presets.cfg` of the copy. The 2D one leaves Remi out. **All of it with its start page (Remi strolls in): `tools/play/build.sh <new folder>`**, 47 MB, the engine packed with gzip.
- Windows, macOS, Linux: presets are there, the official templates are needed. Android and iOS: no presets yet.
- The packed studio stays under 40 MB (`design/source/archive.test.js`): pictures and sounds that a command makes anew are left out of it by `.gitattributes`.

## Before the shops
- **Accounts are the owner's:** Steam (a fee for each game), Google Play (once), Apple (each year), itch.io (free). Look up today's prices and rules when it is time. Apple needs a Mac or a rented one to build and sign. A new personal account at Google has to test with real people first.
- **To say openly:** Steam asks whether pictures, words or code were made with AI. They were. It is answered truthfully.
- **To have:** name checked by somebody who knows the law, licence texts of Godot and the letters (`OFL`) in the game, age rating forms, a page on privacy (the game sends nothing anywhere), icons and pictures for each shop, a trailer from the real game.
- **To test by hand:** a real DualShock 4, an Xbox pad, a phone with 4 GB and one with 8 GB, an iPhone, a weak laptop. None of it is done yet.
- No name, place, line or tune of another game, also not in shop texts.
