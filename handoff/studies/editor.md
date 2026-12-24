# Study "editor": the engine's tools for makers and agents

Read: /home/user/ghostchatdev/godot-4.7.2 (E:, what we run) and /home/user/ghostchatdev/godot (4.9-dev, "later"). Both MIT.
Ours: /home/user/wt/doors/tools/godot (O:). Trials: Godot 4.7.2 headless, scratch sources/editor (scripts stay there: p/*.gd, lsp.mjs, web.mjs, warn.gd).
Load on the machine was 8 to 13 during all trials, so times are upper bounds and noisy.

## The one big find
Our tools start the game with no debugger. Two switches change what the engine tells us:  `-d --ignore-error-breaks`
(`-d` = "local://" debugger, E:core/debugger/local_debugger.cpp; no port, no editor, talks over stdin/stdout.)
With them, all tried and seen in 4.7.2:
| What | Seen | Code |
|---|---|---|
| Errors with the values of all local variables, for each function on the way | `hit:10 L={n: 2, before: 3, target: <null>} M={speed: 90.0, hp: 1}` | `Engine.capture_script_backtraces(true)` inside `Logger._log_error`; E:core/object/script_backtrace.cpp:80, tracking is switched on by an active debugger, E:modules/gdscript/gdscript.cpp:2876 |
| Values of the members even WITHOUT -d | yes, same call | |
| All script warnings as warnings, in one load | 760 in 14.5 s; the same 760 our check finds in 32.5 s with two loads | E:gdscript.cpp reload; ours: O:gd/check_code.gd head comment |
| Time and calls of each function | `Hero.heavy total 0.00265 calls 40000` | `EngineDebugger.profiler_enable("scripts", true/false)`; local_debugger.cpp:40-117 |
| Stop at a line, values, expressions, next line, go on | bt, lv, mv, `p hp * 10`, n, c over a pipe | local_debugger.cpp:120-330; breakpoints also from GDScript: `EngineDebugger.insert_breakpoint(line, "res://...")`, core_bind.cpp:2339 |
| An endless loop: SIGINT stops it at its line, with values, and it can go on | 2 of 2 (one run) | E:drivers/unix/os_unix.cpp:139-160; ours sends SIGSEGV, "nine times in ten", O:lib/live.mjs #hang |
Costs: small calls got slower (1 million calls: 135-235 ms without, 205-287 ms with; noisy). One capture with values 1.6 to 2.2 ms, so only for new errors.
Traps: (1) with -d every script warning at load comes to the Logger too; O:gd/bridge_ear.gd must drop type WARNING whose function is GDScript::reload.
(2) Without `--ignore-error-breaks` the game stops at each error and reads stdin. (3) `perf` numbers under -d are worse than a player's: say so in the answer.
(4) No debugger in Windows by signal: SetConsoleCtrlHandler (os_windows.cpp:252) needs a console. Not tried.
(5) Calls on errors in other threads: not tried.

## Debug adapter, remote debugger
- DAP (E:editor/debugger/debug_adapter) needs the whole editor and starts the game itself; only next/stepIn/continue/pause. The local debugger gives all of it and `out`/`finish`. Not worth it.
- Remote protocol (`--remote-debug tcp://`): binary Variants. Only extra things: hot reload of scripts (`reload_scripts`, remote_debugger.cpp:724), the visual profiler, camera override. We have camera, tree, set, call in our bridge.

## Hot reload, tried from GDScript
`script.source_code = new text; script.reload(true)` on a running game: function bodies and constants change at once and the values stay
(reach 10 -> 44, hp stays 2). Two traps, both seen: a NEW member variable is `null` in things that live already; and a child class that was
not reloaded reads the WRONG slot (`rage` showed 9, the value of `teeth`). So: reload in order of inheritance, all children too, and when the list of
member variables changed, say "start again". The engine's own way (take the script off, put it back with saved values, gdscript.cpp reload_scripts, hard mode) is only
reachable by the remote debugger. Constants copied into other scripts stay old until those are reloaded.

## Language server, headless
`godot --editor --headless --path X --lsp-port N` works with no screen. Tried on a toy and on proof/arcade (695 scripts):
| | toy | arcade |
|---|---|---|
| port answers after | 4.5 - 7 s | 7 s, first `initialize` 5.3 s more |
| errors and warnings of ONE text that is NOT SAVED | < 0.1 s | about 0.2 s (same 3 warnings as our check) |
| what is this name (hover), where is it made | 7-53 ms | 40-79 ms |
| what can I write here (completion after `hurt.`) | 403 names, 89 ms | 284 names, 98 ms: right class, own members first |
| all uses of a name | 49 ms | 5.6 s |
| memory | 690 MB | 1.45 GB |
Our `script check match=one file` on the same project: 2.2 s warm, 1 process, no memory after. So the server is faster per question but dear in memory: only on demand, ends by itself after minutes.
It has: hover, definition, references, rename, completion with text, signature, symbols, diagnostics (gdscript_language_protocol.cpp:667-704).
It has NOT: formatting (documentFormattingProvider false), code actions. Files outside of the project: no. Shaders: no.
Our `uses`, `rename`, `outline`, `docs` do the same or better (scenes too, asks before writing, wrong names get the nearest right one). New is only: the type at a place, completion, unsaved text.

## Import, all without a person
- `[importer_defaults]` in project.godot: `texture={"compress/mode":0, ...}` is taken for each NEW file. Tried: size_limit=77 and fix_alpha_border=false arrived in the .import.
  editor_file_system.cpp:2923. We set file after file with `asset import_set`. A file that has an .import already is not touched.
- `_subresources` in the .import of a model: per node, mesh, material, animation. Our O:lib/imports.mjs `written()` refuses it ("set in the import dock").
  Tried by text, headless: `"nodes": {"PATH:Rig/Skeleton3D": {"retarget/bone_map": Resource("res://human.tres")}}` with a BoneMap made in 20 lines:
  Knight's bones became Hips, Spine, Chest, LeftUpperArm ... in %GeneralSkeleton. With the rest fixer (post_import_plugin_skeleton_rest_fixer.cpp) any human body can play any human move. The moves themselves on another body: not tried.
  `materials/extract=1`, `materials/extract_path="res://mats"` made mats/knight_texture.tres and the model uses it. Tried.
  By reading only: loop and cuts of an animation (`settings/loop_mode`, `slices/amount`, `slice_1/name,start_frame,end_frame,loop_mode`; resource_importer_scene.cpp:2307-2322),
  save_to_file per animation, physics shape per mesh (2247-2250), names that end in -col, -colonly, -convcol, -rigid, -navmesh, -occ, -loop (690-1050).
- Guessing the bone names: BoneMapper::auto_mapping_process (bone_map_editor_plugin.cpp:535-1350) is editor only, not callable. Its word lists (hip|pelvis|waist, up.*leg|thigh, (low|under).*leg|knee|shin|calf ...) can be ported.

## Tiles
- "Create tiles in non-transparent regions" (tile_set_atlas_source_editor.cpp:2339): have, `tiles set_make`.
- Terrain with corners (47 tiles): have in effect, shelf `tilemap_dual` with 15 tiles.
- NOT had: several tiles for the same joint. TileSet picks among them by `probability` (tile_set.cpp:1412). Tried: 3 variants with 1 / 0.3 / 0.1 gave 292 / 85 / 23 of 400 cells, repeatable with seed(). Our set_make takes only exactly 9 or 16 cells for a terrain, so a wall can not vary.
- NOT had: light blockers (occlusion layer), moving tiles (set_tile_animation_*), a shape from the drawing (BitMap.opaque_to_polygons). Read only.
- The kits' rooms (ActMap, StgRoom) are not TileMapLayers; this helps games made with the tool `tiles`: towns, dungeons, casual platformers.

## Export
- Presets of 6 lines are enough (name, platform, export_filter, include_filter, exclude_filter, and an options part with at least one line, else red lines). Tried from Linux, headless: Web, Linux, Windows all made, code 0. All other options come from the engine's defaults.
- macOS from Linux: refused until `rendering/textures/vram_compression/import_etc2_astc=true` (our starters have it). Then not tried. iOS gives an Xcode project, needs a Mac to finish. Android needs the SDK folder, Java and adb/apksigner in the editor settings, keys may come by GODOT_ANDROID_KEYSTORE_* (export_plugin.cpp). No SDK here: not tried.
- Our `project export` refuses when there is no export_presets.cfg, and Android and iOS are in no starter.
- Web, 3D on phones: our presets have `vram_texture_compression/for_mobile=false`. A phone without S3TC then unpacks each picture (resource_importer.cpp, "using decompressable format"): it works, but costs several times the memory. For 3D set it true. Read only.
- Our export ends with "It was not played". It can be:
  * `godot --headless --main-pack game.pck --quit-after 90` in an EMPTY folder plays the packed game: tried, prints and errors come. The Linux file itself with `--headless --quit-after 90`: tried.
  * Web in a real browser: 60 lines of Node without any package (http server, Chrome with --remote-debugging-port, WebSocket of Node 22): tried with Chrome. Start 4.3 s to the first line, 8.6 s to frame 60; all prints and warnings of the game arrive, a key press reached the game, and there is a picture. First load 40 MB plain (wasm 39.5 MB, 10 MB packed).
    The engine's own help is platform/web/serve.py (MIT): two headers, Cross-Origin-Opener-Policy and -Embedder-Policy.
- `--export-patch` with `--patches`: only what changed. Useful for a shop version, not now.
- Smaller engine for the web: the editor finds which classes a project uses (editor_build_profile.cpp:805-1000) and writes a profile for scons. Needs emscripten and a build of the engine: later, see the study of the build scripts.

## Performance
- Have: steps, _process, picture, nodes, memory, draw calls. NOT had: which function costs it (see above), and the names of nodes that nobody freed:
  `Node.get_orphan_node_ids()` gave "Forgotten (Node)" in one line. We only show the number. Tried. Debug builds only.
- modules/objectdb_profiler: snapshots of all objects, through the remote debugger only. No.

## Movie
- 4.7.2 writes .ogv itself: `--write-movie x.ogv`, picture and sound (theora, vorbis), tried: 2 s, 296 KB, 12 ms a frame. `look movie` leaves a large .avi when ffmpeg is missing; .ogv would be small. But few browsers and phones play it, so only as a way out. Three lines, not in the list.

## How the engine tests itself
- misc/scripts/check_ci_log.py: words that mean "broken" in a log (crash, leaked at exit). We have more in O:lib/log.mjs and lib/suites.mjs. It counts "ObjectDB instances were leaked at exit" as red; we only hear ERROR and drop it in films.
- modules/gdscript/tests/scripts: hundreds of small scripts with the expected message (.out). Good to look up wording, nothing to take. No test of the engine compares pictures; our `look judge` is ahead.
- `--test` is not in the official build. `--check-only` reads one script and says less than our check.
- `--doctool` have (manual). `--gdscript-docs` makes XML from ## comments: our `script outline` shows them.
- `--benchmark-file`, `--gpu-profile`, `--recovery-mode`: seen, no need.

## Only later
- The fork's CHANGELOG says 4.8 came out on 2026-12-10. We stay on 4.7.2; a move is its own piece of work.
- 4.8: collision shapes can be shown while the game runs; the language server puts the warning's name in `code`; sound files are shared instead of copied in the browser.
- 4.9-dev: modules/gdscript/gdscript_linter.cpp with two new warnings: ONREADY_WITH_CAST (`@onready var x := $Y as Z` gives null without a word) and IMPLICIT_CONVERSION_CAUSES_COPY. The first could be a line of our own check today (a search for `@onready ... = $... as`). Still no formatter.

## Not checked
Windows, macOS, Android, iOS runs; the moves of one body on another after retargeting; occluders and moving tiles in 4.7.2; -d with a screen and sound; other browsers than Chrome.
