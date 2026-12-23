# {{title}}

A Godot 4.7 game seen from the side: run, jump, dash, a blade. It began as the starter `side-action`: a room, a drawn hero, one kind of foe. Make it this person's own game, step by step.

## First: give hero and foe a look of their own
All of it is `BODY` in `game/hero_body.gd` and `game/foe_body.gd`: colours, bones, parts, each explained. Everybody else has the ones you see now.
1. See: `godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd look=shots/look.png clips=idle,run,sword_1`, LOOK at the picture, change, again.
2. Bake: the same with `out=art/hero` instead of `look=` and `clips=` (a minute), then `godot --headless --import`. Before that `check` is red.

## Commands (in this folder; on Windows Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Godot tools | `godot` in your app; in a shell `node tools/godot/cli.mjs list`. After each change `script check`; `docs`: engine names; `game`: play and see |
| Test all | `godot --headless -s tools/studio.gd -- check` (`check rules`: only those) |
| Film a move | `godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s kit/look/film.gd -- combo`, LOOK at `look_film/combo/film.png`, `faults` in `facts.json`. `-- moves`: all names. No screen: `xvfb-run -a` in front |
| Film the bot | the same with `-s tools/film.gd`: `shots/play.png` |
| Tune | `godot --headless -s kit/sound/tools/make_sounds.gd -- res://game/tune.txt`, then import |
| Export | `godot --headless --export-release Web build/index.html`, Windows, macOS, Linux too |

"Could not find base class": import once. Exit code 0 proves nothing: any SCRIPT ERROR is red.

## What to change where
| Wish | Place |
|---|---|
| Run, jump, dash, blows, foe, light of the blade, room, words, picture size | `game/data.gd` |
| Walls behind, lamps, goal | `game/room.gd` |
| Title, health, menus | `game/hud.gd`, `game/main.gd` |
| Free bodies, moves, shaders, add-ons | `godot --headless -s tools/studio.gd -- shelf`, then `-- add <name>`. Never change `addons/` |

New blow: a line in `MOVES`, its name in `chain`, `air_chain` or `specials`; `clip` is a move of `kit/draw/drw_moves.gd` or your own in `own_moves` of the body.
New room: draw `ROOM`; the digits 1, 2, 3 ... are the way of the test bot, move them too.

## Next jobs: read only these sections
In the studio, `{{studio}}`: `grep "^36" CONTENTS.md` gives the lines of 36.
| Job | Sections |
|---|---|
| Moving, hitting | 04 §1-3, 36 §1-3 |
| Foes, a boss | 36 §4-5, 34 §4-5 |
| Rooms, camera | 11 §1-6, 38 §1-4 |
| Art, animation, sound | 24 §1-5, 40 |
| Saves, shipping | 08 §9, 12 §1-7, 09 §1-5 |

## Rules
- Never change `kit/`: `check` turns red. Your rules live in `game/`.
- Film after every change of a number. Tests first, never weaken one. One step, one pull request, 400 lines.
- Own names, looks, music. A game the person names is a feeling, not a template.
- Say what you did not check.
