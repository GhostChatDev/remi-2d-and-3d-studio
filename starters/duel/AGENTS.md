# {{title}}

A Godot 4.7 duel seen from the side: two with blades on one stage, guard, throw, waves, one great blow. Two rounds win. Make it this person's own, step by step.

## First: give hero and foe a look of their own
`BODY` in `game/hero_body.gd` and `game/foe_body.gd` (the rival): colours, bones, parts. Everybody else has these.
1. See: `godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd look=shots/look.png clips=idle,run`, LOOK, change, again.
2. Bake: the same with `out=art/hero` instead of `look=` and `clips=`, then `godot --headless --import`. Before that `check` is red.

## Commands (in this folder; on Windows Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Godot tools | `godot` in your app; in a shell `node tools/godot/cli.mjs list`. After each change `script check` |
| Test all | `godot --headless -s tools/studio.gd -- check` (`check rules`: only those) |
| Film a move | `node tools/godot/cli.mjs look move combo`, LOOK at `look_film/combo/film.png` |
| Tune | `godot --headless -s kit/sound/tools/make_sounds.gd -- res://game/tune.txt`, import |
| Apps | `node tools/apps/games.mjs android`, also `mac windows linux web ios` or `all`: into `build/apps` |

"Could not find base class": import once. Any SCRIPT ERROR is red, also with exit code 0.

## What to change where
| Wish | Place |
|---|---|
| How good the rival is: `RIVAL`, 1 to 5 | `game/bout.gd` |
| Damage, reach, health, rounds, clock; all at once: `TIMES` | `MOVES`, `PEOPLE`, `RULES` there |
| His run and jump, words, hints, thumbs, picture, how wide the stage is (`ROOM`) | `game/data.gd` |
| Moves as pictures: guard, throw, falling | `game/steps.gd`, then bake both bodies |
| Bars, calls, camera, what a hit does | `game/ring.gd` |
| The place behind: colours, light | `game/place.gd`; see and bake: its first lines |
| Title, menus | `game/hud.gd`, `game/main.gd` |
| Free bodies, moves, shaders, add-ons | `godot --headless -s tools/studio.gd -- shelf`, then `-- add <name>` |

Try: `RIVAL` 5. `"damage"` of `heavy` 200. `"round_steps"` 60 * 20. After each: `check rules`. It says when a row of hits takes half a bar, one blow alone wins, or a blade hits where one does not see it. After a change of `ROOM` or `PICTURE` bake the place.
New blow: a line in `MOVES` with a clip that both bodies have; a new picture goes into `steps.gd`.

## Next jobs: read only these sections
In the studio, `{{studio}}`: `grep "^32" CONTENTS.md` gives the lines of 32.
| Job | Sections |
|---|---|
| Moves, guard, throws, rows of hits | 32 §1-6 |
| A lesson for beginners | 32 §7 |
| The rival | 34 §1-3 |
| Two at one machine, online | 35 §1-3, `ring.control_rival` |
| Art, sound | 24 §1-5, 40 |
| Shipping | 08 §9, 09 §1-5 |

## Rules
- Never change `kit/` or `addons/`. Your rules live in `game/`.
- Tests first, never weaken one. One step, one pull request, 400 lines.
- Own names, looks, music. A game the person names is a feeling, no template.
- Say what you did not check.
