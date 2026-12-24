# Builder scripts and ways of working: what is worth having

Read: godot-build-scripts (all), engine 4.7.2 build and export code, 9 outside builders, 4 sets of skills.
"Tried" = done here with Godot 4.7.2. "Read only" = code read, nothing of theirs was run (rule of the job).
Short names: GBS = /home/user/ghostchatdev/godot-build-scripts, E = /home/user/ghostchatdev/godot-4.7.2,
O = /tmp/claude-0/s/718680101925/scratchpad/bp/outside, OURS = /home/user/wt/all, DOORS = /home/user/wt/doors.

## 0. The five things that matter
1. **The web download can be 2.6 times smaller, on any host, with 10 lines in our web page. Tried.** 48.6 MB -> 18.8 MB.
2. **Windows games of ours leave the house as "Godot Engine" with Godot's icon.** One word in the preset
   (`application/modify_resources=true`) gives own icon, name and number, on Linux, without other tools. Tried.
3. **One command "hand out"** for any game: we have the parts, but only the arcade has a script (proof/build.sh).
4. **Effect sheets as data** (spritefx): portal, frost, lightning, slash, summon ... which our `bang` does not cover;
   and 21 checks that judge any effect sheet, also ours.
5. **3D rooms from data** (the brush core of map-builder): an agent without a mouse writes walls, ramps, stairs, arches
   as a list and gets a merged mesh with UVs and collision. We have nothing like it.

## 1. Own export templates

### What the official ones are (measured here)
- `web_nothreads_release.zip`: godot.wasm 39,514,754 bytes, of which code 34.5 MB, data 4.7 MB.
  Compressed: gzip -9 10.15 MB, brotli quality 7 8.07 MB (quality 11 not measured: queue for the machine too long).
- It says "Emscripten 4.0.20, single-threaded, no GDExtension support" at start (seen in the browser log).
  The engine's own CI uses 4.0.11 (E/.github/workflows/web_builds.yml, EM_VERSION); minimum 4.0.0 (E/platform/web/detect.py).
- linux 73.5 MB, windows 109 MB, macos.zip 123.6 MB. Not installed here: debug, Android, iOS.

### What may go, for our games
Switches: E/SConstruct:263-300. Profile file: E/editor/settings/editor_build_profile.cpp:519 (save), 51-81 (names).

| | 2D | 3D | why |
|---|---|---|---|
| `disable_3d=yes` | yes | no | takes 3D physics, 3D navigation, XR with it (SConstruct:1076); csg, gridmap, gltf, fbx, meshoptimizer go too |
| `disable_xr`, modules openxr, webxr, mobile_vr | yes | yes | nobody uses them |
| `disable_navigation_2d` / `_3d` | yes | keep 3d if used | NavigationAgent3D in 1 file of ours, 2D in none |
| modules camera, upnp, webrtc, websocket, theora, interactive_music, visual_shader | yes | yes | 0 files of ours use them |
| modules enet, multiplayer, mbedtls | if not online | same | 2 files use them (net kit); mbedtls is https too |
| texture readers dds, ktx, bcdec, bmp, tga, hdr, tinyexr, astcenc, basis_universal, etcpak | yes | yes, but look at imports first | only for reading files while playing; check by test |
| godot_physics_3d | - | yes | ours use Jolt (proof/arcade/project.godot:26); never both off |
| vulkan, d3d12, metal | yes | yes | Compatibility only; web has none anyway |
| **keep** freetype, brotli | | | the built-in font is woff2 (E/scene/theme/default_theme.cpp:46, 1402) |
| **keep** `disable_advanced_gui=no` | | | it removes RichTextLabel, SubViewportContainer, OptionButton, PopupMenu ... (E/scene/register_scene_types.cpp); our kits and dialogue_manager use them |
| **keep** regex, noise, gdscript, webp, svg, zip | | | used by our kits (RegEx 10 files, FastNoiseLite 3) |
| text_server_adv -> fb | only if Latin letters are enough | same | loses Arabic, Thai, right-to-left |

Traps read in the code:
- Values in the profile **win over the command line** (SConstruct near 617).
- `disable_*` is refused for editor builds (SConstruct:1058-1072), so build only `target=template_release`.
- "Detect from project" exists only behind the editor's window (editor_build_profile.cpp:878-1117) and not as a command. A list of classes
  a game uses has to come from us: scenes and resources by `type=`, scripts by names that ClassDB knows (what GDScript does
  itself: E/modules/gdscript/gdscript_resource_format.cpp:93). Always keep Font, InputEvent, ShaderInclude, StyleBox, Window.
- Web: `optimize=size` is already the default; its comment says -Os is about 5 MiB smaller than -O3 and -Oz only 100 KiB more
  (E/platform/web/detect.py). Raycast and Vulkan are already off. So the gain comes from disabled parts only.

**How much smaller or faster: NOT MEASURED. I compiled no engine.** Say no number to the owner before one is built.
What is sure: the smaller file also starts sooner, because the browser compiles what it loads. After item 1 (gzip) the
prize is a part of 10 MB, not of 40.

### A build script of our own (web first)
- Steps: check tools -> source at tag 4.7.2-stable -> `scons platform=web target=template_release threads=no production=yes build_profile=<ours> disable_...`
  -> zip as `web_nothreads_release.zip` -> path into the preset (`custom_template/release`) -> export starter and arcade -> play with web-play.cjs -> table of sizes.
- From GBS worth copying in idea: each variant in its own copy of the folder so that the slow linking runs side by side (build-web/build.sh);
  all optional parts are skipped with a clear message (build-release.sh:12-28); exact file names inside the template pack;
  the version of the source is compared with the wanted one (build.sh, `-v`).
- Tools and hosts: scons (pypi.org: reachable here), Emscripten 4.0.20 or 4.0.11 (storage.googleapis.com/webassembly: reachable here, not downloaded).
  4 cores and 15 GB are here; time not known (CI gives it up to 60 minutes with a cache: web_builds.yml).
- Not possible here now: Windows (mingw-w64), Android (Google's SDK host blocked), macOS (Apple's Xcode). Templates of Linux: gcc is here, buildroot SDK of
  Godot not reachable, so an own Linux file would run only on systems as new as ours.
- **For the owner, without any machine:** the fork has `web_builds.yml` with a "Run workflow" button (workflow_dispatch) that makes `template_release threads=no`.
  Start it by hand on 4.7.2 and take the file. Not tried; it needs the owner's hand on GitHub. The disabled parts would have to be written into the fork.

### What only a person can supply (GBS/config.sh.in lists all of it)
| For | Needed | Without it |
|---|---|---|
| Windows signature | bought certificate or a signing service (WINDOWS_SIGN_NAME/URL/CA) | "Windows protected your PC", More info, Run anyway |
| macOS | Apple Developer account (yearly fee), Developer ID, app password; signing itself works on Linux with rcodesign through the export preset | right click, Open; since the newest macOS through System Settings (not checked) |
| iOS | a Mac with Xcode, account | no build at all |
| Android | a keystore that must never be lost; the Play account only for the store | debug-signed APK can be handed to friends |
| Steam | account, fee per game, SDK | - |
| itch.io | account, `butler login` once in the browser | upload by hand in the browser works too |

Godot reads all secrets from environment variables, so none has to stand in a file: GODOT_ANDROID_KEYSTORE_* (E/platform/android/export/export_plugin.h:47-52),
GODOT_WINDOWS_CODESIGN_* (E/platform/windows/export/export_plugin.h:38-40), GODOT_MACOS_* (E/platform/macos/export/export_plugin.h:43-50).
godot-ci writes them with `sed` into the preset (O/abarichello_godot-ci/.gitlab-ci.yml:101-107): ours should not.

## 2. One command that makes everything ready to hand out

### State of ours
- `project export` (DOORS/tools/godot/lib/exports.mjs): one preset, checks templates, old output, errors. Good.
- `proof/build.sh`: 4 zips with README and sizes, but **only the arcade**; no number in the name, no sums. bash only.
- `.agents/skills/ship-it`: the agent exports each platform and zips by hand (steps 5 to 7).
- `starters/side-action/export_presets.cfg`: line 64 `modify_resources=false`; lines 93-94 macOS number fixed at "1.0"; no Android; empty web page (`custom_html_shell=""`, line 29).

### Trials
- **Windows name, number, icon (tried on Linux, 4.7.2):** a tiny game with `config/version="0.3.1"`, `config/icon="res://icon.svg"`, preset with
  `modify_resources=true`, product name and company. In the finished .exe: product name once, company once, "0.3.1" twice (file and product version, taken from the project by itself),
  icon in 16, 32, 48, 64, 128, 256 made from the .svg. No rcedit, no .ico needed.
  An empty macOS or Android version also falls back to `config/version` (E/editor/export/editor_export_preset.cpp:595-598), so delete the "1.0".
- **The finished Linux file starts headless (tried):** `./try.x86_64 --headless --quit-after 60` ends with 0 and prints the log. So a build for Linux can be proven, not only made.
  The idea is in O/fondi-team_godot-sandbox-builder/scripts/cli_builder.py:1348-1402 (idea only: no licence file) and in
  O/gamedev-skills.../skills/godot/godot-export/SKILL.md:34-37: any platform's contents can be proven with `--export-pack` and `--main-pack` even without templates.
- **Small web files on any host (tried):** `index.wasm` and `index.pck` packed as `index.wasm.z` / `index.pck.z` (gzip), and before `index.js` 10 lines that
  replace `fetch` for these two names and unpack with the browser's `DecompressionStream('gzip')`. Dock Lanterns (skills/kinds/fight) played with proof/web-play.cjs:
  title picture right, sound running, NO ERRORS. 39.5 + 9.1 MB became 10.1 + 8.7 MB. Start took 8.2 s against 5.3 s from the same machine (no network, load 13, one run each),
  so unpacking costs something; at 20 Mbit/s 30 MB less is 12 s less (calculated). Hosts that compress themselves gain nothing: make it a choice.
  Check with old phones: DecompressionStream needs Safari 16.4 or newer (from memory, not checked); keep the plain way as a fallback if it is missing.
  The loading bar counts bytes: `fileSizes` in the page's config is the unpacked size, and we hand out unpacked bytes, so it stays right (read, E/platform/web/js/engine/preloader.js).

### What the command should do (`project hand_out`, new)
1. Refuse if `studio check` is red, name is still a placeholder, `com.example` is still there, icon is still the studio's, credits missing.
2. One number for all: `config/version`; presets read it.
3. Export every preset whose template is there; say which are left out and why (as GBS does), never fail on them.
4. Prove: web played in a browser (web-play.cjs), Linux file started, Windows file's name and icon read back, macOS zip has an .app. "Not tried" stays written for the rest.
5. Zip as `name-0.3.1-windows.zip`, README.txt with keys, "not signed" text (proof/build-notes.txt has the words), THIRD-PARTY.txt. Keep the run right in Linux and macOS zips.
6. `SHA256SUMS.txt` (GBS: build-release.sh:458, sha512) and `hand-out.json`: file, bytes, sum, proven or not, date, commit.
7. A list for the person with the ready lines: `butler push --dry-run <folder> user/game:windows --userversion 0.3.1` first (no login needed, O/gamedev-skills.../itch-publish/SKILL.md:92-97),
   channels windows, osx, linux, html (words in the name set the tag: Pattern 2). It never uploads by itself.
8. Limits of itch for web: 1,000 files, 500 MB in all, 200 MB for one, 240 letters a path, names case-sensitive, `index.html` at the top (same file, Version notes; their date 2026-11-30).
   An AI disclosure is asked for on the page (same place): ship-it does not say so today.

### The page before the game
Godot's page is black with a grey bar (E/misc/dist/html/full-size.html). Own one: the game's key picture, own bar in the game's colours,
"click to play" (browsers keep sound shut until the first touch), clear words when WebGL2 is missing or the file was opened from disk, full screen button, small phone hint
"turn it sideways". Placeholders: $GODOT_CONFIG, $GODOT_URL, $GODOT_SPLASH, $GODOT_HEAD_INCLUDE. This is what a player sees first. Not built here.

## 3. Level and map makers

| Source | Verdict |
|---|---|
| callmemhz_godot-map-builder (MIT, (c) 2026 callmemhz) | **Take the core, not the plugin.** `addons/map_builder/core/`: brush_geometry.gd (277 lines, planes to polygons :22, UVs :119, hull :188), brush.gd makers :187-494 (box, wedge, stairs, extrusion, arch, ring, hollow, cut, cylinder), brush_face.gd (99), brush_baker.gd (195: merges per material, convex collision). tools/map_importer.gd (199) reads TrenchBroom .map |
| don-tnowe_godot-worldmap-builder (MIT) | nodes/worldmap_view.gd (683): graph with cost, state, take back only if the rest stays connected (:469), save and load (:546, :551). Mouse only (:674-682). **Idea** for a map of levels or a tree of skills with pad and keys. Ours: none (searched) |
| EmberNoGlow_Godot-SceneBuilder (MIT) | circle, spiral, grid; joins meshes with append_from. Small: two makers for the rooms kit |
| gdquest-demos_godot-2d-builder (MIT) | factory game course (power, belts, crafting). A kind of game we don't serve. Leave |
| undomick_godot-nexus-importer (MIT) | needs a paid Blender add-on. Leave |

What we have better: 2D rooms (our rooms as text with checks, `rooms-and-levels`), tilemap_dual on the shelf. For 3D the shelf only names func_godot, and our 3D places are code by hand (war_land.gd, yard.gd).

**Rooms kit, as I would build it:** `{"rooms":[{"box":[w,h,d],"at":[..],"hollow":0.3,"doors":[..]}], "solids":[{"stairs":..},{"wedge":..},{"arch":..}], "skins":{"wall":"stone"}}`
-> one node with meshes per material, collision, UV in metres (so textures never stretch), normals and tangents, plus checks: nothing thinner than 0.1 m,
every door at least as wide and high as the hero, slopes below 45 degrees, all rooms reached from the start, seen by a picture from above. Read only; not compiled in 4.7.2.

## 4. Effect sheets as data: HoangLong256_spritefx (MIT, (c) 2026 Long Nguyen)
- A JSON file -> small pixel sheets with few colours: particles, bolts, smoke, water, shapes, trails. fx/ about 3,100 lines + layers/ 4,100; needs Python 3.11, numpy, Pillow, jsonschema.
- Out come `<name>.png`, `.json` (frames with time, tags, events, anchor) and a picture of only the light (`_add.png`) to add on top (fx/sheets.py:266-313).
- I looked at the pictures of the source (sheet made here from docs/gallery: /tmp/claude-0/s/718680101925/scratchpad/bp/sources/builders/fx.png):
  **strong:** portal, fire tornado, slash, frost nova, slime, lightning, black hole, ground slam, summon. **Weaker than our `bang`:** explosion, smoke. Small: heal, camp fire.
- **Checks (fx/audit.py:359-830, limits in references/verify.md:40-69):** few colours, nothing cut at the edge, nothing left over at the end, quick rise and slower fall, brightest picture not after the biggest,
  smoke outlives fire 1.3 times, flash 33 to 100 ms, no pops above 0.25, loop without a jump, no lonely pixels, right length for the kind, at most 3 flashes a second.
  These are the best written rules for effects I have seen in all sources, and they judge ours as well.
- Way in: (a) tool in tools/effects with their notice, run while building the game, never in it; (b) a small reader JSON -> SprSheet / SpriteFrames with `times`, events as signals, `_add` with additive blend;
  (c) 12 ready effects on the shelf in changed colours; (d) the checks as `picture effect_check`. Their README speaks of 20 to 45 minutes of an agent's work for a new effect: changing a ready one is the usual way.
- Not checked: running it, speed, whether its needs install here.

## 5. Skills and ways of working: what is truly better than ours

Ours: 18 short files (about 4 KB), each step really typed and checked by design/source/make-skills.js, one form. For making a Godot game with this studio that is better than any of theirs:
theirs are knowledge pages (GodotPrompter web-export 231 lines, no picture, no trial), or whole offices of roles (Donchitos: 49 agents, 78 skills for sprints, stories, gates).
Donchitos' "a parse check is not a run, a picture must be looked at" (.claude/docs/run-and-observe.md) we have in play-and-look.

Better than ours, five things:
1. **They measure whether a skill is found at all.** O/gamedev-skills.../evals/triggers.json (366 sentences as people type them, with near misses) and scripts/run-trigger-evals.py (503 lines, Apache-2.0):
   `--check` without a model; with any model as a judge it scores. Their results: evals/RESULTS.md:21-24 (small model on near misses 91.1 -> 96.2 %). We never tested our 18 descriptions. Build it small: 18 x 4 sentences.
2. **Awkward second round** (skills/workflows/game-loop/references/playtesting.md): press the key that ended the last round too soon, late, or held down; follow the hint literally; load an old save in the new build;
   passive play and "eyes closed" tapping must not win. As code: 4 more hands for `game drive`, and 6 lines in review-a-game.
3. **Everyday words -> effect -> what to look at** (skills/disciplines/game-visuals/SKILL.md:32-42 and references/looks.md): "make it sparkle", "looks like plastic", "crisp like 4K", "feels fast but I get dizzy".
   Our owner speaks just like that. One table for look-and-light, with our own calls in the third column.
4. **Fight pictures that touch** (O/htdt_godogen/skills/asset-gen/motion.md, "Impact timing" to "Contact IK"; MIT): clips at 1x, take a slice instead of stretching; blend two writers with k = (S(u)-S(u0))/(1-S(u0));
   the mesh touches, not the bone (fist 66 to 91 mm further); reach at most 93 %, let go over the last third; seeking freezes a crossfade in Godot. For the packages `moves` and 3D fighters.
5. **Web sound (O/jame581_GodotPrompter/skills/web-export/SKILL.md §6):** on the web Godot plays samples through the browser and **no bus effects work** (E/doc/classes/ProjectSettings.xml:484-487).
   Our 05-SOUND.md:90 tells people to make the pause menu dull with a low-pass filter, and snd_layers.gd:351 trusts a limiter on bus 0: both do nothing there for sounds played as samples (wav, ogg, mp3: the default on the web).
   Fix: say so in 05-SOUND, make "dull" with volume (or a second, dull recording) on the web, and keep the sum of loudness below full scale without the limiter.
   Same page: no `Thread` on the web build (start() says OK and nothing runs), warn when `OS.is_userfs_persistent()` is false, hide Quit. grep: our kits use Thread only for tools, not in play.

Tools of theirs worth a port: loop_audio.py (84 lines: clean loop with even crossfade, beats and bars), find_loop_frame.py (135 lines: best frame to loop a clip), both godogen, MIT. For music and for filmed or generated moves.
godogen's own lesson (README): they threw out step-by-step plans and kept only building blocks and silent traps. Ours are already near that.

Better in ours than in all: real play of the web page with sound measured and touch (proof/web-play.cjs); theirs (web-game-playtest/scripts/playtest.mjs) wants a DOM text to compare and hears nothing.
Two ideas from it: a plan must end with something expected *after* the last key, else it is refused; and `--video`.

## 6. Later, not for 4.7.2
- `debug/export_debug_symbols` in presets (4.8), smaller Android with R8 (4.8). Named in O/jame581_GodotPrompter/skills/export-pipeline/SKILL.md. Emscripten 6 in godotengine_build-containers is for 4.8 and up.
- "Shader baker": Forward+ and Mobile only, nothing for us.
- 4.7: "runnable" moved to its own part of export_presets.cfg (same file; ours still read). Only warn agents: the editor rewrites the file.

## 7. Order I would build in
1. Preset fixes (icon, name, one number) and web page with small files: little code, seen by every player.
2. `hand_out` on top of them.
3. 05-SOUND and mixer: web truth.
4. Effect checks, then effects.
5. Rooms kit for 3D.
6. Awkward second round, everyday words, trigger sentences.
7. Own templates, only after someone has measured one web build with the 2D profile.

## 8. Not checked
Size or speed of a trimmed template; Android, macOS, Windows files on real machines; butler; signing; spritefx and map-builder running (read only); DecompressionStream in Safari and on a phone;
whether itch.io compresses .wasm and .pck itself; prices and rules of stores.
