# {{title}}

A Godot 4.7 game made from a 2D template that already plays: A small 2D platformer: carry every ember to the last lamp, past brambles, holes and rising air.
Its people, places and words are placeholders: play it, then make it this person's own.

## Commands (in this folder; on Windows Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Godot tools | `godot` in your app; in a shell `node tools/godot/cli.mjs list`. After each change `script check` |
| Test all | `godot --headless -s tools/studio.gd -- check` (`check rules`: only those) |
| Apps | `node tools/apps/games.mjs android`, also `mac windows linux web ios` or `all`: into `build/apps` |

"Could not find base class": import once. Any SCRIPT ERROR is red, also with exit code 0.

## What to change where
| Wish | Place |
|---|---|
| Numbers of feel | `FEEL.json` |
| The level, two lines of text | `scripts/level.gd` |
| The hero | `scripts/fox.gd` |
| The look | `scripts/scenery.gd` |
| Sounds | `sound/` |

The first lines of each script say what it is for.

## Next jobs: read only these sections
In the studio, `{{studio}}`: `grep "^04" CONTENTS.md` gives the lines of 04.
| Job | Sections |
|---|---|
| This kind of game | 04 §1-3, 11 §1-6 |
| Art, animation, sound | 24 §1-5, 40 |
| Saves, menus, shipping | 08 §9, 12 §1-7, 09 §1-5 |
| Phones | 07 step 14, 13 §9 |

## Rules
- Small on purpose: no kits yet. `studio kit_add` brings one, for example `touch` for thumbs.
- Before you show it to others: own names, own looks, own story. A game the person names is a feeling, no template.
- A test that names an old person or place changes with it; never weaken what it checks.
- One step, one pull request, 400 lines. Say what you did not check.
