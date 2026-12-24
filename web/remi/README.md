# Remi Studio: make a small game in the browser

A page that opens a small game studio. Remi the frog greets, a real game runs in the middle (`starters/side-action`, untouched), and nine tools change it while it runs: name, hero, moves, world, room, feel, sound, build, keep. Nothing is sent anywhere by itself: no network, no account, no packages. Only a tap on "Build with ..." hands the game over, and only to Ghost Chat's own page around it.

```
node web/remi/tools/build.js --out <page folder> --work <folder for the Godot project>     about 2 minutes, later only what changed
node web/remi/tools/build.js --out <page folder> --work <the same> --page                  only the page, a second
```
Both folders are emptied first, and only if they are empty or an earlier build. Needs node and Godot 4.7: `node tools/setup.mjs godot` fetches it, checked, and `vercel.json` shall do all of it for a website of its own (its two commands were tried from an empty folder, not yet on Vercel itself). The folder has `index.html` at the top and works on any host for plain files. Which engine goes in is one setting: `template` in `remi.build.json`. It is our own small one (`tools/web/web_2d.zip`, 6.8 MB to load instead of 10.2; how it is made: `tools/engine/README.md`); empty would take the official one without threads, which `node tools/setup.mjs web` fetches. The build stops if the game uses something that the small one lacks.

## Where what is
| | |
|---|---|
| `tools/make_choices.py` → `choices.json` | every choice, its words, limits and colours. Change it here, run it, build |
| `page/choices.js`, `godot/choices.gd` | the same rules twice: whatever comes in, whole and allowed choices come out |
| `godot/bridge.gd` | the running game with an ear for the page: one line of JSON each way, only known words |
| `tools/moves.gd` → `moves.json` | the 25 tested moves of the kit as key poses, and `CHEER`, the dance at the light, which only heroes of Remi Studio have. After a change in `kit/draw/drw_moves.gd`: run it, then `make_choices.py` |
| `page/moves.js`, `animate.js`, `godot/moves.gd` | the tool Moves: one pulls at the hero's hands, feet or blade, the game paints the move anew, one picture in a frame, and he wears it. `moves.js` is the arithmetic (tested in node), `animate.js` the panel, `moves.gd` the painter. Length and phases of a move never change, so the rules do not either |
| `page/noises.js`, `godot/sounds.gd` | every sound by hand: when one hears it, a kind, four dials, dice. The page holds only the numbers, the game works the sound out from them (under 30 ms each) and wears it; `sounds.gd` goes into whole projects too, as `game/sounds.gd` |
| `page/wish.js` | "Tell Remi what to change": `wish(text, now, how) -> {says, changes, act, tool, pose, offers, order}`. Honest word rules, nothing thinks in here. Whatever answers one day answers in this shape, and its `changes` go through `choices.change()` like everything else |
| `choices.json`, `starts` | Five whole small games to begin with, drawn in `tools/make_choices.py`. `tests/godot/test_starts.gd` wins every one in the real game; the first one is also won by somebody who only runs right and jumps |
| `choices.json`, `games` | The kinds of game (`GAMES` in `tools/make_choices.py`): their words, dials and beginnings. A new one is a folder in `starters/` made `from` side-action whose classes have names of their own; `tools/build.js` (`layKinds`) lays it into the same pack, `_lay()` in `godot/bridge.gd` puts its numbers in while the game runs, a picture goes into `page/kinds/`. A game of the first kind stays `"remi": 1` and the same text as ever; every other kind carries `kind` and a higher number, so that an older page leaves it alone. A kind may have a longer room (`wide`), a sky above it and gaps (`open`), more signs (`signs`, `most`) and a gun with dials (`gun`, in the game `GameKitchen.TIMES`): `rules()` in `page/choices.js` and `godot/choices.gd` say what may stand in it. Its project zip holds only what differs from the first kind (`thin()` in `tools/build.js`, `lay()` in `page/zip.js`) Moves of one kind alone stand there under `moves` (`"kind"` in `tools/moves.gd`): `Remi.choices.table()` gives all of them. Has a kind a bot of its own, "Show me" can use it (`_shows()` in `godot/bridge.gd`: the roofs), and while nobody presses a button its foes keep still |
| `page/loader.js`, `supply()` | The music while an own move is painted: the game mixes it itself and stands still for each picture (0.1 s and more), so the browser holds 0.45 s of it in stock as long as Moves is open. `tests/browser.cjs ... sound` counts the moments without music |
| `page/loader.js`, `picture()` | A picture of the running game as it is now: `Remi.game.picture(1280)` gives `{w, h, blob}`, a PNG, or gives up after 5 seconds. Keep has a button for it; whoever has to look at the game uses the same door |
| `page/words.js` | Remi's ears, asked by `wish.js`: answers to questions, typing mistakes, Dutch, German, Spanish and French, the nearest thing instead of a no, and the dice. What he cannot do gets onto the builders' list only by a tap. `tests/words.test.js` holds the sentences that a beginner really typed |
| `page/exact.js` | What is said exactly, asked by `wish.js` before its own rules: who is meant ("slower foes" is no wish for a slower hero), numbers ("jump 20", "10% higher" is 10% more height, "only 3 foes"), and `receipt()`: what a wish has changed, in a few words, shown with Undo. `tests/exact.test.js` holds about 200 sentences with their exact results, and 1,300 everyday words that are never bent into others |
| `page/way.js`, `godot/way_bot.gd` | can the light be reached? The page plays the hero's real moving and finds the presses; the bot plays them again in the real game |
| `page/app.js`, `tools.js`, `paper.js`, `remi.js`, `share.js`, `loader.js` | the parts of the page |
| `page/shelf.js` | the games of this browser: Undo twenty steps far after a reload, copies, deleted games that come back, several tabs in one store, a full store. A game of a newer Remi stays there letter for letter, and is not opened. `tests/shelf.test.js` has no browser: a store is any three functions |
| `page/link.js`, `card.jpg` | a game as a link: every choice lies in the address itself (behind `#game=`), no server sees it. Whoever opens it sees only the game, Remi and one way on (`body.guest` in `app.js`), and nothing is kept before "Make your own from this". `card.jpg` is the picture that chats show under a link; `tools/card.cjs` makes it from the real game, and the build names it once it knows the address of the page (`REMI_HOME`, or Vercel's own) |
| `page/ghost.js`, `builder.js` | the four builders of Ghost Code (Gamer, Slash, Architect, Duo): who fits, the order, and the messages with Ghost Chat's page `/remi` (its side: `lib/remi/bridge.ts` there) |
| `page/device.js`, `sw.js`, `manifest.webmanifest` | Remi on one's own device: installing from the browser and starting without internet. A passer-by gets no worker and no copy, only whoever puts him there; never in a frame. Each file lies there once, under its sum; a newer build is fetched beside the old one (only what changed) and taken at the next start. Ways back: `?fresh` behind the address, "Try again" when he does not open, and for everybody `"device": false` in `remi.build.json`. The icons are made by `tools/icons.cjs` |
| `RemiShell` | what our own apps (`apps/`) set before the page begins: `{name, save(name, blob)}`. Then files go through them, and nothing offers to install |
| `page/tokens.css` | colours and shapes, with the names of Ghost Chat and PipReader |
| `../../tools/remi.gd` | makes the whole Godot project out of a `remi.json` |
| `godot/project.gd` | "As a Godot project" in Keep: the same, but inside the running page. The game writes the choices into a plain project with that very `tools/remi.gd` and packs its own pictures; `page/share.js` lays the kits and tools beside it, still packed (`join` in `zip.js`). About 19 MB in 8 seconds, and no file is different from the one a computer makes. It hands the source code of game and kits to everybody who uses the page: `project` in `remi.build.json` switches it off |

A hero from outside comes in through `wear(sheet)` in `bridge.gd`, colours of a place through `paint(ramps, high)`, a tune through `tune(path)`.

## remi.json
One small text with a version number. `Keep` saves and opens it. The whole Godot project of it, with its tests:
`godot --headless -s tools/studio.gd -- new side-action ../my-game "Moss Bell" from=remi.json`, or one tap in Keep.

## Tests
```
node --test web/remi/tests/*.test.js                             everything that needs no game: choices, words, exact wishes, moves, sounds, links, shelf, zip, builders; five seconds
node web/remi/tests/godot.js --work <the folder of the build>    the real game takes every change, and wins 60 drawn rooms on the ways that the page found; own moves are painted and worn; the project out of the page is file by file the one of tools/studio.gd (--only moves, noises, starts, project, big (the big one from every side) or slow (a slow player in all beginnings of run and shoot): this part alone)
node web/remi/tests/browser.cjs <page folder> <pictures>         somebody uses it, on a desk and on a phone, and plays the zip from the disk; one part alone: desk, phone, moves, odd (hands that do what one does not expect), friend (a link is made, opened, won and made one's own), project (the whole Godot project comes down, and Godot runs its tests), shelf (nothing is lost: reload, copy, delete, bring back, a second tab, a full browser), tabs (one game in two tabs, double clicks), picture (Remi.game.picture: title, play and pause of both kinds), named (what the game keeps under another name, and packed), thumbs (buttons and words on phones of many sizes), keyboard or inside (in a stand-in for Ghost Chat)
node web/remi/tests/device.cjs <page folder> <pictures>          put on a device: started without a net, a newer build, torn copies, the ways back; four minutes
proof/run-tests.sh test_from_remi                                two texts of `Keep` become whole games, one with kits= too, and their own tests are green; two minutes
```
After a change of `choices.json`, `page/choices.js` or `page/way.js`: `node web/remi/tests/make_same.js`. LOOK at the pictures too.

Remi is our own figure. Made with Godot Engine; the page is not made or approved by the Godot project. All licences: `licences.txt` in the built page.
