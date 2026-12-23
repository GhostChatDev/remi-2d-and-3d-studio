# All Godot MCP servers against ours

Read: the owner's fork `godot-mcp` whole; the twelve in `outside/` by their tool lists and by the code of each function that we lack. Ours: `tools/godot` of `/home/user/wt/doors` (15 tools, 13,757 of 14,000 characters by my count of `tools` as JSON).
**Tried** = run by me in Godot 4.7.2 with our own code, in a scratch copy of our own tool. **Read** = only read. No code of the sources was run. One trial was refused by the permission check: it would have run `mesh_validator.gd` of satelliteoflove. It was not repeated; that file is "read only".
Not opened: `server/` of youichi-uda (PolyForm Shield). Paths below start in `outside/` unless they say `fork:` (= `/home/user/ghostchatdev/godot-mcp`).

## 1. Short answer
Ours is ahead of all twelve in what matters most: the game stands still between two calls, the same moves give the same game, a judge of ugly pictures, scenes changed as text line by line, tests, a handbook, no plugin in the project. The others are longer lists (Kee 376, hybridindie 208, tugcan 170, youichi 209) of functions that our `scene edit`, `resource`, `game eval/set/call` do in general.

Four real holes, all small:
1. An error of ours says where, not **with which values**. (Tried: mended with two start flags and 20 lines.)
2. `game perf` says "rules take 9 ms", not **which function**. (Tried: Godot can print it itself.)
3. `resource new` and `scene edit` **refuse** audio buses, 3D tile libraries (MeshLibrary) and state machines of animations. (Tried: 14 lines mend it.)
4. Nothing walks through a finished game **without being told how**, and nothing looks for faults of **3D space** (props that hang in the air, faces turned inside out).

## 2. The table
Have = ours does it as well or better. (x) = by a general op, not by a name of its own.

| Group | What they offer (who) | Ours |
|---|---|---|
| Start, stop, output | launch_editor, run_project, stop_project, get_debug_output, get_godot_version (fork, all children of it) | have `game start/stop/errors`, `studio ready`. Not: start the editor window (by choice) |
| Find projects | list_projects, get_project_info (fork, Erodenn, Vollkorn, tugcan) | info have; a search for projects on the disk not needed |
| Make a project | create_project, templates, licence, readme (Kee 12 functions, tugcan, hybridindie scaffold) | better: `studio new` plays already |
| Scenes | create, open, save, tree, add, remove, rename, move, duplicate, instance, inherit, groups, signals, anchors, editable children (all) | have `scene new/edit/tree/get/check`; anchors by `anchors_preset`. "Editable children" not checked |
| Many edits at once | batch_execute, batch_scene_operations, apply_node_edits (tomyud1, tugcan, Erodenn, hybridindie, Kee) | have: steps, all or none |
| One value in all scenes | cross_scene_set_property (youichi, hybridindie, Kee) | not by one call; rare, a loop in the shell does it |
| Uids | get_uid, update_project_uids (fork) | have: `project broken`, uids kept as text |
| Broken references | find_broken_references, repair_references (youichi), scan_missing (yurineko73) | find have; repair by hand |
| Move a file and all that points to it | tugcan `src/resource-move.ts`, hi-godot `filesystem_mutation.gd` | **NO** (item 11) |
| Unused, statistics, cycles, signal flow, project map | youichi, Kee, hybridindie, yurineko73, tomyud1 (map in the browser) | unused have; the rest gives no better game |
| Settings, inputs, autoloads, layers, plugins | all big ones | have |
| Files, folders, read, write, delete, search | all | search, files have; the agent's own editor writes |
| GDScript: check | validate_script(s), lint, LSP diagnostics (tugcan, youichi, yurineko73) | better: also methods that no class has |
| Outline, uses, rename | LSP (tugcan `gdscript-lsp.ts`), yurineko73 | have |
| Manual of the class | youichi, hybridindie, satelliteoflove (from the net), tugcan, tomyud1 | better: the installed version, without net |
| C# build and code | IvanMurzak, youichi, tugcan, yurineko73 | no; our games are GDScript |
| Resources, themes, gradients, curves, noise, materials | hi-godot, youichi, Kee | have |
| Audio buses and effects | hi-godot, youichi, Kee, hybridindie, yurineko73 | **REFUSED today** (item 3) |
| MeshLibrary, GridMap | fork, hi-godot, youichi, satelliteoflove, hybridindie, Kee | **REFUSED today** (items 3, 9) |
| AnimationPlayer: clips, tracks, keys | all big ones | have, with a check of every track |
| AnimationTree: states, blends | hi-godot, youichi, Kee, yurineko73, hybridindie | **REFUSED today** (item 3) |
| Ready fades, shakes, pulses | hi-godot `animation_presets.gd` | better in the kits `action`, `feel` |
| TileSet, painting | all | better: rows of signs, terrains |
| Particles, materials, cameras, light, sky with ready values | youichi, hi-godot, Kee, hybridindie, tugcan | (x); their fire is 80 soft squares. The kits and the package `bang` are better |
| Shader: write, check, values | hi-godot, youichi, Kee, hybridindie | have; visual shaders as a graph not needed |
| Bodies and shapes: from the mesh of a model | hi-godot `physics_shape_handler.gd`, youichi, Kee | **NO** beyond `-col` in the name of the model (item 7) |
| Navigation: region, agent, bake | hi-godot, youichi, hybridindie, Kee, tugcan | nodes by (x); a bake with one word no; `game eval` can |
| Rays and queries in the running game | tugcan, hybridindie (needs 4.8: later) | (x) `game eval` |
| Keys, mouse, touch, pads, sequences | all | better: "tap jump at 20, hold right for 60" in exact steps |
| Values of the running game | get, set, call, eval, find nodes (all) | have |
| Values over time | monitor_property (youichi, hybridindie), trace (yurineko73), watch (satelliteoflove), track (Erodenn) | half: `show` at the end, `strip` per picture (item 8) |
| Signals over time | youichi, Kee, Vollkorn, tugcan | no; seldom needed |
| Pictures: game, editor, camera, one body alone | all; one body alone IvanMurzak | have; `look scene/move`, `game shot around=` |
| Sheet of several moments | satelliteoflove (one picture, reads cheaper) | have `game strip` |
| Movie | Erodenn, tugcan | have |
| Compare two pictures, baselines | youichi, Kee, hybridindie, yurineko73 | have `look compare` |
| Is the picture ugly? | nobody | **only ours** `look judge` |
| Is the picture for models without eyes told in words? | hi-godot sends it to an outside service (`vision_routing.gd`) | the judge's words without any service |
| Record, replay | youichi repro with checks, Kee, hybridindie | have, to the last digit |
| Plays by itself without a script | youichi `mcp_smoke_session.gd`; random presses: Kee, hybridindie, youichi | **NO** (item 6) |
| Faults of 3D meshes and places | satelliteoflove, tomyud1 (sizes only), hi-godot (is it in the camera's view) | **NO** (item 5) |
| Speed | all: frames and memory; by function: Erodenn, hi-godot | by function **NO** (item 4) |
| Debugger: stop at a line, steps, values | yurineko73, hybridindie, Kee | no; what an agent needs of it is item 1 |
| Tests | youichi (GUT), yurineko73, hi-godot, tugcan | have |
| Export | youichi, Kee, tugcan (also docker, CI), hybridindie | have. To a phone by cable: youichi only |
| Undo for files | youichi `checkpoint_commands.gd` (4,000 lines and more), hybridindie `vcs_snapshot` | git, and all-or-none writes |
| An open editor | all plugin servers | have `editor`; undo in one step |
| Free assets from the net | Vollkorn, Kee | better: our shelf with checked licences |
| Many editors, accounts, clouds, usage reports | hi-godot, IvanMurzak | no, and good so |

## 3. The owner's fork, honestly
14 functions, 2 files, the same content as Coding-Solo/godot-mcp (`diff` found nothing outside `.git`). Nothing in it is better than ours. Faults worth knowing:
- `fork:src/index.ts:1091` starts the game with `-d` and an open stdin. **Tried with our own scene and those flags:** at the first script error Godot prints `debug>` and stands there for ever. No other error is ever seen.
- `scripts/godot_operations.gd:811` gives a mesh to `set_item_preview`, which takes a texture (engine `scene/resources/3d/mesh_library.cpp:386`). By reading, the export of a MeshLibrary breaks there; not run.
- `:800` keeps only the first collision shape and drops its place. Every scene is packed anew, so its text changes all over.

**But the flag `-d` is the best idea in the pile** once `--ignore-error-breaks` stands beside it. That is item 1 and item 4.

## 4. What I would take, in order

**1. Values at every error.** Today: `m.gd:13 Invalid access to property 'name' on 'Nil'`. Tried in our bridge:
```
m.gd:13  Invalid access to property or key 'name' on a base object of type 'Nil'.  (step 5)
    m.gd:13 in strike
    m.gd:9 in _physics_process
    there: power = 3, how = sword, sum = 6, self.hp = 7, self.target = <null>, self.t = 5
```
`Engine.capture_script_backtraces(true)` inside our own `Logger` (the backtraces that Godot hands over are empty: tried). Variables of the object come without any flag; local ones need `-d --ignore-error-breaks` (`modules/gdscript/gdscript.cpp:2876`; `local_debugger.cpp:119`). `breakpoint` in a script and a failed `assert` did not stop the game with stdin closed (tried). Patch: `sources/mcp/values_at_error.diff` (the switch `DBG` is only for the trial).
Care: with `-d` Godot also prints warnings of the scripts it loads; `bridge_ear` must leave out those from `GDScript::reload`. Not for `watch=true`. The same can go into `test run`.

**2. Room in the list: 1,044 characters.** `lib/registry.mjs:41-45` writes three hints for each tool. The protocol's own standard is readOnlyHint=false, destructiveHint=true, openWorldHint=true: exactly what twelve of our tools say. Leave out what equals it: 13,757 becomes 12,713. Others, if needed later: the enum of `op` 974 (keep: apps complete by it), the key `project` 336, `from` 286. That each app reads a missing hint so is not checked. tugcan's compact mode (`src/tool-catalog.ts`: two tools, catalog and call) is what our `help` is already.

**3. Names that grow.** Tried on doors: `AudioBusLayout has no "bus/1/name"`, `MeshLibrary has no "item/0/name"`, `AnimationNodeStateMachine has no "states/idle/node"`. Godot lists such names only after the first one is set (tried for five classes). `gd/things.gd` has the right place already (line 44, for AnimationMixer). With a table of six classes all three were made, loaded and right, and the five tests of `resource` stayed green. Patch: `sources/mcp/growing_names.diff`. Two traps: Godot lists `bus/N/send` as a number (`servers/audio/audio_server.cpp:2263`), and a new bus effect is written `enabled = false`, so say enabled too, or set it by itself.
Gives: a hall for the castle and a quieter music bus; 3D rooms from pieces; walk-run blends for bought 3D bodies.

**4. Which function is slow.** With `-d`, `EngineDebugger.profiler_enable(&"scripts", true)` and later `false` makes Godot print every function with calls and time (`core/debugger/local_debugger.cpp:38-103`). Tried through our bridge: `res://m.gd::15::Thing.heavy  total 0.249 s  self 0.054 s  300 calls`, `light 900000 calls`. Erodenn (`src/utils/profiler.ts`, 2,000 lines) and hi-godot (`profiler_handler.gd`, 52 KB) build a whole receiver for the debugger's line for that; we need about 70 lines: switch on for a second run of the same steps, catch the lines in `bridge_ear` before its limit of 200 prints, leave out our own files, give the eight worst with ms per step. The time of the functions is with the profiler's own cost: say "share", not "ms on the phone". Erodenn's good thoughts to keep: per step not in all; own time and time with all below.

**5. The judge gets eyes for 3D.** Two MIT files, one goal: say what a person sees but no error tells.
- `satelliteoflove/godot/addons/godot_mcp/game_bridge/mesh_validator.gd:19-361`: faces wound inside out, triangles lost, texture places of no size, broken normals. Each finding names cause and cure. Good: it takes a double-sided material into account and samples big meshes. Faults: only ArrayMesh, wants vertex normals, says nothing of a mesh without them.
- `satelliteoflove/docs/recipes/runtime_geometry_audit.txt` (MIT of Pilfered Parrot, its own notice must go along): a ray down from every mesh: floats, sunk, buried, left at 0,0,0 while its brothers stand elsewhere. Faults: one ray from the middle, so a table with four legs or an arch reads wrong; lamps, birds and clouds float rightly; a floor without collision gives nothing.
Port into a new `gd/bridge_solid.gd`, called by `look judge` when the scene has 3D. All as **hints**, only "inside out" and "at 0,0,0" as faults; five rays instead of one; leave out what moves. Set its limits on arena, warden, relay-yard and the shelf before anybody believes it, as was done for the 2D judge. No new op.

**6. `game roam`: plays without being told how.** The best idea of the paid ones: `youichi/addons/godot_mcp/mcp_smoke_session.gd` (581 lines, MIT) and `commands/smoke_commands.gd` (651). It presses each button that a player could press, new ones first; else it holds the least used action and taps another; opens every scene alone; and tells: errors with the last three things done, a body that falls for 5 seconds, a stop that no button ends, buttons that nothing listens to, buttons that are covered. It keeps away from what ended the game before. Our steps are exact, our click asks Godot what is covered, and `game record` writes the way down, so ours can be about 260 lines and give what theirs can not: **a file that plays the same way to the fault**. Add for us: "the hero stands on the same spot for 5 s although keys go right" and one sheet with all screens it saw. Its honest limit, in their own words (`CHANGELOG.md:20`): it finds no wrong rules, no level that can't be won.
List: about 25 characters when it uses the key `n`.

**7. A body for a mesh.** Step `{"do":"body","node":"Rock","shape":"hull"}` in `scene edit`. From `hi-godot/.../physics_shape_handler.gd:415-502`: box, ball, pill, hull, exact. What it does right: the scale is baked into the points (a scaled shape is wrong in Godot), a mirrored mesh gets its triangles turned round, "exact" only for things that stand still, tiny rounding errors are cut off. Skip their editor queue and time budgets. Today only the name ending `-col` does this (chapter 26) and only when the model is imported.

**8. Values as a row over time.** `game step n=60 show=hero.position.y every=4` gives a line of numbers, and the lowest, the highest, and when. Seen at satelliteoflove (`mcp_runtime_state_sampler.gd`; they send only the summary, which is right). A jump arc or a camera that trembles can then be read without a picture.

**9. 3D rooms from rows of signs.** With item 3 a MeshLibrary can be made; `tiles paint` could fill a GridMap with rows for each floor, as it does for TileMapLayer. All others have only "set one cell" and "fill a box". Idea built anew; needs item 3 and good pieces on the shelf.

**10. New code in the standing game.** `game reload`: scripts that changed on disk are read again while the game stands at the hard spot. Tried in 4.7.2: a changed constant and a changed function work at once, hp and step count stay. **With a new variable it does not**: it reads null. So: refuse when the list of variables differs and say "start again, or replay". None of the twelve does it for the running game.

**11. `project move`.** A file and everything that names it: scenes, resources, load() in scripts, project.godot, `.uid`, `.import`. tugcan `src/resource-move.ts` (MIT) plans first, checks that nothing changed meanwhile, tries the scenes, then writes. Take plan, then write (like `script rename`, whose reader we have). Paths put together by code can not be found: say so.

**12. `cli.mjs connect <app>`.** hi-godot's `clients/*.gd` knows where 28 apps keep their settings (`windsurf.gd`, `claude_desktop.gd`, `zed.gd`: the three that our README asks the person to edit by hand). For an owner who is no developer that is the hardest step. It writes outside the project, so only when typed by the person, with a copy of the old file, showing the lines first. Paths of the apps not checked.

## 5. How they speak to agents
- **Length.** satelliteoflove's text for one mesh tool is 1,100 characters; hybridindie and tugcan hide most tools until asked. Ours: all visible, short, `help` for the rest. Keep.
- **When, not only what.** satelliteoflove: "Run this FIRST when rendering looks wrong and no error is reported". Worth doing in `help`, not in the list.
- **Wrong names.** Nearest right name: hi-godot, hybridindie, ours.
- **A finding with its cure.** mesh_validator's `fix` texts are the best writing of all twelve. Ours does the same in the judge.
- **Pictures.** All send base64 in the answer; ours too, below 8 MB, and the path.
- **Errors.** youichi and hi-godot fight with an editor that stops at a parse error before their plugin wakes (`mcp_debugger_plugin.gd`, #645). We have no such trouble: the bridge is the main loop.
- **Install.** One line of npx/uvx plus a plugin in the project for nearly all. Ours lies in the project already.

## 6. Left out, and why
Breakpoints and steps (three protocols, much waiting; item 1 gives the use) · checkpoints (git) · sending pictures to outside services · assets from the net without a look at the licence · usage reports · visual shaders · C# · physics_space_query and velocity at a point: need 4.8, **later** · phone by cable: only with a person beside it.

## 7. Not checked
Item 5 on real scenes (not run). Slowdown by `-d` on a big game: only seen on a toy of one node, 0.7 to 1.0 ms against 0.6 to 0.8 ms on a full machine, which proves nothing. Windows and macOS. How each app reads a missing hint. The counts of tools of others come from their lists and READMEs. IvanMurzak's and Kee's code was read only in parts; yurineko73's debugger only by its names.
