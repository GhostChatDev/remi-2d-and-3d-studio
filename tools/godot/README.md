# Godot tools for any AI coding app

One folder, two doors to the same tools:

- **MCP** (apps with tools): `node tools/godot/server.mjs`
- **Shell** (agents that only have a command line): `node tools/godot/cli.mjs <tool> <op> key=value ...`

They need Node 18 or newer and Godot 4.7 on the PATH (or its whole path in `GODOT`). No packages, no build step, no plugin in the game (the one for the editor is off until somebody wants it), no network. Everything works without the Godot editor and without a screen; for pictures on a Linux machine without a screen, `xvfb-run` must be installed.

`tools/studio.gd -- new` copies this folder and the settings below into every new game. `.gdignore` keeps Godot from importing or exporting it.

## Switch it on
Open the repo (or the game) as the project folder. These files are already here; the app may ask once whether you trust them.

| App | File | What it says |
|---|---|---|
| Claude Code | `.mcp.json` | `{"mcpServers": {"godot": {"command": "node", "args": ["tools/godot/server.mjs"]}}}` |
| Cursor | `.cursor/mcp.json` | the same with `"${workspaceFolder}/tools/godot/server.mjs"` |
| VS Code | `.vscode/mcp.json` | `{"servers": {"godot": {"type": "stdio", "command": "node", "args": [...]}}}` |
| Codex | `.codex/config.toml` | `[mcp_servers.godot]`; read only in a trusted project |
| Gemini CLI | `.gemini/settings.json` | `mcpServers` as above |
| OpenCode | `opencode.json` | `{"mcp": {"godot": {"type": "local", "command": ["node", "tools/godot/server.mjs"]}}}` |

These read no file of the project, or not surely. Put the whole path of the folder in their own settings:

| App | Where | What |
|---|---|---|
| Windsurf | `~/.codeium/windsurf/mcp_config.json` | `{"mcpServers": {"godot": {"command": "node", "args": ["/path/to/tools/godot/server.mjs"], "env": {"GODOT_PROJECT": "/path/to/game"}}}}` |
| Claude Desktop | Settings > Developer > Edit Config | the same |
| Zed | `settings.json` | `{"context_servers": {"godot": {"command": "node", "args": ["/path/to/tools/godot/server.mjs"], "env": {"GODOT_PROJECT": "/path/to/game"}}}}` |

**Only a shell** (Ghost Code and others): nothing to switch on.

```
node tools/godot/cli.mjs list                              every tool and op
node tools/godot/cli.mjs help project set                  the keys of one op, with an example
node tools/godot/cli.mjs project input_set jump space,pad_a
node tools/godot/cli.mjs handbook read "36 §2"
node tools/godot/cli.mjs project set --json '{"name": "display/window/size/viewport_width", "value": 640}'
```

On Windows, long JSON is easier from a file: `--json @args.json`. Exit code: 0 good, 1 something is red or was refused, 2 the command was not understood.

## The tools
Ask `help` for the keys: the lists that the apps get are short on purpose. `help story` shows them working together: every call that makes a small room to play (tiles, a hero, a door that a plate opens) from an empty project. `tests/story.test.mjs` makes that room and walks through it.

<!-- tools: made by table.mjs -->
| Tool | For what | Ops; (r) runs code of the game |
|---|---|---|
| `help` | All about a tool or one op, with keys and an example. Without words: what each tool is for. Ask before you guess. | tool, op |
| `handbook` | How to design and build a game well: feel, levels, art, sound, story, bosses, 3D, shipping. Before a job ask routes for its sections, then read only these. | find, read, routes |
| `studio` | Makes a small game that already plays, checks a whole game, adds our kits and free art of others. The first step of a new game and the last of every change. | kinds, new (r), check (r), ready, kits, kit_add, shelf, shelf_add (r) |
| `project` | The game as a whole: facts, settings, keys and buttons, autoloads, files, text search, import, export. | info, get, set, inputs, input_set, input_remove, autoload_set, autoload_remove, files, search, import (r), broken (r), exports, export (r) |
| `script` | GDScript and shaders. check after every change of code: all errors and warnings in seconds, also a method that no class has. outline before you read a file. | check (r), outline, uses, rename (r) |
| `docs` | The manual of the installed Godot, right for this version. Look here before you use a name you are not sure of. | class, member, search |
| `scene` | Scenes: look, build, change, check, without the editor. Steps are like {"do":"add","type":"Sprite2D","name":"Body","in":"Hero","set":{"position":[0,-8]}}; help tells all. | tree, get, new (r), edit (r), check (r) |
| `resource` | Files with a resource (.tres): materials, themes, SpriteFrames, curves, your own classes. One that only one scene uses is made there: {"new":"CircleShape2D","radius":6}. | kinds (r), get, new (r), set (r), frames (r), theme (r), gradient (r), curve (r), noise (r), material (r), shader_material (r) |
| `animation` | Animations of an AnimationPlayer or of a library (.tres). A track: {"node":"Hero/Body","prop":"position","keys":[[0,[0,0]],[0.2,[0,-4],"out"]]}. Moves cut from a sheet: resource op=frames. | list, get, make (r), set (r), remove (r), check (r) |
| `tiles` | Rooms as rows of signs: ["#....#", "######"], "." is empty. set_make makes the TileSet from a sheet and says which sign is which tile; paint and read then need no legend. | set_make (r), paint (r), read (r), autotile (r) |
| `asset` | Pictures, sounds and models: facts that can be measured, import settings, colours, and the cells of a sheet. | info, slice, palette, import_get (r), import_set (r) |
| `game` | Plays the game as a player does: it waits between two calls while you press, look and measure. For finding out what really happens. | start (r), stop, state, step (r), input (r), until (r), tree (r), get (r), set (r), call (r), eval (r), shot (r), strip (r), ui (r), click (r), scene (r), perf (r), record, replay (r), errors |
| `look` | Pictures without playing: a scene, a judge of what is ugly, a move filmed and measured, before and after, a movie. After every change that one can see. | scene (r), move (r), moves (r), judge (r), compare, movie (r) |
| `test` | Runs the tests of the game without a screen: which are red and where, the times. After every change; before a pull request rather studio op=check. | list, run (r) |
| `editor` | The Godot editor that a person has open, only when they ask you in: what they see and select, changes with undo. Else use scene, script, game. | on, off, state, selection, open_scene (r), reload (r), edit (r), undo (r), save (r), shot |
<!-- end of tools -->

## The running game
`game start`, then press and look: nothing moves between two calls, and the same moves give the same game to the last digit. `help game` tells how a new game was played to its goal, every line as it was typed.

```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game until 'hero.position.x > 300' do='hold right,tap jump at 40' show=hero.position,hero.hp
node tools/godot/cli.mjs game strip around=hero do='tap attack'
```

How it works: `lib/live.mjs` starts the game and speaks with `gd/bridge.gd`, which is Godot's main loop for that time; `lib/moves.mjs` and `gd/bridge_hand.gd` make real input of "tap jump at 20", in that step. The project gets no plugin, no autoload and no file, and its saves are not touched: `user://` is a folder of our own, another one for each app that plays at the same time.

If the server is killed hard, the game ends by itself within seconds. The line of an endless loop is told on Linux about nine times in ten; on Windows not at all, on macOS nobody tried.

## The judge of ugly pictures
```
node tools/godot/cli.mjs look judge scene=game/main.tscn hero=Hero steps=120 do='hold right for 60'
node tools/godot/cli.mjs look judge picture=shots/room.png hero=300,560,340,260
```

It measures a picture (`lib/judge*.mjs`) and says what a player would find ugly, where, and what mends it: a dark frame, blurred, uneven or mixed pixels, bare parts, one piece again and again, straight cuts in painted pictures, letters that are small, pale, covered or cut off, a hero who gets lost, too many shades. A FAULT makes the answer red, a hint does not. A scene tells more than a picture: its words, its sprites, and the hero's own outline (he is drawn once alone, so a lamp or a glow that he carries does not count as his body). In a scene it also tells words that do not fit into their field, two words written over each other, and a smooth font in a game of hard dots. In the marked picture faults are pink, hints yellow. **A clean result is no beauty**: it counts what can be counted, and you still have to look.

Its limits were set on about 260 pictures of the studio and 40 that were spoilt or built on purpose. The rows with 34 and 29 say how it does on new pictures: **about one fault in five is wrong or a matter of taste, so look at the box before you mend.**

| Pictures | What it said |
|---|---|
| 39 shots of the ten games | no false fault. Five true ones: the dark frame of monsters, letters of 1.0 % of the height in three of net_duel, a line there with contrast 2.0. Hints: 250 to 420 shades in castle, 51 to 57 % bare in two night pictures of held_moon |
| 7 of a moonlit pixel hall whose camera glides | no fault, hints for soft light over the dots |
| 21 pictures for the studio's own pages, 4 of the shelf | faults only in sheets that are no game picture, and for the black top of the shelf's hall (19 %) |
| 16 pixel pictures enlarged with a filter, 4 enlarged 2.5 times | blurred 16 of 16, uneven 4 of 4 |
| a first starter and five painted tries, all ugly | dark frame (56 % filled), dots of two sizes, letters of 1.4 %; in the painted ones the bare ground (14 to 18 %) and the cut through all heads |
| 59 more, 16 of them the same as above or near copies | first run: false faults in five (straight edges of pillars and small pixel pictures as "cut", the noise of a film as "mixed", dimmed words behind a dialog as "pale"). Three rules were changed because of them, two are left; so these count as pictures it was set on |
| 36 it had never seen, judged once | faults in 10: seven right, three wrong (tufts of grass twice and the boards of a crate, taken for letters) |
| 63 and 20 small scenes, chosen by a second pair of eyes | at least 7 of 13 faults wrong: the edge of a road, a rail and a neon grid as "cut", grass and the dots of a print as pale letters, a hero with a lamp as "lost". Six rules were changed: 17 of the faults on all 260 pictures are gone, 16 of them false |
| 34 pictures of games it had never seen, judged once after that | 16 faults in 11: 13 right, 3 wrong (the edge of a see-through menu as "cut", light in dots of 3 px over plain coloured bars as "mixed" and "again"). The first is mended since. Missed in four: smooth letters over a pixel room (a scene tells them now, a picture does not), holes in a title, a bare brown horizon, a strip of another picture at the top |
| 29 more pictures of games it had never seen, judged once after all of that, nothing changed since | 7 faults in 7: five right (bare walls behind fighters, letters of 1.0 %), two that a painter may want so (a cave that is half black, a sky whose steps are three times as large as the dots of the houses). Missed in two: pale signs over grass and on a grey wall |
| the hero in running games and rooms | 0 to 17 % of his outline lost, with and without a lamp; 39 % for a dark figure who crouches in shaded grass. A fault begins at 40 %, a hint at 25 % |
| a new `side-action` game, title and in play | no fault. Two hints: letters in dots of 4 px among dots of 2 px, and 54 to 63 % of the picture bare. The hints are true |

It missed too: a soft seam over a third of the height, a plain box that hides a fox, a hall of pale equal tiles, letters over a busy ground. It can't see: bad drawing, stiff poses, dull light, a boring room.

## Which project
`project=<folder>` (shell: `--project`), else `GODOT_PROJECT`, else the folder upwards, else the game that this folder lies in. Paths are seen from the project; `res://` works too. In a game, `handbook`, `kits`, `new` and the shelf look for the studio in `STUDIO`, then behind the path in the game's AGENTS.md.

| Variable | For |
|---|---|
| `GODOT` | whole path of the Godot program |
| `GODOT_PROJECT`, `STUDIO` | see above |
| `JOBS` | how many Godots run at once (2) |
| `STUDIO_CACHE` | our own notes: which import was done, which game runs, pictures of the last day |
| `FFMPEG` | whole path of ffmpeg, for movies |

## What runs code, and what does not
- **The ops with (r) run the code of the game with your rights**, like pressing Play: tests, a new game, a running game, and also the import, `script check` and `script rename` (autoloads and `@tool` scripts start with them). We do not pretend to look through that code. Use them only in projects you trust.
- All other ops read and write files. Settings are read as data, in an empty project, so a broken game can be read too.
- Writing stays inside the project, also through links, and never touches `.git` or `.godot`. The one exception makes a project: `studio new` fills an empty folder that you name. Reading goes to the project and the studio.
- Files are written beside the old one and then renamed; a setting that Godot could not read again is never written.
- A program has a time limit and ends as a whole tree, also when the app closes or a call is cancelled.
- A running game listens to nobody but us: 127.0.0.1, a port of the system, a new secret word for each start. In the shell a small process (`keeper.mjs`) holds it between two commands; it goes when the game ends or after 10 minutes without a command.
- An open editor is only reachable after `editor on`, which puts the small plugin `editor-link/` into `project.godot`. It listens on 127.0.0.1 too, with a new word for each start in a file that only this user can read. Every edit is one step of the editor's own undo list and is not saved by itself. In an import or an export it does nothing.
- An engine error is red, also when Godot ends with exit code 0.

## Add a tool
Write `tools/<name>.mjs` as the head of `lib/registry.mjs` shows. Nothing else has to change: list, help, shell and MCP have it. Then `node tools/godot/table.mjs`, and `node --test tools/godot/tests/*.test.mjs`: every description must be whole, and the list for the apps must stay under 14,000 characters.

| File | What |
|---|---|
| `lib/context.mjs` | everything an op gets as `ctx` |
| `lib/words.mjs`, `lib/args.mjs` | refusals, the nearest right name, cutting; types of keys |
| `lib/godot.mjs`, `gd/job.gd` | run Godot, give a job to a `.gd` file and get a value back |
| `gd/start.gd`, `gd/inside.gd` | start a job also where the game calls untyped code an error; a job that needs the classes and pictures of the game, without its autoloads |
| `gd/doc.gd`, `gd/nodes.gd`, `gd/place.gd` | a `.tscn` or `.tres` as text: read it, know its nodes, change only the lines that are meant |
| `gd/fit.gd`, `gd/things.gd` | a value from JSON gets the type that the property has, or a sentence says what would fit |
| `lib/scenes.mjs` | one change of a scene or resource: tried first, then written, all or nothing |
| `lib/sound.mjs`, `lib/model.mjs`, `lib/imports.mjs` | loudness (BS.1770-4) and clipping; what is in a `.glb`; the `.import` file |
| `lib/run.mjs`, `lib/log.mjs` | programs with a limit; errors as file, line, text |
| `lib/paths.mjs`, `lib/files.mjs` | the fence; files, one at a time |
| `lib/kept.mjs`, `keeper.mjs` | what lives on between two calls |
| `lib/gdscript.mjs`, `lib/gdtypes.mjs` | our reader of GDScript; whose a name is |
| `lib/editor.mjs`, `editor-link/` | the way to an open editor; the plugin in it |
| `lib/manual.mjs` | the manual of the installed Godot, copied once into the cache folder of the user |

## Scenes and resources are changed as text
The tools `scene`, `resource`, `animation` and `tiles` never let Godot save a file anew: one new value is one changed line, and comments, uids and values of instances stay. A change is first loaded by Godot beside the project; if it does not load, the old file stays. They change what is saved, so a game that runs now, or a scene that is open in the editor, does not see it before it is loaded again.

## Not proven
The tests speak the protocol like an app does, but nobody has clicked through each app above. Windows and macOS were not tried. If the server itself is killed hard (not closed), a Godot that is just at work is not ended with it. The link to an editor was tried with one editor on a hidden screen; `script` reads no code inside of scenes and no C#.
