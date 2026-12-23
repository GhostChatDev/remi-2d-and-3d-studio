# {{title}}

A Godot 4.7 game that is still empty. Make it this person's own game, step by step.

**Before a job open its skill,** `.agents/skills/<name>/SKILL.md`: {{skills}}.

## First
1. Fill `GAME-BRIEF.md` from what the person said. A fighter: skill `fighting-game`. Creatures: `creature-rpg`. 3D: `three-d`. It says what comes first.
2. Kits lie in `kit/`; another one: `node tools/godot/cli.mjs studio kit_add rig`. What each can do: the lines on top of its files.
3. `game/main.gd` is the first scene and only says that nothing is there. Gray boxes that move come first, looks after that.

## Commands (in this folder; on Windows Godot's `_console.exe`)
| | |
|---|---|
| Play | `godot` |
| Godot tools | `godot` in your app; in a shell `node tools/godot/cli.mjs list`. After each change `script check` |
| Play it and look | `node tools/godot/cli.mjs game start`, then `game shot`, LOOK at the picture |
| Test all | `godot --headless -s tools/studio.gd -- check` (`check tests/`: only those of the game) |
| Free bodies, moves, shaders, add-ons | `godot --headless -s tools/studio.gd -- shelf`, then `-- add <name>`. Never change `addons/` |
| Export | `godot --headless --export-release Web build/index.html`, Windows, macOS, Linux too |

"Could not find base class": import once. Exit code 0 proves nothing: any SCRIPT ERROR is red.

## Where to read more
In the studio, `{{studio}}`. One section: `node tools/godot/cli.mjs handbook read "36 §2"`. Which one for which job: `handbook routes`. Example games: `proof/arcade/games/` there.

## Rules
- Never change `kit/`: `check` turns red. Your rules live in `game/`, every number with a name and a unit.
- Tests first, in `tests/`, never weaken one. One step, one pull request, 400 lines.
- Own names, looks, music. A game the person names is a feeling, not a template.
- Say what you did not check.
