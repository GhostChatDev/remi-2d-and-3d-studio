# {{title}}

A Godot 4.7 game seen from the side: run, jump, dash, a blade. It began as the studio's `side-action` starter: one grey room, one hero, one foe, already playable and tested. Make it this person's own game, step by step.

## Commands (in this folder; on Windows use Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Test everything | `godot --headless -s tools/studio.gd -- check` (add a word, `check rules`, to run only those tests) |
| Film a move | `godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s kit/look/film.gd -- combo`, then LOOK at `look_film/combo/film.png`; `faults` in `facts.json` beside it say where to look closer. `-- moves`: all names. Linux without a screen: `xvfb-run -a` in front |
| Film the bot in the room | the same with `-s tools/film.gd`: `shots/play.png` |
| Export | `godot --headless --export-release Web build/index.html` (also Windows, macOS, Linux). Needs Godot's export templates |

"Could not find base class": run `godot --headless --import` once. An exit code 0 proves nothing: any SCRIPT ERROR is red.

## What to change where
| Wish | Place |
|---|---|
| Size of the picture, colours, run, jump, dash, blows, foe, room, words, tune | `game/data.gd`, nothing else |
| How a pose or a blow looks | `POSES`, `BLOWS` in `game/hero_look.gd` |
| How the foe looks | `game/foe.gd` |
| Walls behind, light, goal | `game/room.gd` |
| Title, health, menus | `game/hud.gd`, `game/main.gd` |

New blow: a line in `MOVES`, its name in `chain`, `air_chain` or `specials`, three poses in `BLOWS`. Then film it by its name: a foe stands in reach, so you see the contact too (`tools/look_stage.gd`). `combo` and `air` are the whole chains.
New room: draw `ROOM` with signs; the digits 1, 2, 3 ... are the way of the test bot, so move them too.

## Next jobs: read only these sections
They are in the studio, `{{studio}}` (or in the project's files). `grep "^36" CONTENTS.md` there gives the lines of chapter 36.
| Job | Sections |
|---|---|
| Tune moving and hitting | 04 §1-3, 36 §1-3 |
| More foes, a boss | 36 §4-5, 34 §4-5 |
| More rooms, camera | 11 §1-6, 36 §6-7, 38 §1-4 |
| Art style, animation | 24 §1-5, 04 §6, 40 §1-4 |
| Sound and music | 05 §1-4, 40 §5-6 |
| Saves, menus, shipping | 08 §9, 12 §1-7, 09 §1-5 |

Numbers here are px a step (60 steps a second); 04 says px a second: divide by 60.

## Rules
- Never change `kit/`: `check` turns red. Write your own rule in `game/`.
- Feel before art: play and film after every change of a number.
- Tests first, never weaken one. One step, one pull request, about 400 lines.
- Own names, looks, music. Games the person names are feelings, not templates.
- Say what you did not check.
