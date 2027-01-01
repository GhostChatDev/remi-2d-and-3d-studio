# {{title}}

A Godot 4.7 game made from a 2D template that already plays: {{says}}
All of it lies in `games/{{game}}/`. The title screen shows the project's name; its people, places and words are placeholders: make them this person's own.

## Commands (in this folder; on Windows Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Godot tools | `godot` in your app; in a shell `node tools/godot/cli.mjs list`. After each change `script check` |
| Test all | `godot --headless -s tools/studio.gd -- check` (`check {{game}}`: only the game) |
| Apps | `node tools/apps/games.mjs android`, also `mac windows linux web ios` or `all`: into `build/apps` |

"Could not find base class": import once. Any SCRIPT ERROR is red, also with exit code 0.

## What to change where (in `games/{{game}}/`)
| Wish | Place |
|---|---|
| Line on the first page, keys, thumb buttons | `game.json` |
{{where}}

The first lines of each file say what it is for. Pictures and sounds that a script in `tools/` there makes: change the script, run it as its first lines say.

## Next jobs: read only these sections
In the studio, `{{studio}}`: `grep "^{{chapter}}" CONTENTS.md` gives the lines of {{chapter}}.
| Job | Sections |
|---|---|
| This kind of game | {{read}} |
| Art, animation, sound | 24 §1-5, 40 |
| Saves, menus, shipping | 08 §9, 12 §1-7, 09 §1-5 |
| Phones | 07 step 14, 13 §9 |

## Rules
- Never change `kit/`: `check` turns red. Your rules live in `games/{{game}}/`.
- Before you show it to others: own names, own looks, own story. A game the person names is a feeling, no template.
- A test that names an old person or place changes with it; never weaken what it checks.
- One step, one pull request, 400 lines. Say what you did not check.
