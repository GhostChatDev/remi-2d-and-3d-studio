# The shelf: checked outside art and add-ons for games

Models, moves, shaders, pictures and add-ons by other people, free to use in games that are sold, cut down to what a game needs. `shelf.json` and the files in `items/` say the same for programs, with lines of code to use each item.

```
godot --headless -s tools/studio.gd -- shelf                       everything; "shelf water" searches; "shelf knight" shows how to use one, and a picture of it
godot --headless -s tools/studio.gd -- add knight ../my-game       copies it to art/shelf/knight of the game, with its licence, and thanks its maker in CREDITS.md
godot --headless -s tools/studio.gd -- add tilemap_dual ../my-game an add-on goes to addons/, its lines into project.godot; a start file and a test come with it
```

Both also work inside a game that the studio made, without the folder.

**What goes out with your game.** The MIT and OFL licences ask for one thing: their text must be in every copy. `add` writes all of it into `THIRD-PARTY.txt` at the top of the game and puts that file into the `include_filter` of every export. Leave both as they are. `CREDITS.md` is the short list for people; show it in the game if you can.

| | |
|---|---|
| ![A hall of the dungeon pieces: a knight fights a skeleton by torch light](demo/hall.png) | ![A garden with grass, trees, a lake, a flag and a force field](demo/garden.png) |
| ![A camp at night: fire, potions, a skeleton that burns away](demo/camp.png) | ![Pixel art with outline, dissolve, shockwave, blur, lights and a mirror of water](demo/side.png) |

**The biggest win: 95 moves of a real animator for our own people.** The bodies of the kit `rig` play them, with their own arms and legs, blending and all: `RigClips.add(ShfCarry.rig_clips(["1H_Melee_Attack_Chop"]))`. Another skeleton with human bones: `ShfFit`. `art/shelf/moves/MOVES.md` has the steps of every blow.

**In a 2D game** a body becomes pixels first: `shelf knight` prints the whole script for it (kit `sprite`), and test_add runs just these lines in a new game.

![Six moves on bodies of the kit rig](demo/people.png)

## Make it your own

Other games use these bodies too. As they come they look like a free pack; after ten lines nobody knows them again. In each pair below the left one is as it came (`demo/own.gd`):

![Three bodies as they came and made one's own](demo/own.png)

1. **Shape** first: it says most from far away. `body.shape({"head": 0.6, "legs": 2.1, "arms": 1.45, "torso": 1.25})`. The moves stay right.
2. **Colours**: `body.paint(ShfBody.recolored(picture, {Vector2i(3, 0): Color("33304a")}))`. A body has one picture of 8 x 4 fields; the list of what is painted with which field is in `shf_body.gd`. Take the few colours of your game, one of them strong.
3. **Things in the hands**: `hold([])`, then `give()` a weapon of `weapons`, `bone_weapons` or your own.
4. **Line and light**: `outline_3d` for a drawn look; a warm light from the front, a cool one from behind, little light from everywhere. In our trial glow washed out the whole picture in the Compatibility renderer: look before you keep it.
5. **Everything in one manner.** These bodies and the people of the kit `rig` do not live in the same world: choose one.

## What there is

<!-- made by tools/tables.gd -->
| Item | Kind | What | For | Picture | Licence | kB |
|---|---|---|---|---|---|---|
| `moves` | moves | 95 moves of a real animator: blows with one and two hands, bow, magic, walk, run, dodge, jump, hits, deaths, sitting; and scripts that know in which step a blow lands. | Any game with human bodies, 3D or baked to pixels. MOVES.md has the table. | [people](demo/people.png) | CC0-1.0 | 1384 |
| `knight` | body | A knight with a big head and plate, 7 weapons and shields in his hands to show or hide. | Hero or guard of a 3D adventure, dungeon or party game. | [own](demo/own.png) | CC0-1.0 | 373 |
| `rogue` | body | A hooded rogue with knives, two crossbows and a thing to throw. | Thief, scout, archer; with long legs and a small head quite another person. | [own](demo/own.png) | CC0-1.0 | 313 |
| `skeleton_warrior` | body | A skeleton in a helmet and a torn cloak; its weapons are in `bone_weapons`. | Foe that takes some blows; rises with Skeletons_Awaken_Floor. | [own](demo/own.png) | CC0-1.0 | 365 |
| `skeleton_minion` | body | A plain skeleton in a torn cloak. | The many foes that fall with one blow. | [camp](demo/camp.png) | CC0-1.0 | 317 |
| `bone_weapons` | props | Blade, axe, staff, crossbow, arrow and 3 shields of bone, rust and old wood. | For the skeletons. | [hall](demo/hall.png) | CC0-1.0 | 252 |
| `weapons` | props | 11 weapons and 4 shields: swords, dagger, axes, crossbows, arrow, staff, wand, spellbook. | For the bodies of the shelf and for bodies of your own; things to find in a chest. | [people](demo/people.png) | CC0-1.0 | 309 |
| `dungeon` | props | 45 pieces of a dungeon: walls, doorway, arches, floors, pillars, stairs, torches, banners, tables, barrels, chest, coins. All of them share one small picture. | Rooms of a 3D dungeon on a grid of 4 m; change dungeon_texture.png and the whole place changes. | [hall](demo/hall.png) | CC0-1.0 | 1736 |
| `outline_3d` | shader | The line of a comic around a 3D body, the same width on the screen near and far. | 3D games that shall look drawn; also to mark one thing (a colour, wider). | [own](demo/own.png) | MIT | 3 |
| `force_field` | shader | A shield of light honeycomb around a hero, bright where it touches the ground, with a ring from the place that was hit. | Shield, barrier before a boss door, safe zone. | [garden](demo/garden.png) | MIT | 6 |
| `dissolve_3d` | shader | A body burns away with glowing edges, from the feet up or everywhere; its shadow goes with it. | Death of a foe, teleport, a thing that is made (backwards). | [camp](demo/camp.png) | MIT | 4 |
| `water_3d` | shader | A lake or sea: colour by depth, bent view of what lies in it, waves, glitter of the sun, foam at the shore. | Any 3D place with water; one plane, no tiles. | [garden](demo/garden.png) | MIT | 6 |
| `flag` | shader | A flag in the wind with folds that take the light, a border and room for a sign. | Castles, camps, goals, ships. | [garden](demo/garden.png) | MIT | 5 |
| `liquid` | shader | A bottle with a glowing drink that swings when it is moved, with bubbles; made by code, any colour. | Potions, lamps, tanks in a laboratory; health as a real liquid. | [camp](demo/camp.png) | MIT | 8 |
| `fire` | shader | A camp fire of licking drawn flames with sparks and light; runs on phones (CPU particles). | Torches (scale 0.4), camps, burning things. | [camp](demo/camp.png) | MIT | 6 |
| `grass` | shader | A field of blades in gusts of wind that bends where somebody walks; one draw call. | Meadows in 3D adventures. | [garden](demo/garden.png) | MIT | 8 |
| `leaves` | shader | Trees and bushes of single leaves in the wind, any colour; one draw call for a crown. | Woods, gardens, cherry blossom, autumn. | [garden](demo/garden.png) | MIT | 8 |
| `outline_2d` | shader | A line of whole pixels around a sprite; the frame needs no empty edge. | Chosen, picked up, talking; a hero before a dark wall. | [side](demo/side.png) | MIT | 4 |
| `dissolve_2d` | shader | A sprite burns away in whole pixels with two colours of ember. | Death of a foe in a pixel game, a secret wall, a page of a letter. | [side](demo/side.png) | MIT | 4 |
| `water_2d` | shader | Water seen from the side that mirrors the world above it, with a moving edge and glints; pixel art or smooth. | Lakes, canals, wet ground in 2D games. | [side](demo/side.png) | MIT | 5 |
| `blur` | shader | The world goes soft, darker and a little grey behind a menu. | Pause, inventory, dialogue. | [side](demo/side.png) | MIT | 4 |
| `shockwave` | shader | A ring that runs over the screen and bends what lies behind it. | Explosion, heavy landing, parry; once in a while, not for every blow. | [side](demo/side.png) | MIT | 4 |
| `announcer` | sounds | A deep voice that announces a fight: rounds 1 to 5 and the final one, ready, fight, the numbers 1 to 10, winner, you win, you lose, time, tie, sudden death, game over, player 1 and 2, five modes. 38 calls, all equally loud. | A fighter or an arcade game with rounds and a clock. | [call_fight](art/shelf/announcer/call_fight.ogg) | CC0-1.0 | 530 |
| `band` | sounds | 17 real instruments in 4.8 MB, note by note: violins, violas, celli (held and short bows), double bass, horns, trombones, trumpets, oboe, harp, timpani, bells, big drums, a drum kit, electric bass, steel guitar. | Music that shall sound like people playing: a line of a tune names one (kit/sound: voice strings sample=res://art/shelf/band/violins). Only the baked tune goes into the game. | [celli](art/shelf/band/celli.vorbis) | CC0-1.0 | 4807 |
| `lights` | texture | 12 pictures of light: soft glows, stars, a glint, bursts of rays, a swirl, a sheet of dying sparks. | Glow behind a pickup, muzzle flash, magic, hits: white, so any colour; best added. | [side](demo/side.png) | CC0-1.0 | 253 |
| `voices` | sounds | Seven throats for fighters: two women, two men, an ogre, a troll and a giant, with 117 efforts, cries of pain and last cries (and a laugh for the beasts), all equally loud. | A hero or a foe that strikes, is struck and dies: one line per fighter, and it breathes, shouts and cries by the weight of the blow (kit/sound: SndShout.listen(hero, "mara")). | [heavy_1](art/shelf/voices/mara/heavy_1.ogg) | CC-BY-4.0 | 1068 |

All of it: 11.5 MB.

**Add-ons: code of others that a game may take along.** Every one was tried in Godot 4.7.2 twice, by two different hands. `add` copies it to `addons/`, writes its lines into `project.godot` and brings a start file of ours and a test; `shelf <name>` shows the traps and the code.

![The start files of all five at work](demo/addons.png)

| Add-on | What | Take it for | Not for | Beside our own kits | Licence | Files, kB |
|---|---|---|---|---|---|---|
| `tilemap_dual` | Ground, caves and shores whose tiles join by themselves with round corners, inside and outside; only 15 tiles to draw. | Caves, earth, islands, water edges and anything that is dug or built while the game runs, when the ground should look grown and not laid from blocks. | Castles, bricks and factories in 16 px (SprTiles of the kit `sprite`); ladders, spikes and planks (a second, plain TileMapLayer); sand that changes everywhere in each step (each changed cell costs 2 to 8 ms). | It looks at the corners too, so rock seems grown, mends the picture by itself when a cell changes, and takes the sheet of an artist. SprTiles has six finished places with planks, ladders, spikes and lamps. Both together work: ActMap for the walls, this for the picture. | MIT | 35, 84 |
| `state_charts` | States as a chart: parts that run side by side, ways that wait some seconds, guards, and back to where it was. Watchable in the editor. | The flow of a game with pause and back, doors, machines, puzzles and quest steps, and 3D bodies that do two things at once. | ActHero, ActFoe and fighters of our kits, which have their states in whole steps already; three or four states (a plain `match` is shorter); exact frame counts, because its waiting runs on the picture's clock. | We have no machine of states for menus, doors and quests. For blows ours are better: ActHero, ActFoe and FightSim count in whole steps and know what cancels what. | MIT | 88, 175 |
| `phantom_camera` | Cameras that follow, look at, frame a group or hang on an arm behind the hero, and blend softly from one to the next. | A 3D game with a third person or a look-at camera; soft blends between several cameras; a group of heroes in one picture with automatic zoom. | 2D pixel games and side action (ActCamera of the kit `action` knows whole pixels, rooms, shake); 2D and 3D cameras in one running scene, never; a 3D camera that must jump to a new place at once. | We have no camera kit for 3D (only war_camera.gd inside the example `warden`), no soft blends and no picture for a group. In 2D pixels ActCamera stays the better one. | MIT, two fonts OFL-1.1 | 95, 849 |
| `metroidvania_system` | Rooms on a map: changes the room at each door, draws the map of what was seen, keeps taken things taken, saves and loads. | A metroidvania or an adventure of about 10 or more rooms where the player needs a map and taken things must stay taken. | A few rooms side by side (ActCamera with rooms); a roguelite with new rooms in each run (38 §5-7); the proof that a castle can be finished (CasReach, 38 §3-4); a person who wants to draw the map in the editor. | Our kits have no map and no memory of taken things; the example `castle` has both as code of its own. Ours proves that a castle can be finished and makes new runs from a seed. Both together work: our hero and foes in its rooms. | MIT | 63, 228 |
| `dialogue_manager` | Talks written as plain text: answers, conditions, jumps, variables of the game, chance, translation; a tab in the editor for writers. | A game that lives from talk: many branches, a writer who does not program, several languages, or more than about 5,000 words. | A few lines, a sign or a shopkeeper (a small list of our own, 23 §1-4); scenes with walking and fighting (MonStory of the kit `rpg`); talk files from players or strangers, never: a talk file can run code. | A form that a writer can read and write, translation, chance, letters that appear one by one. Ours needs no plugin and no import, and its mistakes are louder. | MIT | 161, 647 |

**Only named, not here.** For special wishes; each has its commit in `shelf.json`. Read the licence first and ask the person before you download anything.

| Name | From, version | What | When | Licence |
|---|---|---|---|---|
| `limboai` | limbonaut/limboai v1.9.0 | Behaviour trees and state machines with an editor; compiled. | Foes with very many habits, made by somebody who works in the editor. Chapter 34 is enough for most games. | MIT (GitHub's record, not read by us) |
| `beehave` | bitbrain/beehave 2.9.4-dev | Behaviour trees made of nodes. | Tested and not taken: two of its icons are Font Awesome Pro (a paid licence), it needs four changed files, and `state_charts` does its job. | MIT for the code (read in a copy), two icons Font Awesome Pro, commercial |
| `terrain3d` | TokisanGames/Terrain3D v1.1.0-stable | Large 3D landscapes, painted in the editor; compiled. | An open world of kilometres. | MIT (GitHub's record, not read by us) |
| `netfox` | foxssake/netfox v1.49.12 | Online play with a server that has the last word. | Shooters and co-op with a server. Two players with rollback: our kit `net`. | MIT (GitHub's record, not read by us) |
| `gut` | bitwes/Gut v9.7.1 | A framework for tests. | A team that already uses it. Our kit `test` needs nothing else. | MIT (read in a copy) |
| `gdunit4` | godot-gdunit-labs/gdUnit4 v6.2.3 | A framework for tests that also drives scenes. | As above, with reports for a build server. | MIT (read in a copy) |
| `gdscript_toolkit` | Scony/godot-gdscript-toolkit 4.8.0 | gdformat and gdlint, needs Python. | Many hands on one code. | MIT (GitHub's record, not read by us) |
| `aseprite_wizard` | viniciusgerevini/godot-aseprite-wizard v9.8.0-4 | Brings Aseprite files into Godot; needs that program. | A person who draws in Aseprite. | MIT (GitHub's record, not read by us) |
| `smartshape2d` | SirRamEsq/SmartShape2D v3.3.1 | Curved painted ground, drawn in the editor. | Painted 2D worlds without tiles. | MIT (GitHub's record, not read by us) |
| `gloot` | peter-kish/gloot v3.0.2 | Inventories with weight, stacks and a grid. | Survival and loot games. | MIT (GitHub's record, not read by us) |
| `input_helper` | nathanhoad/godot_input_helper v4.7.0 | Knows which device is in the hand and what its buttons are called. | Games that show button pictures for every pad. | MIT (GitHub's record, not read by us) |
| `game_template` | Maaack/Godot-Game-Template v1.8.1-plugin | Menus, options, credits and a loader of scenes. | A game that needs the frame around it at once. | MIT (GitHub's record, not read by us) |
| `scatter` | HungryProton/scatter v0.1.0 | Spreads many props over a 3D ground, in the editor. | Woods and rocks set by a person. By code: ShfGrass and ShfLeaves of this shelf. | MIT (GitHub's record, not read by us) |
| `func_godot` | func-godot/func_godot_plugin 2025.12 | 3D levels from maps of TrenchBroom. | Old school shooters. | MIT (GitHub's record, not read by us) |
| `ldtk_importer` | heygleeson/godot-ldtk-importer 2.0.1 | Levels drawn in LDtk. | A person who draws levels there. | MIT (GitHub's record, not read by us) |
| `yati` | Kiamo2/YATI v2.2.10 | Levels drawn in Tiled. | A person who draws levels there. | MIT (GitHub's record, not read by us) |
| `better_terrain` | Portponky/better-terrain v4.1 | Terrain tiles that join by themselves. | 2D levels painted in the editor. | Unlicense (GitHub's record, not read by us) |
| `official_demos` | godotengine/godot-demo-projects 4.7-6ad6167 | The demos of the makers of Godot, one small folder for each subject. | How a part of the engine is meant to be used. | MIT (GitHub's record, not read by us) |
| `godot_ci` | abarichello/godot-ci v3.2.1 | A container that exports games on a build server. | Builds for every change. | MIT (GitHub's record, not read by us) |
| `godotsteam` | GodotSteam/GodotSteam v4.24 | The functions of Steam: achievements, friends, lobbies; compiled. | A game that goes to Steam. | unclear in GitHub's record |
<!-- up to here -->

**The rule.** Nothing gets on the shelf without a licence file in its folder, a source in `sources.json` whose licence somebody read at that very commit, and a look at it in the game's own renderer. Taken are CC0-1.0, MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, OFL-1.1 (letters) and CC-BY-4.0, which wants a full credit line: `"Title" by Maker (https://...), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), changed by us: what`. Nothing with NC, nothing "free for personal use", nothing without a licence. `tests/test_shelf.gd` turns red, and `add` refuses such an item.

**An item as its own file.** `items/<name>.json` holds one entry with the fields of `shelf.json`; `items/lights.json` is an example. Nothing else has to be touched to put something on the shelf, so several people can do it at once.

| Field | What |
|---|---|
| `name`, `kind` | the folder `art/shelf/<name>/`; `body`, `people`, `moves`, `props`, `shader`, `texture`, `sounds` or `letters` |
| `says`, `when` | what it is, and for which game; one or two sentences, `shelf <words>` searches them |
| `look`, `shown_by` | a picture in this folder, and the script that makes it (from the studio's folder; left out: the `.gd` beside the picture). Sounds may have `hear`, a file to listen to, instead |
| `licence`, `licence_file` | one of the list above; the file in the item, left out: `LICENSE.txt` |
| `credit`, `from`, `commit` | the thanks as a player shall read them, `owner/repository`, the whole commit |
| `also` | more makers: a list of `{"credit", "licence_file"}`, and `licence`, `from`, `commit` where they differ |
| `needs`, `kits` | other items that come along; kits of the studio without which it is of no use (then its own `tests/test_<name>.gd` tries its lines) |
| `use` | 3 to 8 lines of code that run as they stand |
| `pack` or `made_by` | where the files come from: `{"<clone>/<file>": "<file here>"}`, copied by `tools/pack.gd` as they are, or the command that makes them |
| `files`, `size_kb` | written by `tools/tables.gd`; folders inside an item are fine |

**This folder is a small Godot project** laid out like a game: an item lies in `art/shelf/<item>/` here and in every game, so its paths are the same in both. `tools/pack.gd` makes the models again from their sources, `tools/tables.gd` makes the tables (a test fails when they are old), `tools/photo.gd` and `tools/addon_photo.gd` take the pictures, `../proof/run-tests.sh shelf` runs the tests.

**What was looked at.** Every scene in `demo/` in the Compatibility renderer of Godot 4.7.2, on the desktop and as a web build in Chrome (WebGL 2), both without a graphics card. `tests/test_pictures.gd` changes every number of every shader and looks whether the picture changes; the same was run once in Chrome. Not yet: a phone, a real graphics card (speed!), the Forward+ and Mobile renderers. Do that in your game before you ship.

**An add-on** lies in `addons/<item>/`, laid out like a game too, and hidden from this project by `.gdignore`, so that none of its classes is here twice:

- `addons/<Folder>/` is the code of others, byte for byte as at the commit in `shelf.json`; `SHA256SUMS` proves it without a clone (`tests/test_addons.gd`). A changed line stands in `changed` and in `CHANGED.md` beside the licence, a file we put in stands in `added`. Never mend it in a game: say what is wrong, or do without.
- `game/<item>/` is our start file. It belongs to the game from then on: change it as you like.
- `tests/test_<item>.gd` plays the start file in the game. When it turns red, a new Godot or a change of yours broke the add-on.

`add` never writes over a file or a setting of the game, says every line that it wrote, and does nothing when the add-on is there already. `check` imports `addons/`, but neither reads nor tests it. Choose in this order: our kit if it does the job, then an add-on of the shelf, then one that is only named.

A newer version: put the folder of the new commit in place of the old one, `sha256sum` of the files as they lie in git into `SHA256SUMS`, tag and commit into `shelf.json`, then `tools/tables.gd` and `tests/test_add_addon.gd`, which makes a real game with all of them.
