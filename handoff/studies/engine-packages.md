# Plan: four packages out of the engine, the MCP servers and the builder scripts

Made from the five studies beside this file (`pictures`, `motion`, `editor`, `mcp`, `builders`) and my own reading of the code. Form and rules as in `../gaps/PLAN.md`; its section 2 (common rules for every builder) holds here word for word.
Short names: **E** = `/home/user/ghostchatdev/godot-4.7.2` (tag 4.7.2-stable, ed1daf0b, MIT), **E49** = the owner's fork `/home/user/ghostchatdev/godot` (4.9-dev, a7f39f70, MIT), **O** = `/tmp/claude-0/s/718680101925/scratchpad/bp/outside`, **T** = `/tmp/claude-0/s/718680101925/scratchpad/bp/sources`.

**Contents:** 1 What I checked myself. 2 Order, owners, bases. 3 The four contracts. 4 Notes for the packages of others. 5 Needs a yes of the owner. 6 Dropped, and later. 7 Not checked.

---

## 1. What I checked myself

| Claim of a reader | How | Result |
|---|---|---|
| A light with a shadow is added on the screen, not as light | E `drivers/gles3/shaders/scene.glsl` 2773-2798 and 3047-3074 read | True: base pass and each shadowed light are tone mapped and turned into screen values alone, then added |
| One pass for the whole light cures it | own trial `T/planner/light/t.gd`, Godot 4.7.2 | True: (128,79,48) with the shadow on **and** off |
| "Exactly one light with a shadow" is the rule | the same trial | **Not enough.** A second DirectionalLight3D *without* a shadow, energy 0.02, makes (178,122,88): the engine calls `light()` for it too (scene.glsl 2614-2624) and the sum is written twice. The rule is: **one DirectionalLight3D on these things, of any kind.** A lamp (OmniLight3D) does nothing to them |
| ALBEDO and EMISSION are screen values here | scene.glsl 2398-2399 | True |
| 2D: 15 lights an item | E `drivers/gles3/rasterizer_canvas_gles3.cpp:860`, `.h:246` | True |
| Plain background times 4 with glow, mended in 4.9 | E `rasterizer_scene_gles3.cpp:2786-2789`, E49 same file 2671-2673 | True. Only where the picture is stored in 10 bits (no `hdr_2d`, not transparent) |
| Phones: hard shadows by default | E `servers/rendering/rendering_server.cpp:3673-3681` | True |
| Browser: polyphonic sound loses pitch, bus, effects | E `scene/resources/audio_stream_polyphonic.cpp:241-263`, `core/config/project_settings.cpp:1755` | True in the code: no pitch is handed on. The running sound package has the fault in four places (section 4) |
| Engine interpolation makes painted 2D even. The reader had not tried it with our own view | own trial `T/planner/even/t.gd` with the real `ActPixelView` and `ActCamera`, 144 Hz | True: a post in the world goes 0, -11, 0, 0, -11 px a picture today, and -4, -5, -4, -5 with it. A HUD moved in `_process` stays even |
| Bones are not mixed by the engine | E `scene/3d/skeleton_3d.cpp:405` | True |
| Values at an error need `-d --ignore-error-breaks` | E `modules/gdscript/gdscript.cpp:2876`, `core/debugger/local_debugger.cpp:119` | True |
| Colour faults in look1 concern the people package | `kit/rig/flesh/flesh_skin.gdshader:28` read; the two looks that go on read too | Half. The ink look (`kit/rig/ink`) is unshaded and safe. The painted look (`kit/rig/paint/paint_strokes.gdshaderinc:1-10`) knows the fault and counts in screen values on purpose. Both stay as they are |
| Licences | all LICENSE files opened | As told. youichi-uda: `addons/godot_mcp` is MIT, `server/` is not. The audit recipe of satelliteoflove has a second maker (Pilfered Parrot), so two notices |

---

## 2. Order, owners, bases

By gain for games that look, move and feel great:

| # | Key | In one line | Owns (nobody else touches it) | Base, waits for |
|---|---|---|---|---|
| 1 | `light` | 3D that is not burnt out, 2D that glows, a world that keeps traces | new `proof/arcade/kit/light/`; `kit/rig/rig_body.gdshader`; `games/arena/shaders/`, `games/arena/stages/`; `games/warden/shaders/`, `war_mood.gd`, `war_quality.gd`; `proof/relay-yard/art/`; `proof/arcade/project.godot` | `bp/all`. Nothing. **Before `mood`** |
| 2 | `even` | Games glide on fast screens, feet stand | new `proof/arcade/kit/even/`; `kit/action/act_pixel_view.gd`, `act_camera.gd`, `kit/action/kit.json`; `kit/pic/pic_doll.gd`, `kit/pic/kit.json`; `kit/rig/rig_body3.gd`, `rig_pose.gd`, `kit/rig/kit.json`, new `rig_springs.gd`; `games/warden/scripts/war_actor.gd`, `games/arena/scripts/arn_camera.gd` | `bp/all`. **Before `starts`, `moves` (last step), `weight`** |
| 3 | `answers` | The Godot tools say why, not only where | `tools/godot/` except the files of 4 and, until step 5, `gd/bridge_judge.gd`, `lib/judge*.mjs` | `bp/doors` with `bp/skills` joined in: both change `lib/live.mjs`, `gd/bridge_clock.gd`, `tools/look.mjs` |
| 4 | `hand_out` | One command, and the game can be given away | new `tools/godot/lib/browser.mjs`, `lib/handout.mjs`; `tools/godot/lib/exports.mjs`, `tools/godot/tools/project.mjs`; `proof/web-play.cjs`, `proof/build.sh`; `starters/*/export_presets.cfg`, `starters/*/project.godot`, new `starters/web/` | `bp/doors` with `bp/skills` joined in (it changes the starters and `web-play.cjs`) |

1 and 2 can start now, side by side. 3 and 4 start when `doors` and `skills` are joined, side by side as well. If only two are built: 1 and 2.
**Shared budget:** the list of tools stays under 14,000 characters (13,757 today). `answers` frees 1,044 in its first step; `hand_out` may use 140, `answers` 300. The table in `tools/godot/README.md` is made by the coordinator with `table.mjs` after both.
**Notices.** What is ported stands in `THIRD-PARTY.txt` beside the file (full licence text, link, commit, which lines). A package without ported code has none.

---

## 3. The contracts

### 1. `light`: colours that stay true

**Goal.** Skin, stone and cloth keep their colour in the sun, the shade takes the colour of the sky, fire and blades shine by themselves, and a fight leaves marks in the ground.

**What is there.** `arn_stage.gd` and `war_mood.gd` (sun, air, glow by hand), `war_quality.gd` (three levels), our stepped light for pixels (`stg_light`, better than the engine's: leave it). Drafts that run: `T/pictures/t3/true_sum.gdshaderinc`, `decal.gdshader`, `T/pictures/t2/wear.gdshader`, `traces.gdshader`.

**Calls** (prefix `Lgt`)
```glsl
#include "res://kit/light/lgt_sum.gdshaderinc"        // sky, floor light, up to 8 lamps, own glow, sun with its shadow, haze: one sum, in light
```
```gdscript
var l := LgtPlace.make(self, {"sun": ["fff0b8", 1.1, [-38, 52]], "sky": "8fa6d8", "floor": "a8653f", "haze": ["c9d6ee", 14, 60]})
l.lamp(Vector3(2, 2, 0), "ffb35c", 1.6, 5.0)            # goes into the sum, not into the engine
l.wear(node)                                            # shelf models: StandardMaterial3D -> our shader, pictures and normals stay
LgtEnd.make({"curve": "agx", "white": 6.0, "glow": 0.4})     # Environment with all its bright range; never a plain background colour under glow
LgtShadow.set_level("phone")                            # filter and size that really work: phone, middle, high
LgtGlow2D.on(view)     LgtGlow2D.hot(Color("ff9a3c"), 2.5)        # 2D: a halo only round what is hot
LgtMark.at(world, place, "scorch", 1.4)                 # lies on floor, steps and stones
LgtTraces.on(ground, Rect2(-20, -20, 40, 40)).press("step", at, turn)        # snow, sand, mud, ash; heals slowly
```
**Rules the kit keeps by itself.**
- One DirectionalLight3D. A second one, with or without a shadow, is refused with the reason; a fill is a colour in the sum. A hidden sun would make everything black, so the kit answers with a moon of almost no strength.
- Colours are handed over as screen values; `to_line()` once, inside. No `pow(2.2)` before ALBEDO anywhere.
- Glow is never switched off, only set to intensity 0, or the bright end is cut.
- 2D glow asks for `hdr_2d` at the start of a game. In a pixel game it is made in the large picture, not in the small one.
- `DrawableTexture2D.blit_rect` is "experimental" in the engine: one class touches it, and it is warmed up while loading.

**Mends.** `rig_body.gdshader`: ATTENUATION is multiplied twice, so the set shade colour never shows in a cast shadow. `arn_world:42,90`, `war_grass:25`, `relay-yard/art/surface:30`: colour turned twice. `arn_stage:117,141,144`: settings that do nothing. `war_quality:9,27`: glow off cuts the bright end. All were tuned by eye against the fault, so every place needs new values and a new look.

**Limits.** 8 lamps in a sum. At most 90 lines of shader that run for a pixel with one lamp. LgtTraces one picture of 512 x 512. Marks: 24, none on people (height limit). No sky mirror in the sum: wet floors and mirrors keep their own shader.
**Bench.** `kit/light/tests/board.png`: one room, two bodies, one shelf model; the old way and the new way, at noon, at night with three lamps, in the phone level. `glow2d.png`: a lava room and a blade, with and without. `traces.png`: a fighter's way through snow. Beside them arena and warden before and after.
**Tests.** Floor and three balls: with a shadow the lit colour is within 3 of 255 of the same scene without one (red with a StandardMaterial3D: 41 off today). A second sun is refused. A lit ball at sun 5 has at least 12 steps of brightness in every level. The shade of `rig_body` in a cast shadow has the hue of `shadow_tint`. No glow in a 2D picture without a hot colour. A mark draws on a step 0.2 m high and not on a body. A trace is there after 600 steps and weaker after its healing time.
**Good is** when a stranger who sees the two boards points at the new one, for every pair, and arena and warden look better than before to a strict reviewer. If a place looks worse, its values are not finished; the sum stays.

**Steps.** 1 sum, place, wear (330). 2 end, shadow levels, arena, warden and yard mended with new values (260). 3 2D glow (110). 4 marks (140). 5 traces (180). Total about 1,020.
**Sources.** E (facts and formulas): `scene.glsl` 2125-2180 bicubic look-up for the traces (**ported, notice**), `tonemap_inc.glsl` 115-165, `texture_storage.cpp` 1206-1240, 1371-1470. E49 `scene.glsl` 2467-2544: the two fades of marks (**ported, notice**).
**Does not do.** Moods, colour tables, looks (that is `mood`), lightmaps, soft light by distance field in 2D (`paint`, later), people of the painted and the ink look.

### 2. `even`: smooth on every screen

**Goal.** On a phone with 90 Hz or a screen with 144 Hz the hero glides, the planted foot stands, and the scarf stays on his neck.

**What is there.** `PicDoll` mixes his shape between two steps (`pic_doll.gd:206-228`), but not his place. `RigBody3.pose()`, `RigPose._leg` with an exact two-bone IK, `RigTails`. Everything moves in steps of 1/60 s, and that stays.

**Calls** (classes `Even`, `RigSprings`)
```gdscript
Even.keep(self)                             # above 66 pictures a second: SceneTree.physics_interpolation on, physics_jitter_fix 0. Below: nothing changes
Even.jump(node)                             # after a door, a new round, a camera cut
body.feet(0.0, 0.18, tilt_l, tilt_r)        # RigBody3: height of the floor under each foot; hips sink to the lower one
RigSprings.wear(skeleton, {"mane": ["Mane1", "Mane6"]}, {"stiff": 0.8, "drag": 0.1, "balls": [...]})     # long hair, ears, tails of shelf models
```
```
godot --headless --fixed-fps 144 -s kit/even/tools/even.gd -- scene=res://game/main.tscn nodes=Hero,Camera do="hold right for 90"
```
gives for each node how evenly it goes at 90, 120 and 144 Hz, and whether the foot jumps.

**How.** The one switch is the engine's own `get_tree().physics_interpolation`; every kit asks that and nobody asks the screen (`screen_get_refresh_rate` is -1 in the browser). `ActPixelView.smooth` calls `Even.keep` itself; pixel pictures never do. `RigBody3` keeps two sets of bone turns and mixes them in `_process` (seed: `T/motion/rig/f.gd`); `joint()` and all hit data go on reading the step.
**The part the readers did not see, and the largest:** what is drawn by the step in world places (FxFeel is `top_level`; trails, dust, cloth, ropes, `RigTrail`, ghosts) stands still between two steps while the hero glides. First list them all, then for each: hang it on him in his own places, or mix its last two drawings, or let it be (dust, sparks: nobody sees it). `kit/feel` belongs to nobody here: what must change there goes into the hand-over with the lines.

**Limits.** Up to 66 pictures a second not one pixel differs from today. Above it the picture is at most one step (17 ms) behind the rules; a fighting game may say `Even.keep(self, false)`. Mixing a body under 0.05 ms. Rules, replays, state hashes: untouched.
**Bench.** `kit/even/tests/ways.png`: way of hero, camera and planted foot over 40 pictures at 144 Hz, today and after, 2D and 3D; and a slope with both feet down, before and after.
**Tests.** With `--fixed-fps` 60, 90, 120, 144 (each under 20 s): post in the world never 0 px and then 11 (red today); the planted foot of `PicDoll` moves under 1 px and that of `RigBody3` under 4 mm a picture (engine alone: 15 mm); scarf and neck never more than 1.5 px apart; a door does not smear; at 60 Hz the pictures are byte for byte the same; the hash of `test_act_same_way` too. Stairs in warden: no sole over 2 cm above or below the step. Springs swing the same at 30 and 144 Hz.
**Good is** when nobody can tell in the way picture where a step begins.

**Steps.** 1 `Even`, view, camera, doll (150). 2 measure tool (110). 3 bodies and 3D cameras (130). 4 what hangs on people (150). 5 feet on steps and slopes (120). 6 springs (90). Total about 750.
**Sources.** E only, used and not copied: `main/main_timer_sync.cpp:349`, `scene/main/scene_tree.cpp:2094-2098`, `renderer_canvas_cull.cpp:352-356`, `camera_3d.cpp:71-77`, `spring_bone_simulator_3d.cpp:1820-1879`.
**Does not do.** A higher step rate, pixel pictures, online rollback, IK by engine nodes.

### 3. `answers`: tools that say why

**Goal.** An agent that breaks something sees the values at that moment, sees the slow function by name, and hears before the player what is broken in a finished game. So it gets to the feel sooner and has more rounds for it.

**What is there.** 15 tools in `tools/godot`: `game` (start, step, until, eval, set, perf, record, replay, errors ...), `script check`, `studio check`, `look judge`. The game stands still between two calls. Two trial patches of the reader: `T/mcp/values_at_error.diff`, `growing_names.diff`.

**Calls**
```
game errors                      ->  m.gd:13 Invalid access to 'name' on Nil (step 5)
                                      there: power = 3, how = sword, self.hp = 7, self.target = <null>
game perf n=120                  ->  ... Foe.look_for_hero: 41 % of the scripts, 300 calls a step; 9 lamps on "Wall", 8 are lit; lost nodes: "Spark"
studio check                     ->  arn_stage.gd:117 shadow_blur does nothing in this renderer. Use LgtShadow.set_level or the project setting ...
game step n=60 show=hero.position.y every=4        ->  the row, lowest, highest, and when
game reload                      ->  changed scripts read again while the game stands at the boss; refuses when a variable is new
game roam n=3600                 ->  presses every button, uses every key, opens every scene; what broke, and a file that plays the way there
look judge (3D)                  ->  "Chair hangs 0.3 m in the air", "Rock2 is turned inside out", "3 things lie at 0,0,0"
```
**How, and the traps that are known.**
- Start with `-d --ignore-error-breaks`; without the second word the game stops for ever at the first error. This is the one good idea in the owner's own fork (`src/index.ts:1091`), made safe. Drop warnings whose function is `GDScript::reload`. Not for `watch=true`. Values only for new errors (2 ms each).
- `EngineDebugger.profiler_enable("scripts", true)`, then read the list that begins with `ACCUMULATED`. Say **share**, never "ms on the phone".
- A hang: SIGINT, read `Debugger Break` and `bt`, `lv`; the old way is the second try. Linux only until somebody tries another system.
- Reload in order of inheritance with all children. A new variable reads `null`, a child that was not reloaded reads the wrong value: both were seen, so refuse.
- `roam` presses new things first and keeps away from what ended the game before. It also tries the clumsy player: the key that ended the round pressed too soon, held down through the end, one key in rhythm with closed eyes. It finds no wrong rules and no level that cannot be won: say so in the answer.
- The dead names (about 35) with one line each on what to take instead: `T/pictures.md` section 5. Only for projects in Compatibility. It also tells: two DirectionalLight3D, glow over a plain background colour, adjustments without glow, no shadow filter for phones, over 15 lights on one 2D thing.
- 3D judge: five rays and not one; only "inside out" and "at 0,0,0" are faults, the rest are hints; its limits are set on arena, warden, the yard and the shelf before anybody believes it.
- `@onready var x := $Y as Z` gives null without a word: one text rule in `check_code`.

**Limits.** No op for what an answer can carry. The list of tools stays under 14,000. Start of a game at most 10 % slower. Wrong alarms of the dead names on our arcade: none.
**Bench.** A broken toy with 12 planted faults (null, slow loop, endless loop, dead setting, floating chair, a button nobody hears, a second round that starts by itself ...): how many the tools tell without a question, before and after, in one table.
**Tests.** One for each call above, each red without its thing; a wrong name, a crash and a stop leave no process behind; the toy's list as told; the whole `tools/godot` suite green.
**Good is** when a fresh agent mends 10 of the 12 faults without adding one print.

**Steps.** 1 values, quiet warnings, hang, shorter list (190). 2 slow functions, lost nodes, lamps (150). 3 dead names (190). 4 rows and reload (200). 5 roam (270). 6 3D judge (240), after the judge of `doors` rests. 7 names that grow: audio buses, 3D tile libraries, state machines (25), and a body for a mesh, `{"do":"body","shape":"hull"}` (130). Total about 1,400; if it grows, step 7 falls.
**Sources, ported with notice.** youichi-uda/godot-mcp-pro 0ce12790, **only** `addons/godot_mcp/mcp_smoke_session.gd` (581 lines) and `commands/smoke_commands.gd` (MIT, (c) 2026 Youichi Uda). satelliteoflove/godot-mcp aba03947, `mesh_validator.gd:19-361` (MIT, (c) 2025) and its `docs/recipes/runtime_geometry_audit.txt` (MIT, (c) 2026 Pilfered Parrot Global Industries). hi-godot/godot-ai 2e4e5605, `physics_shape_handler.gd:415-502` (MIT, (c) 2025 Godot AI contributors).
**Does not do.** Breakpoints, language server (1.4 GB of memory for the arcade), moving files, other apps' settings, C#.

### 4. `hand_out`: a game one can give away

**Goal.** The owner says "let my friends play it" and gets a web page with the game's own picture that starts on a phone, and files for Windows, Mac and Linux with the game's own name and icon.

**What is there.** `project export` (one preset, checks, "It was not played"), `proof/web-play.cjs` (plays a web page with keys, touch, pictures, loudness), `proof/build.sh` (zips, only for the arcade), the skill `ship-it` (steps 5 to 7 by hand).

**Calls**
```
project export preset=Web small=true          # 48.6 MB become 18.8 MB to load, on any host
project try preset=Web                        # played: first picture after 5.3 s, no errors, a key moved the hero; one picture
project hand_out                              # all of it: check, number, exports, tries, zips, list for the person
```
`hand_out` makes `build/out/my-game-0.3.1-web.zip`, `-windows.zip` ..., `SHA256SUMS.txt`, `hand-out.json` (file, size, sum, tried or not, commit) and says what the person must click, with the `butler push --dry-run` lines. **It never uploads, signs or logs in.**
**How.**
- *Name, icon, number:* `application/modify_resources=true` with product name; version fields empty, so all take `config/version`. The engine writes the Windows icon itself from the `.svg`, on Linux, without other tools (tried by the reader).
- *Own page:* the game's key picture, a bar in its colours, "tap to play" (browsers keep sound shut until then), full screen, "turn your phone", plain words when the browser is too old or the file was opened from the disk.
- *Small:* gzip of `index.wasm` and `index.pck`; ten lines in the page put the browser's `DecompressionStream` behind `fetch`. The plain files stay for browsers without it. A choice, because hosts that compress gain nothing and it starts later on this machine (8.2 s against 5.3 s, one run each).
- *Try:* the packed game with `--main-pack` in an empty folder; the Linux file with `--headless --quit-after 60`; the web page in Chrome through its debug port with Node's own WebSocket (seed: `T/editor/web.mjs`). No package is needed. No Chrome: "not tried in a browser".
- *It hears pitch:* `web-play.cjs` gets `pitch`: strongest tone and loudness. With it one note of the band is proven in the browser.
- *Refuses:* red check, `com.example`, the studio's icon, missing credits. Leaves out, and says so: every system whose template is missing.
- *Starters:* pictures come in sharp from the first import (`[importer_defaults]`), `agile_event_flushing` for slow Android phones, shadow filter for phones in 3D ones, `for_mobile=true` for 3D on the web.

**Limits.** Page without the game under 60 KB plus the key picture. `hand_out` for the starter under 6 minutes here. Web limits of itch as in `T/builders.md` section 2, looked up again on the day.
**Bench.** The page at 1280 x 720 and on a tall phone in three moments (loading, tap to play, running), beside today's black page; the table `hand_out` prints for the starter.
**Tests.** Name, number and icon sizes read back out of the `.exe`; the small page and the plain page give the same picture after 60 frames; a browser without `DecompressionStream` (taken away in the test) takes the plain file; a broken `.pck` is red in `try`; a tone asked for at 882 Hz is heard at 882 and not at 441; `hand_out` refuses each placeholder; a second run gives the same sums, times apart.
**Good is** when the owner opens one link on a phone and plays within ten seconds of the tap.

**Steps.** 1 presets, starters (80). 2 try, browser (210). 3 page, small files (230). 4 `hand_out` (380). 5 pitch, `build.sh` calls `hand_out` (80). Total about 980.
**Sources.** E `misc/dist/html/full-size.html`, `platform/web/js/engine/preloader.js` (MIT, **shell ported, notice**), `platform/windows/export/export_plugin.cpp:195`, `editor/export/editor_export_preset.cpp:595`. The owner's fork godot-build-scripts b6c02ee3 (MIT), ideas: left-out parts with a message (`build-release.sh:12-28`), sums (`:458`), channels and version (`publish-release.sh:189-193`). gamedev-skills 2edd54a2 (Apache-2.0), idea: dry run first.
**Does not do.** Own engine builds, signing, Android and iOS, uploads.

---

## 4. Notes for the packages of others

**Running now**
- **`sound` (first of all, about 20 lines).** In a browser the band plays false notes and there is no hall. `play_stream(s, from, db, pitch, AudioServer.PLAYBACK_TYPE_STREAM, player.bus)` in `/home/user/wt/band/proof/arcade/kit/sound/snd_layers.gd:315`, `snd_talk.gd:174`, `snd_band.gd:297`, `snd_air.gd:188`, and `player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM` in `SndBox.make_player`; one switch `SndBox.browser_mixes`, on. Facts: E `audio_stream_polyphonic.cpp:241-263`, `project_settings.cpp:1755`, `ProjectSettings.xml:484-488`. Price: about 10 ms, crackling when a slow machine stalls. Until then the low pass and limiter of `05-SOUND.md:90,117,119` do nothing in a browser. Also: `AudioServer.lock()` / `unlock()` round the loop that starts the layers of one blow (`audio_server.cpp:2083`), else they can fall 11.6 ms apart; QOA keeps layers in step, IMA-ADPCM cannot start in the middle (`audio_stream_wav.cpp:79`); a blade with a known blow may begin earlier by `AudioServer.get_output_latency()`, at most 4 steps; never `set_stream_volume` in 4.7.2, it clicks (`audio_stream_polyphonic.cpp:155`).
- **`people`, painted look, ink look.** Keep your own light. The painted look adds in screen values on purpose: so no DirectionalLight3D beside yours and no glow or curve change without a new look at the picture. `texture(colour)` marked `source_color` is **not** turned to light by this renderer; in a sum of light call `to_line()` once (`scene.glsl:2398`, `flesh_skin.gdshader:28`). Heads: limit angle, damping near the limit, a timed way over when the target passes behind: E `scene/3d/look_at_modifier_3d.cpp`, "Detect flipping".
- **`bang`, `mech`.** Rules that judge a blast sheet, as numbers: O/HoangLong256_spritefx (e5867cc0, MIT, (c) 2026 Long Nguyen) `references/verify.md:40-69`: brightest picture not after the biggest, smoke lives 1.3 times as long as fire, flash 33 to 100 ms, no pop over 0.25 of the shape, nothing left at the end. Run ours against them. A soot mark that lies on steps: `LgtMark` when it is there.
- **`ground`.** At most 15 Light2D reach one drawn thing, the 16th vanishes without a word (`rasterizer_canvas_gles3.cpp:860`). `stg_light` is free of it: stay with it.
- **`place`.** Nothing.
- **`judge`.** `answers` adds 3D later in a file of its own, `gd/bridge_solid.gd`; leave one call for it.

**Later**
- **`mood`.** Stands on `light`: takes `LgtPlace`, `LgtEnd`, `LgtShadow`, does not make its own Environment. Its `"fill"` lights become colours of the sum: a second DirectionalLight3D doubles the picture (section 1). Order in the end pass: glow, contact dark, curve, brightness, contrast, saturation, colour table; the table needs `adjustment_enabled` (`shaders/effects/post.glsl`). SSAO reads only `enabled, radius, intensity` (`rasterizer_scene_gles3.cpp:2990`). AreaLight3D works here, 8 a thing, no shadow (`light_3d.cpp:641-782`): good for windows and tubes **indoors, where no true sum is used**. Quiet bands in dark skies with the noise of `sky.glsl:134-138`.
- **`paint`.** 2D glow through `LgtGlow2D`. Soft lamp with shaft and contact dark from the distance field: draft `T/pictures/t3/sdf.gdshader` (small dots left, phone speed unknown). The screen texture is copied once in 2D: a second effect needs a BackBufferCopy (`rasterizer_canvas_gles3.cpp:440-452`).
- **`moves`.** Its last step begins after `even`. A painted head: the rule of `look_at_modifier_3d.cpp` instead of 0.15 a step.
- **`weight`.** The mesh touches, not the bone (a fist reaches 66 to 91 mm further); reach at most 93 %, let go over the last third; two movers blend with `k = (S(u)-S(u0)) / (1-S(u0))`; take a slice of a clip, never stretch it: O/htdt_godogen (07eaa1d1, MIT) `skills/asset-gen/motion.md`. Springs through `RigSprings`; ask bones only in `modification_processed` (`skeleton_3d.cpp:408-416`). Films call `Even.jump` at every cut.
- **`beast`.** TwoBoneIK3D for legs, SplineIK3D for snakes, springs always by the step (`skeleton_3d.h:191`: the standard is by the picture, and the same mane swings 0.37 m at 30 Hz and 0.27 m at 144).
- **`show`.** A Tween runs by the picture unless `set_process_mode(TWEEN_PROCESS_PHYSICS)`, and never stops for `ActStep.freeze`. What moves in `_process` must not be mixed by the engine (`physics_interpolation_mode = OFF`).
- **`diorama`.** 3D rooms from a list: take the core of O/callmemhz_godot-map-builder (59fc5051, MIT, (c) 2026 callmemhz) `core/brush_geometry.gd:22-277`, `brush.gd:187-494`, `brush_baker.gd:35-195`: walls, doors, stairs, arches, textures that never stretch. A lamp with a shadow is added on the screen too (section 1), so its three lamps with shadows need a trial first.
- **`starts`.** Begins after `light`, `even`, `hand_out`. Hitch of a slow phone: 3 steps at most in one picture instead of 8 is fairer in a fight (`Engine.max_physics_steps_per_frame`).
- **Skills and chapters (coordinator).** Chapter 27: the facts of `light`. `04-FEEL-AND-MOTION.md:164` and `08-GODOT-TECH.md:217` tell to turn interpolation on: right for smooth 2D, wrong alone for our 3D bodies. `look-and-light`: a table "what they say, what it means, our call, what to watch" ("it looks like plastic"), idea from gamedev-skills `game-visuals/SKILL.md:32-42`. Shelf: `phantom_camera` sets `physics_jitter_fix` to 0 for the whole game (`phantom_camera_manager.gd:79`), so a 60 Hz game trembles; put 0.5 back.

---

## 5. Needs a yes of the owner

| What | Why a yes | What it would bring |
|---|---|---|
| Compile our own smaller web engine (2D, 3D) | downloads of tools, an hour or more of the whole machine | part of 10 MB; how much, nobody has measured. One build is measured before more is written. Or the owner presses "Run workflow" on `web_builds.yml` in the fork |
| Signature for Windows, account at Apple | costs money, a person's name | no warning when friends open the file |
| Android key and Google's kit | a key that must never be lost, a large download | a file for phones without the browser |
| itch.io or another place | account, login, the upload itself | a link. `hand_out` prepares everything until there |
| Going from 4.7.2 to 4.8 (out since 10 December 2026 by the fork's changelog) | all kits and tests again | nothing that these packages need |

---

## 6. Dropped, and later

**Dropped**
- *More functions for the sake of the list:* breakpoints by line (values at the error give the use), debug adapter, visual shaders, C#, usage reports, pictures to outside services, assets from the net without a checked licence.
- *Language server on demand:* 1.4 GB of memory; our one-file check takes 2 s.
- *Half the time for `script check` with one load:* tried only on a noisy machine, and it could lose the check for missing methods. A trial for the `answers` builder if time is left, not a promise.
- *A command that connects other apps:* it writes outside the project, places not checked.
- *Engine nodes instead of ours:* light in 2D pixels, spring bones for our 27 bones, IK, AnimationTree. Ours fit better.
- *Trail3D, Decal, bone scales:* only in 4.9. Marks and trails we have or build.
- The factory course of gdquest, nexus-importer, the role skills of Donchitos: no better games from them.

**Later, in this order**
1. `rooms3`: 3D rooms from a list as a kit of its own, if `diorama` does not take the core.
2. Effect sheets from data (portal, frost, lightning, slash, summon) and the checks as `picture effect_check`: spritefx, MIT, needs Python with numpy and Pillow. Not run yet.
3. Any human model on one skeleton (`_subresources`, BoneMap; word lists E `bone_map_editor_plugin.cpp:535-1350`). Renaming is tried, moves of one body on another are not.
4. Walls of tiles with chance, light blockers and moving tiles (`tile_set.cpp:1412`, the chance is tried).
5. `project move`, presets for Android, clean loops for music and moves, sentences that test whether agents find our 18 skills.

---

## 7. Not checked
- Everything was seen on a graphics card made of software. No phone, no real 90 or 144 Hz screen, no Safari, no Windows or Mac.
- The true sum with glow, haze, lamps and MSAA together; whether a sun of energy 0 is still drawn; how much the 8 lamps cost.
- Whether mixing feels late in the hand of a fighter. The owner should try both.
- `mesh_validator.gd`, the smoke session, spritefx and the map builder: read, never run.
- That the kits' tests stay green under these changes: no suite was run for this plan.
