# Remi Game Studio 🐸

A game launcher and a game studio for Godot. The games we made, the studio in your browser and the templates are on [remi.ghostchat.tech](https://remi.ghostchat.tech).

A handbook that turns Ghost Code into a small 2D and 3D game studio: one Ghost Code project, used for every game you make in Godot 4 (Steam, Android, iOS and Web, with controller support). Each game gets its own repo; the studio stays the same.

**You go on with building the studio?** [HANDOFF.md](HANDOFF.md) first.

**The plan and how far we are:** [PLAN.md](PLAN.md). **Remi Game Studio on the web:** [REMI-STUDIO.md](REMI-STUDIO.md).

**Start here:** [00-START-HERE.md](00-START-HERE.md). Paste [PROJECT-INSTRUCTIONS.md](PROJECT-INSTRUCTIONS.md) into the project's Instructions box and add files 00 to 44, AGENTS.md and CONTENTS.md as project files.

**Start a new game with one command.** It needs Godot 4.7, and once Node 18 and git, and is written for Windows, macOS and Linux (tried on Linux only). In this folder, with the way to your Godot program in place of `godot` (on Windows the `_console.exe`):

```
node get-tools.mjs
godot --headless -s tools/studio.gd -- new side-action ../my-game "My Game"
```

About 15 seconds later `../my-game` holds a small whole game: a gray room, a hero who runs, jumps, dashes and cuts, a foe, sound, menus, exports and tests. The folder may also be a repository that GitHub just made: its README, licence and .gitignore stay. Play it with `godot --path ../my-game`, then tell your AI what it shall become.

**Another kind of 2D game?** [48](48-2D-GAME-PLANS.md) has a plan with a ready prompt for 44 kinds. Many begin with `new blank` (an empty 2D game that runs) or `new platform` (run and jump, nobody fights). And 3D helps 2D: `tools/pictures/sprites.mjs` turns a 3D body into flat pictures, pixel or painted, from all sides.

**How to get it whole.** "Download ZIP" on GitHub, and an AI app that opens this repository that way, get all chapters, the website, the games and the starts, without the example pictures of `design/`, the pictures and sounds of the example games, and the tools and kits, which `node get-tools.mjs` brings. `git clone` gets everything, and only there the example games run.

**In a browser: Remi Game Studio** ([web/remi](web/remi)). Remi the frog, a game that runs at once, and seven tools that change it while one plays. What was chosen there comes here as one small file: `new side-action ../my-game "My Game" from=remi.json` makes the whole Godot project of it; so does one tap in its "Keep".

**In a browser: Ice Blade** ([web/blade](web/blade)). A small blade action game in plain HTML, without Godot, with a panel that changes it. It is not on the live site: serve the folder yourself (`python3 -m http.server 8000 --directory web/blade`).

**Where the tools are.** This repository holds the website, the games, the templates and the handbook. The tools and kits live in [Remi Studio Light](https://github.com/GhostChatDev/remi-studio-light), which alone has the server for AI apps; `node get-tools.mjs` lays one fixed version of it into place here. Nothing builds or tests before that.

**[Connect Remi Studio Light to your AI app](https://remi.ghostchat.tech/connect/)** (Claude Code, Claude Desktop, Cursor, Codex, Gemini CLI, VS Code, Windsurf), for games in any folder: `curl -fsSL https://remi.ghostchat.tech/connect.js | node - claude-code` ([what it does](https://github.com/GhostChatDev/remi-studio-light/blob/main/tools/godot/README.md#for-every-folder-on-this-computer-one-line)).

**For an AI (Ghost Code, Claude Code, Codex, Cursor and others):** start at [AGENTS.md](AGENTS.md). It names the few sections to read for each kind of game and each job; [CONTENTS.md](CONTENTS.md) gives the lines and size of every section. Never read everything.

## The arcade

[proof/arcade](proof/arcade) shows what this studio can build: the rules, timing, camera and contact of the great fighting and action games. Nine entries, one project, shared kits. Only the mechanics are inspired by games everybody knows; all names, people, pictures and sounds are our own and made by code.

| | | |
|---|---|---|
| <img src="design/arcade/arena-tide-temple.png" width="260" alt="Last Lantern"><br><b>Last Lantern</b> (`games/arena`)<br>3D fighter. Four fighters and a last one, three stages, side steps, strings and juggles. Lessons, and online by address.<br>Light your lantern once a round: ten seconds in which your blows get through. | <img src="design/arcade/street-glassworks.png" width="260" alt="Lantern Row"><br><b>Lantern Row</b> (`games/street`)<br>2D fighter in big pixels. Four rivals, three streets, fireballs, cancels and supers. Lessons, combos to try, online by address.<br>Every fighter has more than 400 pictures, baked from a 3D body by code. | <img src="design/arcade/rungun-train.png" width="260" alt="Brass and Boots"><br><b>Brass and Boots</b> (`games/rungun`)<br>Run-and-gun for one or two. A marching band against an army that bans music.<br>Six guns, five parts, machines that lose their pieces, a lot of nonsense. |
| <img src="design/arcade/blade-foundry.png" width="260" alt="Emberline"><br><b>Emberline</b> (`games/blade`)<br>Fast blade action. Dash, wall kick, air combos, ranks from D to S.<br>Four wardens, each weak to another one's skill, and ten trials. | <img src="design/arcade/castle-doorman.png" width="260" alt="Lowcandle House"><br><b>Lowcandle House</b> (`games/castle`)<br>A castle to explore, 40 rooms, and the Turning House: a new run from every seed.<br>A test proves that 1,000 of 1,000 runs can be finished. | <img src="design/arcade/monsters-battle.png" width="260" alt="Murmur Vale"><br><b>Murmur Vale</b> (`games/monsters`)<br>Monster RPG. 18 creatures that you win with songs, 12 maps, a whole short story.<br>Balanced by 2,156 battles that the computer plays in under a minute. |
| <img src="design/arcade/warden-sail.png" width="260" alt="Hollow Tor"><br><b>Hollow Tor</b> (`games/warden`)<br>3D sword adventure on a small island. Blade, roll, parry, a sail in the wind.<br>Foes find their way, warn, and only two attack at once. | <img src="design/arcade/net-duel-far-end.png" width="260" alt="Long Line"><br><b>Long Line</b> (`games/net_duel`)<br>A duel on a bad line you can switch, to try rollback. And *Haul*: one to four people carry one heavy coil.<br>Tested with several programs on one machine, not over the internet. | <img src="design/arcade/feel-room.png" width="260" alt="Feel Room"><br><b>Feel Room</b> (`games/feel_room`)<br>The training room of the 2D action kit: four heroes, all numbers on the screen.<br>Not a game. Go there first when you build your own hero. |

**Play:** open the folder `proof/arcade` in Godot 4.7 and press play. The first screen lists all games; the keys are shown before the first time.

- **Learn:** both fighters have lessons, *Lantern Row* also combos to try.
- **Online:** *Last Lantern*, *Lantern Row* and *Long Line*, two people, by address, in the same house or with an open port ([35](35-ONLINE-PLAY.md)). Not in a browser.
- **Touch:** on a phone, or with the first touch, buttons appear. The code is in `proof/arcade/kit/touch`.
- **Builds:** `proof/build.sh <folder outside the repository>` makes web, Windows, macOS and Linux. It needs Godot's export templates. Rules for builds stand at the end of [CONTRACT.md](proof/arcade/CONTRACT.md).

**Test:** `proof/run-tests.sh` runs everything, `proof/run-tests.sh castle` only one game. You need `godot` on the PATH. How it works is in [41](41-TESTING-GAMES-WITH-BOTS.md).

**Make your own:** choose a recipe in [42](42-ARCADE-RECIPES.md). What was learned stands in chapters 32 to 41.

**What is not proven:** computer players tried these games, people didn't. So whether they feel right in the hand is still open. No real controller, no phone, no graphics card, no internet line, and nobody has heard the sounds.

## Play the 3D proof game

[proof/relay-yard](proof/relay-yard) is a small, complete 3D game made only with this handbook: a yard by the sea, a keeper, a choice and three endings. Models, sounds and music are all made by code. Open the folder in Godot 4.7 and press play.

| | |
|---|---|
| <img src="design/proof/relay-yard-01-title.webp" width="400" alt="Relay Yard, the title screen at evening"> | <img src="design/proof/relay-yard-02-gate-at-night.webp" width="400" alt="Relay Yard, the gate lamp at night"> |
| <img src="design/proof/relay-yard-03-ending-sent.webp" width="400" alt="Relay Yard, the light was sent to the boat"> | <img src="design/proof/relay-yard-04-ending-kept.webp" width="400" alt="Relay Yard, the light was kept in the yard"> |

## Play the 2D proof game

[proof/ember-post](proof/ember-post) is one level of a side-view platformer in the silhouette style: a fox carries five embers to the last lamp while evening turns to night. Everything is drawn with shapes. The whole level is six lines of text in `scripts/level.gd`. A test bot finishes it with real button presses in about 30 seconds.

| | |
|---|---|
| <img src="design/proof/ember-post-01-title.webp" width="400" alt="Ember Post, the title at evening"> | <img src="design/proof/ember-post-02-jump.webp" width="400" alt="Ember Post, the fox jumps with two embers"> |
| <img src="design/proof/ember-post-03-sweeper.webp" width="400" alt="Ember Post, a sweeper with a red light"> | <img src="design/proof/ember-post-04-last-lamp.webp" width="400" alt="Ember Post, the last lamp is lit at night"> |

## What is inside

| File | What it is for |
|---|---|
| [00-START-HERE.md](00-START-HERE.md) | Setup, how to make a game, golden rules |
| [01-GAME-BRIEF-TEMPLATE.md](01-GAME-BRIEF-TEMPLATE.md) | The form for each new game |
| [02-GENRES.md](02-GENRES.md) | 33 genres: feeling, core loop, numbers, mistakes, how to build each in Godot |
| [03-ART-STYLES.md](03-ART-STYLES.md) | 28 art styles: sizes, palettes, outlines, picture prompts, which style suits which genre |
| [04-FEEL-AND-MOTION.md](04-FEEL-AND-MOTION.md) | Game feel with numbers |
| [05-SOUND.md](05-SOUND.md) | Sound effects, music, mixing |
| [06-STORY-AND-WORLD.md](06-STORY-AND-WORLD.md) | Story shapes, characters, world bible |
| [07-BUILD-PLAN.md](07-BUILD-PLAN.md) | Steps 0 to 16, each with a ready prompt |
| [08-GODOT-TECH.md](08-GODOT-TECH.md) | Folders, scenes, input, saves, exports |
| [09-SHIP-CHECKLIST.md](09-SHIP-CHECKLIST.md) | What Steam, the App Store and Google Play need |
| [10-ORIGINALITY-AND-SAFETY.md](10-ORIGINALITY-AND-SAFETY.md) | Style vs copy, AI art, licences, fair money |
| [11-LEVEL-DESIGN.md](11-LEVEL-DESIGN.md) | Teaching without words, pacing, difficulty, level checklist |
| [12-UI-HUD-AND-MENUS.md](12-UI-HUD-AND-MENUS.md) | HUDs, menus, controller focus, button prompts, scaling, languages |
| [13-ASSET-PIPELINE.md](13-ASSET-PIPELINE.md) | Folders, names, sprite sheets, import settings, credits |
| [14-PLAYTEST-AND-BALANCE.md](14-PLAYTEST-AND-BALANCE.md) | Running playtests, balancing with numbers |
| [15-ACCESSIBILITY.md](15-ACCESSIBILITY.md) | Remapping, colour-blind safety, subtitles, assists |
| [16-STORE-PAGE-AND-TRAILER.md](16-STORE-PAGE-AND-TRAILER.md) | Store page, trailer shot list, demo, launch week |
| [17-GAME-IDEAS.md](17-GAME-IDEAS.md) | 30 original small game pitches |
| [18-GAME-RECIPES.md](18-GAME-RECIPES.md) | 6 full game plans: mechanics, numbers, art, sound, build order and a ready prompt |
| [19-CHARACTER-AND-ANIMATION-SHEETS.md](19-CHARACTER-AND-ANIMATION-SHEETS.md) | Character sheets, turnarounds, pose and animation sheets |
| [20-3D-FOUNDATIONS.md](20-3D-FOUNDATIONS.md) | 3D space only: metres, axes, scenes and collision layers, measured in the proof game |
| [21-3D-MOVEMENT-AND-CAMERA.md](21-3D-MOVEMENT-AND-CAMERA.md) | 3D space only: input, gravity, a 1.2 m jump, slopes, camera limits, sensitivity, reduced motion |
| [22-STORY-BIBLE-AND-QUESTS.md](22-STORY-BIBLE-AND-QUESTS.md) | 2D and 3D: theme, character arcs, villains, quests, side stories, and one full story bible filled in |
| [23-DIALOGUE-AND-CUTSCENES.md](23-DIALOGUE-AND-CUTSCENES.md) | 2D and 3D: writing lines, choices that matter, the working dialogue system, 3D cutscene cameras, voice, translation |
| [24-ART-DIRECTION.md](24-ART-DIRECTION.md) | 2D and 3D: five decisions, squint tests, colour script, key picture, the 3D style lock |
| [25-3D-ART-STYLES.md](25-3D-ART-STYLES.md) | 12 3D art styles, each a real Godot screenshot of the same scene |
| [26-3D-MODELS-AND-MATERIALS.md](26-3D-MODELS-AND-MATERIALS.md) | 3D models and materials: where models come from, sizes, budgets, textures, import, licences |
| [27-3D-LIGHT-AND-EFFECTS.md](27-3D-LIGHT-AND-EFFECTS.md) | 3D light and effects: sun, night, fog, lamps, particles, screen effects, with numbers |
| [28-3D-CHARACTERS-AND-ANIMATION.md](28-3D-CHARACTERS-AND-ANIMATION.md) | 3D characters and animation: parts or bones, feet that do not slide, blending, small life |
| [29-3D-GENRES-AND-LEVELS.md](29-3D-GENRES-AND-LEVELS.md) | 3D genres and levels: 12 kinds of 3D game, sizes in metres, leading the player |
| [30-3D-INTERFACE-SOUND-AND-SPEED.md](30-3D-INTERFACE-SOUND-AND-SPEED.md) | 3D interface, sound and speed: HUD in 3D, sound with a place, quality settings |
| [31-3D-GAME-RECIPES.md](31-3D-GAME-RECIPES.md) | 3D game recipes: 4 complete plans that start from the proof game |
| [32-FIGHTING-GAME-RULES.md](32-FIGHTING-GAME-RULES.md) | Steps, frame data, guard, throws, juggles, reading buttons, balance by machines |
| [33-3D-FIGHTING-GAMES.md](33-3D-FIGHTING-GAMES.md) | Camera, side steps, bodies with bones, contact, stages, what a big studio has that we don't |
| [34-COMPUTER-OPPONENTS.md](34-COMPUTER-OPPONENTS.md) | Slow eyes, habits, five levels, attack tokens, fair warnings, walking foes in 3D |
| [35-ONLINE-PLAY.md](35-ONLINE-PLAY.md) | Rollback, replays, co-op with one host, what the real internet still needs |
| [36-2D-ACTION-KIT.md](36-2D-ACTION-KIT.md) | Four heroes as numbers, dash, freeze, shake, foes that warn, bosses as data |
| [37-RUN-AND-GUN-AND-BLADE-ACTION.md](37-RUN-AND-GUN-AND-BLADE-ACTION.md) | Weapons, waste of animation, bosses that break apart, ranks, trials |
| [38-CASTLES-AND-RUNS.md](38-CASTLES-AND-RUNS.md) | Room graph, gates, proof that it can be finished, seeds, synergies |
| [39-MONSTER-RPG.md](39-MONSTER-RPG.md) | Rules, balance by thousands of battles, maps and stories as data, legal care |
| [40-BAKED-SPRITES-AND-RETRO-SOUND.md](40-BAKED-SPRITES-AND-RETRO-SOUND.md) | Pixel sheets from 3D bodies, palettes, backgrounds, chip sound, tunes as text |
| [41-TESTING-GAMES-WITH-BOTS.md](41-TESTING-GAMES-WITH-BOTS.md) | Bots that play to the end and look at the camera, breaking things on purpose, one test runner |
| [42-ARCADE-RECIPES.md](42-ARCADE-RECIPES.md) | 8 plans that start from the tested kits in proof/arcade |
| [43-HERO-FROM-PICTURES.md](43-HERO-FROM-PICTURES.md) | One picture of a hero, cut by Python into pieces that do every move |
| [44-GODOT-TOOLS-FOR-AI.md](44-GODOT-TOOLS-FOR-AI.md) | The tools in tools/godot: which one when, the working loop of an AI, what not to believe |
| [45-PAINTED-DUEL-FORMULA.md](45-PAINTED-DUEL-FORMULA.md) | The formula of a whole painted duel adventure: duels won by balance, crowds, two heroes, the first minute, all with numbers |
| [47-PAINT-TO-3D-AND-PIXEL.md](47-PAINT-TO-3D-AND-PIXEL.md) | One painted figure as a 3D file with bones and moves, or as pixel art: the formulas and two tools |
| [48-2D-GAME-PLANS.md](48-2D-GAME-PLANS.md) | A plan with a ready prompt for each of 44 kinds of 2D games, from tower defense and farming to cards, quizzes and puzzles |

## The 33 genres

Every picture is an invented screenshot: our own characters, names and HUD, drawn with code. Some genres have a second picture in another style (see 02).

|   |   |   |
|---|---|---|
| <a href="design/genres/01-precision-platformer.webp"><img src="design/genres/01-precision-platformer.webp" width="260" alt="Precision platformer"></a><br><b>1. Precision platformer</b> | <a href="design/genres/02-metroidvania.webp"><img src="design/genres/02-metroidvania.webp" width="260" alt="Metroidvania"></a><br><b>2. Metroidvania</b> | <a href="design/genres/03-action-roguelite.webp"><img src="design/genres/03-action-roguelite.webp" width="260" alt="Action roguelite"></a><br><b>3. Action roguelite</b> |
| <a href="design/genres/04-run-and-gun.webp"><img src="design/genres/04-run-and-gun.webp" width="260" alt="Run-and-gun"></a><br><b>4. Run-and-gun</b> | <a href="design/genres/05-beat-em-up.webp"><img src="design/genres/05-beat-em-up.webp" width="260" alt="Beat-'em-up"></a><br><b>5. Beat-'em-up</b> | <a href="design/genres/06-shmup.webp"><img src="design/genres/06-shmup.webp" width="260" alt="Shoot-'em-up (shmup)"></a><br><b>6. Shoot-'em-up (shmup)</b> |
| <a href="design/genres/07-endless-runner.webp"><img src="design/genres/07-endless-runner.webp" width="260" alt="Endless runner / auto-runner"></a><br><b>7. Endless runner / auto-runner</b> | <a href="design/genres/08-kart-racing.webp"><img src="design/genres/08-kart-racing.webp" width="260" alt="Kart or combat racing (2D: top-down or side view)"></a><br><b>8. Kart or combat racing (2D: top-down or side view)</b> | <a href="design/genres/09-puzzle-platformer.webp"><img src="design/genres/09-puzzle-platformer.webp" width="260" alt="Puzzle-platformer"></a><br><b>9. Puzzle-platformer</b> |
| <a href="design/genres/10-horror-platformer.webp"><img src="design/genres/10-horror-platformer.webp" width="260" alt="Atmospheric horror platformer"></a><br><b>10. Atmospheric horror platformer</b> | <a href="design/genres/11-top-down-adventure.webp"><img src="design/genres/11-top-down-adventure.webp" width="260" alt="Top-down action-adventure"></a><br><b>11. Top-down action-adventure</b> | <a href="design/genres/12-tower-defense.webp"><img src="design/genres/12-tower-defense.webp" width="260" alt="Tower defense"></a><br><b>12. Tower defense</b> |
| <a href="design/genres/13-farming-life-sim.webp"><img src="design/genres/13-farming-life-sim.webp" width="260" alt="Farming / life sim"></a><br><b>13. Farming / life sim</b> | <a href="design/genres/14-deckbuilder.webp"><img src="design/genres/14-deckbuilder.webp" width="260" alt="Deckbuilder roguelike"></a><br><b>14. Deckbuilder roguelike</b> | <a href="design/genres/15-fighting-game.webp"><img src="design/genres/15-fighting-game.webp" width="260" alt="Fighting game (2D, 1 vs 1)"></a><br><b>15. Fighting game (2D, 1 vs 1)</b> |
| <a href="design/genres/16-physics-puzzle.webp"><img src="design/genres/16-physics-puzzle.webp" width="260" alt="Physics puzzle"></a><br><b>16. Physics puzzle</b> | <a href="design/genres/17-survivors-like.webp"><img src="design/genres/17-survivors-like.webp" width="260" alt="Survivors-like (bullet heaven)"></a><br><b>17. Survivors-like (bullet heaven)</b> | <a href="design/genres/18-twin-stick-shooter.webp"><img src="design/genres/18-twin-stick-shooter.webp" width="260" alt="Twin-stick shooter"></a><br><b>18. Twin-stick shooter</b> |
| <a href="design/genres/19-stealth.webp"><img src="design/genres/19-stealth.webp" width="260" alt="Stealth"></a><br><b>19. Stealth</b> | <a href="design/genres/20-tactics-rpg.webp"><img src="design/genres/20-tactics-rpg.webp" width="260" alt="Tactics RPG (grid, turn-based)"></a><br><b>20. Tactics RPG (grid, turn-based)</b> | <a href="design/genres/21-party-rpg.webp"><img src="design/genres/21-party-rpg.webp" width="260" alt="Party RPG (turn-based party battles)"></a><br><b>21. Party RPG (turn-based party battles)</b> |
| <a href="design/genres/22-rhythm-action.webp"><img src="design/genres/22-rhythm-action.webp" width="260" alt="Rhythm action"></a><br><b>22. Rhythm action</b> | <a href="design/genres/23-tile-matching-puzzle.webp"><img src="design/genres/23-tile-matching-puzzle.webp" width="260" alt="Tile-matching puzzle (match-3 / falling blocks)"></a><br><b>23. Tile-matching puzzle (match-3 / falling blocks)</b> | <a href="design/genres/24-city-builder.webp"><img src="design/genres/24-city-builder.webp" width="260" alt="City builder / management"></a><br><b>24. City builder / management</b> |
| <a href="design/genres/25-visual-novel.webp"><img src="design/genres/25-visual-novel.webp" width="260" alt="Visual novel / narrative adventure"></a><br><b>25. Visual novel / narrative adventure</b> | <a href="design/genres/26-arcade-sports.webp"><img src="design/genres/26-arcade-sports.webp" width="260" alt="Arcade sports"></a><br><b>26. Arcade sports</b> | <a href="design/genres/27-co-op-party.webp"><img src="design/genres/27-co-op-party.webp" width="260" alt="Co-op party game"></a><br><b>27. Co-op party game</b> |
| <a href="design/recipes/04-side-view-tactics-shooter.webp"><img src="design/recipes/04-side-view-tactics-shooter.webp" width="260" alt="Side-view tactics shooter"></a><br><b>28. Side-view tactics shooter</b> | <a href="design/genres/29-creature-collector-rpg.webp"><img src="design/genres/29-creature-collector-rpg.webp" width="260" alt="Creature-collecting RPG"></a><br><b>29. Creature-collecting RPG</b> | <a href="design/genres/30-studio-management-sim.webp"><img src="design/genres/30-studio-management-sim.webp" width="260" alt="Studio / business management sim"></a><br><b>30. Studio / business management sim</b> |
| <a href="design/genres/31-2d-soulslike.webp"><img src="design/genres/31-2d-soulslike.webp" width="260" alt="2D soulslike"></a><br><b>31. 2D soulslike</b> | <a href="design/genres/32-survival-scavenger.webp"><img src="design/genres/32-survival-scavenger.webp" width="260" alt="Survival scavenger"></a><br><b>32. Survival scavenger</b> | <a href="design/genres/33-arena-bomber-2-5d.webp"><img src="design/genres/33-arena-bomber-2-5d.webp" width="260" alt="Arena bomber (2.5D)"></a><br><b>33. Arena bomber (grid maze bombs)</b> |
| <a href="design/genres/33-arena-bomber-retro-pixel.webp"><img src="design/genres/33-arena-bomber-retro-pixel.webp" width="260" alt="Arena bomber, retro 16-bit pixel"></a><br><b>33. Arena bomber, retro pixel (stage mode)</b> |  |  |

## The 28 art styles

Styles 1 to 20 and 22 to 24 show the same scene (a wanderer with a lantern, a fox, a ruined tower at dusk), so you can compare them side by side. Styles 21 and 25 to 28 show their own scene, because a top-down camera, a cutaway room or a fight shows them better.

|   |   |   |
|---|---|---|
| <a href="design/styles/01-16-bit-pixel.webp"><img src="design/styles/01-16-bit-pixel.webp" width="260" alt="16-bit pixel art"></a><br><b>1. 16-bit pixel art</b> | <a href="design/styles/02-32-bit-pixel.webp"><img src="design/styles/02-32-bit-pixel.webp" width="260" alt="32-bit pixel art (detailed pixel)"></a><br><b>2. 32-bit pixel art (detailed pixel)</b> | <a href="design/styles/03-low-res-pixel-horror.webp"><img src="design/styles/03-low-res-pixel-horror.webp" width="260" alt="Low-res pixel horror"></a><br><b>3. Low-res pixel horror</b> |
| <a href="design/styles/04-hand-drawn-cartoon-hd.webp"><img src="design/styles/04-hand-drawn-cartoon-hd.webp" width="260" alt="Hand-drawn cartoon (HD)"></a><br><b>4. Hand-drawn cartoon (HD)</b> | <a href="design/styles/05-90s-cartoon-thick-outlines.webp"><img src="design/styles/05-90s-cartoon-thick-outlines.webp" width="260" alt="90s cartoon, thick outlines"></a><br><b>5. 90s cartoon, thick outlines</b> | <a href="design/styles/06-cut-out-vector-puppet.webp"><img src="design/styles/06-cut-out-vector-puppet.webp" width="260" alt="Cut-out / vector puppet"></a><br><b>6. Cut-out / vector puppet</b> |
| <a href="design/styles/07-silhouette.webp"><img src="design/styles/07-silhouette.webp" width="260" alt="Silhouette"></a><br><b>7. Silhouette</b> | <a href="design/styles/08-neon-synthwave.webp"><img src="design/styles/08-neon-synthwave.webp" width="260" alt="Neon / synthwave"></a><br><b>8. Neon / synthwave</b> | <a href="design/styles/09-painterly-watercolor.webp"><img src="design/styles/09-painterly-watercolor.webp" width="260" alt="Painterly / watercolor"></a><br><b>9. Painterly / watercolor</b> |
| <a href="design/styles/10-chibi-cute.webp"><img src="design/styles/10-chibi-cute.webp" width="260" alt="Chibi / cute"></a><br><b>10. Chibi / cute</b> | <a href="design/styles/11-pre-rendered-3d-sprites.webp"><img src="design/styles/11-pre-rendered-3d-sprites.webp" width="260" alt="Pre-rendered 3D sprites (Blender bake)"></a><br><b>11. Pre-rendered 3D sprites (Blender bake)</b> | <a href="design/styles/12-ink-brush-and-paper.webp"><img src="design/styles/12-ink-brush-and-paper.webp" width="260" alt="Ink (brush and paper)"></a><br><b>12. Ink (brush and paper)</b> |
| <a href="design/styles/13-4-colour-handheld-pixel.webp"><img src="design/styles/13-4-colour-handheld-pixel.webp" width="260" alt="4-colour handheld pixel"></a><br><b>13. 4-colour handheld pixel</b> | <a href="design/styles/14-isometric-pixel.webp"><img src="design/styles/14-isometric-pixel.webp" width="260" alt="Isometric pixel art"></a><br><b>14. Isometric pixel art</b> | <a href="design/styles/15-papercraft.webp"><img src="design/styles/15-papercraft.webp" width="260" alt="Papercraft"></a><br><b>15. Papercraft</b> |
| <a href="design/styles/16-flat-geometric.webp"><img src="design/styles/16-flat-geometric.webp" width="260" alt="Flat geometric"></a><br><b>16. Flat geometric</b> | <a href="design/styles/17-comic-halftone.webp"><img src="design/styles/17-comic-halftone.webp" width="260" alt="Comic book / halftone"></a><br><b>17. Comic book / halftone</b> | <a href="design/styles/18-rubber-hose-1930s.webp"><img src="design/styles/18-rubber-hose-1930s.webp" width="260" alt="Rubber-hose 1930s cartoon"></a><br><b>18. Rubber-hose 1930s cartoon</b> |
| <a href="design/styles/19-woodblock-print.webp"><img src="design/styles/19-woodblock-print.webp" width="260" alt="Woodblock print"></a><br><b>19. Woodblock print</b> | <a href="design/styles/20-low-poly-flat.webp"><img src="design/styles/20-low-poly-flat.webp" width="260" alt="Low-poly flat"></a><br><b>20. Low-poly flat</b> | <a href="design/styles/21-retro-modern-arcade-hd.webp"><img src="design/styles/21-retro-modern-arcade-hd.webp" width="260" alt="Retro-modern arcade HD"></a><br><b>21. Retro-modern arcade HD</b> |
| <a href="design/styles/22-3d-to-pixel.webp"><img src="design/styles/22-3d-to-pixel.webp" width="260" alt="3D-to-pixel"></a><br><b>22. 3D-to-pixel</b> | <a href="design/styles/23-painted-hd-action.webp"><img src="design/styles/23-painted-hd-action.webp" width="260" alt="Painted HD action"></a><br><b>23. Painted HD action</b> | <a href="design/styles/24-steampunk-cartoon-hd.webp"><img src="design/styles/24-steampunk-cartoon-hd.webp" width="260" alt="Steampunk cartoon HD"></a><br><b>24. Steampunk cartoon HD</b> |
| <a href="design/styles/25-hi-bit-top-down-pixel.webp"><img src="design/styles/25-hi-bit-top-down-pixel.webp" width="260" alt="Hi-bit top-down pixel"></a><br><b>25. Hi-bit top-down pixel</b> | <a href="design/styles/26-cozy-chunky-pixel.webp"><img src="design/styles/26-cozy-chunky-pixel.webp" width="260" alt="Cozy chunky pixel"></a><br><b>26. Cozy chunky pixel</b> | <a href="design/styles/27-stylized-3d-top-down.webp"><img src="design/styles/27-stylized-3d-top-down.webp" width="260" alt="Stylized 3D, top-down"></a><br><b>27. Stylized 3D, top-down</b> |
| <a href="design/styles/28-isometric-pixel-diorama.webp"><img src="design/styles/28-isometric-pixel-diorama.webp" width="260" alt="Isometric pixel diorama"></a><br><b>28. Isometric pixel diorama</b> |  |  |

## The 12 3D art styles (25)

Real screenshots from Godot: the same wanderer, fox and tower, built from code in [proof/relay-yard](proof/relay-yard).

|   |   |   |
|---|---|---|
| <a href="design/styles-3d/01-low-poly-flat.webp"><img src="design/styles-3d/01-low-poly-flat.webp" width="260" alt="Low-poly flat"></a><br><b>1. Low-poly flat</b> | <a href="design/styles-3d/02-cel-cartoon.webp"><img src="design/styles-3d/02-cel-cartoon.webp" width="260" alt="Cel cartoon"></a><br><b>2. Cel cartoon</b> | <a href="design/styles-3d/03-clay-stop-motion.webp"><img src="design/styles-3d/03-clay-stop-motion.webp" width="260" alt="Clay stop-motion"></a><br><b>3. Clay stop-motion</b> |
| <a href="design/styles-3d/04-early-3d-console.webp"><img src="design/styles-3d/04-early-3d-console.webp" width="260" alt="Early 3D console"></a><br><b>4. Early 3D console</b> | <a href="design/styles-3d/05-toy-diorama.webp"><img src="design/styles-3d/05-toy-diorama.webp" width="260" alt="Toy diorama"></a><br><b>5. Toy diorama</b> | <a href="design/styles-3d/06-painted.webp"><img src="design/styles-3d/06-painted.webp" width="260" alt="Painted"></a><br><b>6. Painted</b> |
| <a href="design/styles-3d/07-ink-wash.webp"><img src="design/styles-3d/07-ink-wash.webp" width="260" alt="Ink wash"></a><br><b>7. Ink wash</b> | <a href="design/styles-3d/08-neon-night.webp"><img src="design/styles-3d/08-neon-night.webp" width="260" alt="Neon night"></a><br><b>8. Neon night</b> | <a href="design/styles-3d/09-pixel-3d.webp"><img src="design/styles-3d/09-pixel-3d.webp" width="260" alt="Pixel 3D"></a><br><b>9. Pixel 3D</b> |
| <a href="design/styles-3d/10-papercraft.webp"><img src="design/styles-3d/10-papercraft.webp" width="260" alt="Papercraft"></a><br><b>10. Papercraft</b> | <a href="design/styles-3d/11-storybook-adventure.webp"><img src="design/styles-3d/11-storybook-adventure.webp" width="260" alt="Storybook adventure"></a><br><b>11. Storybook adventure</b> | <a href="design/styles-3d/12-silhouette-fog.webp"><img src="design/styles-3d/12-silhouette-fog.webp" width="260" alt="Silhouette and fog"></a><br><b>12. Silhouette and fog</b> |

## The 6 game recipes (18)

|   |   |   |
|---|---|---|
| <a href="design/recipes/01-gothic-castle-metroidvania.webp"><img src="design/recipes/01-gothic-castle-metroidvania.webp" width="260" alt="Gothic castle metroidvania"></a><br><b>01. Gothic castle metroidvania</b> | <a href="design/recipes/02-roguevania-action.webp"><img src="design/recipes/02-roguevania-action.webp" width="260" alt="Roguevania action"></a><br><b>02. Roguevania action</b> | <a href="design/recipes/03-painted-combo-action-rpg.webp"><img src="design/recipes/03-painted-combo-action-rpg.webp" width="260" alt="Painted combo action RPG"></a><br><b>03. Painted combo action RPG</b> |
| <a href="design/recipes/04-side-view-tactics-shooter.webp"><img src="design/recipes/04-side-view-tactics-shooter.webp" width="260" alt="Side-view tactics shooter"></a><br><b>04. Side-view tactics shooter</b> | <a href="design/genres/04-run-and-gun-arcade-pixel.webp"><img src="design/genres/04-run-and-gun-arcade-pixel.webp" width="260" alt="Arcade commando run-and-gun"></a><br><b>05. Arcade commando run-and-gun</b> | <a href="design/genres/33-arena-bomber-2-5d.webp"><img src="design/genres/33-arena-bomber-2-5d.webp" width="260" alt="2.5D arena bomber party game"></a><br><b>06. 2.5D arena bomber party game</b> |

## Character and animation sheets (19)

|   |   |
|---|---|
| <a href="design/sheets/01-fantasy-rpg-cast.png"><img src="design/sheets/01-fantasy-rpg-cast.png" width="260" alt="Fantasy RPG cast"></a><br><b>Fantasy RPG cast</b> | <a href="design/sheets/02-survival-rpg-cast.png"><img src="design/sheets/02-survival-rpg-cast.png" width="260" alt="Survival RPG cast"></a><br><b>Survival RPG cast</b> |
| <a href="design/sheets/03-pixel-character-lineup.png"><img src="design/sheets/03-pixel-character-lineup.png" width="260" alt="Pixel character lineup"></a><br><b>Pixel character lineup</b> | <a href="design/sheets/04-attack-animation-smears.png"><img src="design/sheets/04-attack-animation-smears.png" width="260" alt="Attack animation smears"></a><br><b>Attack animation smears</b> |

## How the pictures were made

Every picture is drawn with code on an HTML canvas (no image files, no AI pictures). The code is in [design/source](design/source); [design/source/README.md](design/source/README.md) says how to render: `node render.js g 05` redraws genre 5, `node render.js s 12` redraws style 12 (needs Node and Playwright with Chromium).

## Licence

What you may do with this studio: [LICENSE](LICENSE). The games you make with it are yours. Parts of other people keep their own licences, which lie beside them, for example in `shelf/`, `tools/web/` and `web/world/`.
