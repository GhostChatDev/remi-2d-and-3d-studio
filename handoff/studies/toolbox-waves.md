# Plan: ten build packages from the seven examinations

Written from the seven examiners' findings, checked in the joined tree `/home/user/wt/all` (commit 0c2c680, nothing in it changed). Tools, kits, art and small benches only. No whole games.

**Contents:** 1 What I checked myself. 2 Common rules for every builder. 3 Step 0, before anybody starts. 4 Who owns what, and the order. 5 The ten contracts. 6 Outside material with licences. 7 Dropped and later. 8 Scores. 9 Not checked.

---

## 1. What I checked myself

| Claim | How I looked | Result |
|---|---|---|
| Background copies of a painted place show hard lines; ground is a flat blue slab | `gaps/painted/out/now_sheet.png`, `seam_bg9.png` | True. After the seam cut the join is not visible any more |
| A painted foe launched into the air stays stiff | `foe_sheet.png`, `kit/pic/pic_skin.gd`, `pic_doll.gd` | True: `moves = DrwMoves.ALL`, `DrwFoeMoves` is never taken for an `ActFoe` |
| Painted heroes can already do kicks and hits of the 3D clips | `gaps/fight2d/probe/pic.png` | True as a trial: hands stay open, the weapon stays in the hand, punches are short |
| No slopes in the 2D kit | `ActMap.SIGNS`, `act_body.gd` | True. Step-up works only in the air |
| 14 tile sheets are mostly one shape in other colours | `gaps/hibit/tiles.png`, `SprTiles.STYLES` | True |
| Explosions are flat stars | `gaps/rungun/booms.png` against `boom_try.png` | True. The trial is clearly better; its last smoke falls into loose balls |
| Machine damage is black dots on an unchanged outline | `gaps/rungun/mach.png` | True |
| 3D fighters look like plastic dolls | `arena/2_low_furnace.png` against `gaps/fight3d/out/board.png`, `back.png`, `upper.png` | True. The trial bodies are far better, but have half-open fists, jagged hems, a hard hairline, too much shine. **The clothes and hair in that trial came from a package I drop** (see 6), so they must be made anew |
| No reaction to where a blow lands, no blink, no mouth | `kit/rig` read and searched | True |
| All 8 songs are 8-bit, 22,050 Hz, mono; no sampler, no hall | `file` on the songs, search in `kit/sound` | True. There are 22 effects at 16 bit, 44.1 kHz |
| The big blast is hard to hear on a phone or laptop | my own measure: `run_big_blast.wav` has 86 % of its strength below 200 Hz, `kit/sound/wav/blast.wav` 77 % | True. Small speakers play little below 200 Hz |
| No sound rows for the hero's shot, charge and blast | `SndLayers.TABLE` | True |
| No cries, no speech blips, no weather, no held whirl | searched all kits | True |
| Godot's standard font is used by touch buttons and the viewer; our own font is a tiny pixel one | `tch_pad.gd`, `look_paper.gd`, `act_text.gd` | True. `gaps/tools/board2.png`: open fonts look much more finished |
| A new game stands in a black frame at 1280 x 720 | `gaps/tools/starter1.png` | True, and `CONTRACT.md` says so on purpose for 480 x 270. Still the first thing a player sees |
| `AGENTS.md` does not name the shelf, the Godot tools, the room kit or chapters 43 and 44 | read it | True |
| One creature recipe can become a 3D body | `gaps/rpg3dindie/three.png` | True and charming; feelers and antlers lie in one plane |

Already there, so not proposed: hero from pictures, the lit room kit, live painted dolls, 25 hero moves, wet floor, wind, hair and cloth, the reacting band, online play, the monster rules, the MCP tools, 24 shelf items.

---

## 2. Common rules for every builder (part of every contract below)

1. **Own copy of the repository.** Touch only the files your contract gives you. If you need a change elsewhere, write it in the hand-over, do not make it.
2. **Steps of at most 400 changed lines of our own code**, each complete and green alone. Tests, data, pictures, sounds and `*.uid`/`*.import` files do not count. Total for a package about 1,500 lines.
3. **Test first.** `extends TestKit`, `tests/test_*.gd`, one file under 60 s, and it fails when its thing is removed. Python tools have `tests/test_*.py` like `tools/pictures/tests`. A new kit has `kit.json` and passes `test_kits_alone`.
4. **Kits hold no pictures, models or sounds of others.** Those go to the shelf, one folder per item, with the maker's licence file.
5. Typed GDScript, tabs, `##` head that says what it is and shows the call. Godot 4.7, **Compatibility renderer**, 60 steps a second, rules apart from picture. No `games/`, `front/`, `Launcher` in a kit.
6. References give feel only: no name, look, level, tune or signature move of another game. Every person, creature and machine is our own.
7. **Beauty is proven by a picture somebody looked at**, not by a test. Every package makes its bench picture with one command, and the builder writes one honest line about what still looks wrong in it.
8. ActJuice.calm (less motion) and no flashing faster than 3 a second hold for every effect.
9. The machine is slow and shared: `nice`, no whole test suite, own `XDG_DATA_HOME`. Pictures: `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 -s <script>`.
10. **Hand-over** (text in the final report, not a file in the tree): the `CONTRACT.md` block of your kit, the chapter section, your line for `AGENTS.md`, credits, what was not checked. The coordinator alone edits `AGENTS.md`, `README.md`, `CONTENTS.md`, `UPGRADE-LOG.md`, `proof/arcade/CONTRACT.md`, chapter files, `index.html`, `starters/README.md` and generated tables.
11. Words said to a user follow the style of `hero.py`: a refusal says what to do, every answer ends with `next: ...`.

---

## 3. Step 0: the doors (coordinator, one change of about 200 lines, before anybody starts)

Four things several packages need, so that nobody waits or collides:

- **Shelf entries as own files.** `shelf/items/<name>.json` (same fields as an entry in `shelf/shelf.json`) is read in addition to the list. Files: `tools/shelf.gd`, `shelf/tools/tables.gd`, `shelf/tools/pack.gd`, the tests that list items. So four builders can add items at the same time.
- **Licences the shelf accepts:** CC0-1.0, MIT, BSD, Apache-2.0, OFL-1.1, and **CC-BY-4.0**, which refuses an entry without a `credit` line that names maker, title, link and licence. New kinds: `people`, `sounds`, `letters`. Test: an entry with a licence that is not on the list turns red.
- **Two shapes that two packages share**, written into `CONTRACT.md` before both begin: `place.json` (contract 1) and `ActMap.outline()` (contract 6).
- **The names of the ten face shapes** (contract 4 makes them, contract 8 moves them).

---

## 4. Who owns what, and the order

| # | Key | Owns (nobody else touches it) | Waits for |
|---|---|---|---|
| 1 | `place` | new files in `tools/pictures/`: `place.py`, `plc_*.py`, `tests/test_plc_*.py`, `tests/place/` | step 0 |
| 2 | `paint` | new `proof/arcade/kit/paint/` | step 0; the sample place is its own, so it need not wait for 1 |
| 3 | `bang` | new `proof/arcade/kit/bang/`, new `proof/arcade/kit/mech/` | nothing |
| 4 | `people` | new `tools/people/`, new `shelf/art/shelf/people/`, `shelf/items/people.json`, new files `kit/rig/rig_flesh.gd`, `kit/rig/flesh/`, `kit/rig/tests/test_rig_flesh.gd` | step 0 |
| 5 | `moves` | `kit/draw/` whole; `kit/action/act_hero.gd`, `act_hero_move.gd`, `act_attack.gd`, `act_clips.gd`; in its last step `kit/pic/` | last step waits for the review of the hero from pictures |
| 6 | `ground` | `kit/action/act_map.gd`, `act_body.gd`, `act_world.gd`; new files `kit/stage/stg_ground.gd`, `stg_lamps.gd`, `stg_words.gd`, `kit/stage/grounds/`; in its last step `stg_room.gd` | last step waits for the room "The Held Moon" |
| 7 | `sound` | `kit/sound/` whole, new `tools/sound/`, new `shelf/art/shelf/band/`, `voices/`, `announcer/` and their entries | step 0 |
| 8 | `weight` | new files `kit/rig/rig_weight.gd`, `rig_react.gd`, `rig_face.gd`, their tests; new `kit/cine/`; new `tools/moves/`, `shelf/art/shelf/fight_moves/` and its entry | step 0; faces wait for step 3 of 4 |
| 9 | `starts` | `kit/action/act_hint.gd`, `act_menu.gd`, `act_text.gd`, `act_pixel_view.gd`; `kit/touch/tch_pad.gd`, `kit/look/look_paper.gd`; new `kit/versus/`, new `kit/duel/`; `games/street/`, `games/arena/`; new `starters/*`; new `shelf/art/shelf/letters/` and its entry | letters at once; the starters come after 3, 5, 7 |
| 10 | `beast` | new `proof/arcade/kit/beast/` | nothing |

**Nobody edits:** `kit/feel/`, `kit/sprite/`, `kit/rpg/`, `kit/fight/`, `kit/net/`, `kit/test/`, `kit/action/act_foe.gd`, `act_boss.gd`, `act_pattern.gd`, `act_shots.gd`, `act_camera.gd`, existing files of `kit/rig/`, `tools/godot/`, `tools/studio.gd`, all other games. They are used as they are, through signals, `painter`, `style`, `has_clip` and `add`.

**Order.** This machine has 4 cores and is already full, so at most four or five builders at once:

- **Wave 1:** `place`, `bang`, `people`, `ground`, `sound` (and the letters step of `starts`, which is small).
- **Wave 2:** `paint`, `moves`, `weight`, `beast`.
- **Wave 3:** the rest of `starts`, because a starter should show the new things. Then the coordinator writes chapters, `AGENTS.md` rows and the skills.

If only three can be built: `place` + `paint` (they belong together), `bang`, `people`.

---

## 5. The contracts

### 1. `place`: a painted world from a few pictures

**Goal.** The player walks for minutes through one unbroken painted landscape with depth, instead of seeing the same picture stuck together with visible lines.

**What it makes.** `tools/pictures/place.py`, sister of `hero.py`: orders the pictures word for word, cuts them, joins them without a seam, matches their light, and writes a finished pack that `kit/paint` opens.

**Owns.** New files in `tools/pictures/` only: `place.py`, `plc_order.py`, `plc_seam.py`, `plc_match.py`, `plc_props.py`, `plc_ground.py`, `plc_pack.py`, tests, a sample place painted by code in `tests/place/`.
**May not touch.** `hero.py` and every `pic_*.py` (under review). It may import `pic_key`, `pic_size` and `pic_litter`.

**Calls.**
```
python3 tools/pictures/place.py order --what "a river ford between willows, late summer evening" --light left --out art/ford
    prints 7 texts for the picture maker: sky, far, middle, trees, props on one ground colour, ground, near
python3 tools/pictures/place.py check art/ford          says what is wrong with each picture and what to order again
python3 tools/pictures/place.py cut art/ford            joins, matches, cuts, writes place.json and look.jpg
python3 tools/pictures/place.py cut art/ford --pixel 270 --colours 48        the same place as pixel art for kit/stage ("picture" stroke)
```

**How (all by code, no model, no network; Pillow and numpy).**
- *Join:* two pictures, or the two ends of one, overlap by a sixth; the cheapest line through the overlap is found (dynamic programming on the colour difference), blended over 8 px. Measure: the step across the join is under 1.5 times the usual step between neighbour columns.
- *Match:* colours in OKLab. Every layer gets the mean and spread of the sky's light, less with nearness; haze by depth. If a picture is lit from the other side, it is **told**, not repaired.
- *Props:* cut from one ground colour, each with the line where it stands, packed into sheets.
- *Ground:* from one picture four strips: top edge, side, fill, steep rock, each endless.
- `look.jpg`: the whole place in small, three screens wide, with a body for size.

**Format `place.json` (shared with 2, frozen in step 0).**
```json
{"format": 1, "name": "ford", "view": [1920, 1080], "size": [5760, 1080], "horizon": 610,
 "light": {"from": [-0.5, -0.8], "colour": "ffe2b0", "shade": "5a5f8f"}, "haze": "cfd8d2",
 "layers": [{"id": "sky", "files": ["sky_0.png"], "depth": 0.0, "y": 0, "loop": true},
            {"id": "trees", "files": ["trees_0.png", "trees_1.png"], "depth": 0.6, "y": 220, "loop": true, "haze": 0.25},
            {"id": "near", "files": ["near_0.png"], "depth": 1.35, "y": 760, "loop": true, "blur": 3}],
 "ground": {"top": "top.png", "side": "side.png", "fill": "fill.png", "steep": "steep.png", "lip_px": 22},
 "props": [{"id": "willow", "file": "props_0.png", "box": [0, 0, 610, 780], "foot": [240, 690], "sway": 0.6}],
 "told": ["trees: lit from the right, the sky from the left"]}
```
`depth`: 0 stands still with the camera, 1 is the layer of the actors, above 1 is in front.

**Limits.** No PNG side over 2,048 px. One place of 7 pictures in under 90 s on one core, under 1.5 GB of memory, pack under 12 MB. Python 3.9.

**Takes from others.** Nothing.
**Bench picture.** `tests/place/before_after.png`: a strip three screens wide joined the old way and the new way, plus `look.jpg` of the sample. **And one real try:** the first real picture somebody makes with any picture maker goes through it before the chapter says it works. Until then the chapter says "not proven".
**Tests.** Join measure on 6 made pictures with a wrong end (and red without the seam search); wrong light is told; props keep their foot line; size limits; the ordered text names size, ground colour and light; every refusal says what to do.

**Steps.** 1 order and check (300). 2 seam and match (330). 3 props and ground (300). 4 pack, look, pixel output (250). Total about 1,180.
**Feeds.** New chapter 45 "Painted worlds", part A. Skill `painted-place`.
**Outside.** Nothing.

---

### 2. `paint`: the painted world alive in Godot

**Goal.** The hero runs over soft hills through grass that bends at his legs, with mist, light and leaves in the wind, and nothing on the screen looks like a copied tile.

**What it makes.** `proof/arcade/kit/paint/`, prefix `Pnt`.
**Owns.** That folder. **May not touch** `kit/stage`, `kit/pic`, `kit/feel`, `kit/action`.

**Calls.**
```gdscript
var place := PntPlace.open("res://art/ford")              # reads place.json, builds the layers; add_child(place)
place.light_on(hero)                                      # the hero takes light and haze of the place
var ground := PntGround.make(map.outline(), place)        # grass edge, earth, steep rock along any outline; or hills by hand:
var ground := PntGround.make(PntGround.hills([[0, 800], [600, 760], [1400, 860]]), place)
ground.walk()                                             # -> Array[PackedVector2Array], for whoever builds the collision
PntGrass.on(ground, {"high": 46, "thick": 1.0})           # bends in FxWind and at every body in the group "bends_grass"
PntWeather.make("petals", 0.5)                            # rain, snow, petals, leaves, fog, embers; .to("rain", 1.0, 120) changes in 120 steps
```
Command: `godot --headless -s kit/paint/tools/place.gd -- res://art/ford` tells the faults of a pack in plain words; `kit/paint/tools/look.gd` makes the picture and a short film.

**Data.** `place.json` from contract 1. `outline()` from contract 6: closed lines, clockwise as seen on the screen, the ground on the right-hand side. Both shapes are plain arrays, so the bench brings its own.
**What it draws.** Layers with mipmaps and endless repeat; haze by depth; soft shafts of light and a slow cloud shadow; near leaves out of focus; ground as mesh strips along the line with rounded corners and no stretched picture (a strip never bends more than 25 degrees between two points); grass in one MultiMesh; footprints of wind (`FxWind.at(x)`), a landing gust, drops that end on the ground, a still water mirror.

**Limits.** 1920 x 1080, Compatibility. At most 60 draw calls for a place with ground and grass, at most 6,000 blades on the picture, weather at most 900 pieces. GDScript side under 1.5 ms a step headless on this machine for a place, grass and rain. With `ActJuice.calm`: no sway above half, no near leaves.

**Takes.** Format from 1 (not its code), `FxWind`, `ActStep`, `ActCamera`. Ships its own sample place, painted by code.
**Bench.** `kit/paint/tests/film_ford.png` (9 pictures of one run through three hills, a jump, a landing) and one 1920 x 1080 picture with a `PicDoll` hero standing in it.
**Tests.** No gap and no overlap over 2 px between strips on 40 made outlines; grass bends away from a body and comes back; layers repeat without a jump at 20,000 px; draw calls counted; calm; a pack with a missing file says which.

**Steps.** 1 place and light (350). 2 ground strips and hills (350). 3 grass and water (300). 4 weather and tools (250). Total about 1,250.
**Feeds.** Chapter 45 part B. Skill `painted-place`.
**Outside.** Nothing.

---

### 3. `bang`: explosions with body, and machines that break apart

**Goal.** A blown-up tank rolls up in fire and black smoke, throws its wheels across the screen and leaves a burning wreck, so every kill feels like a reward.

**Owns.** `proof/arcade/kit/bang/` (prefix `Bng`) and `proof/arcade/kit/mech/` (prefix `Mch`). **May not touch** `kit/action`, `kit/feel`, `games/rungun`.

**Calls.**
```gdscript
BngBlast.at(world, Vector2(410, 180), {"kind": "fuel", "size": 64, "look": "pixel"})     # flash, fireball, smoke, dust, scorch, light, shake, sound id
BngBlast.chain(world, Rect2(380, 120, 90, 60), 7, 40)                                    # seven small ones over 40 steps, then the big one
BngStorm.on(world).casing(muzzle, Vector2(-1.4, -2.6))                                   # shells, splinters, sparks that fall and bounce
var crab := MchMachine.make(MchMachine.read("res://game/crab.json"))                     # a body with parts
crab.part_broke.connect(func(id: String) -> void: ...)      crab.state_changed    crab.wrecked
crab.take({"at": Vector2(436, 146), "dir": 1, "damage": 4, "weight": 2})                 # the same hit Dictionary as ActFoe.take; "at" says which part
```
Tools: `kit/bang/tools/bake.gd -- kind=fuel size=64 look=pixel out=...` (bakes the sheets again), `kit/mech/tools/mech.gd -- machine=... out=...` (all states of a machine in one picture, and its faults in words).

**Kinds.** `ground`, `air`, `fuel`, `metal`, `water`, `small`. Each in four different throws, so two side by side never match. Looks: `pixel` (few colours of the game's ramps, whole pixels), `painted` (soft edge), and a flat sheet for a 3D billboard.
**How.** Port the trial `gaps/rungun/boom.py` to GDScript: some 30 balls with noise on their skin roll outward, lit from the inside, cooling from white over orange to smoke. **Known fault to fix first:** at the end the smoke falls apart into separate balls; it has to stay one torn cloud and thin out from its edges.

**Machine data.**
```json
{"name": "kettle_crab", "ramps": [["1d1330","5a4038","c9a67c"], ["12182a","3a4a66","d0e4f0"]],
 "parts": [{"id": "hull", "shape": [["poly", 0, [-40,-10, 40,-10, 30,-46, -30,-46]]], "hp": 60},
           {"id": "gun", "on": "hull", "joint": [26, -34], "shape": [["tube", 1, [0,0,5, 34,-4,3]]], "hp": 18, "breaks": "flies", "leaves": "stump"}],
 "states": [{"below": 0.66, "dents": 3, "smoke": 1}, {"below": 0.33, "dents": 6, "fire": 1, "tilt": 6}],
 "wreck": {"burns": 240, "blast": "fuel"}, "ride": {"seat": [-4, -40], "enter": 14}}
```
Damage **changes the outline**: torn plates, open holes with ribs behind them, bent barrels, parts that hang and fall. `ride` (get in, get out, thrown out) is the last step and may be left out if the size is used up.

**Limits.** Sheets of the kit under 2.5 MB together, at most 128 x 128 px a picture, 24 pictures. A bake under 90 s for one kind. 600 loose bits in one MultiMesh, under 1 ms a step. At most 3 big flashes a second, none with calm.
**Takes.** `ActStep`, `ActJuice`, `ActWorld`, `FxPieces`, `FxWind`. Names its sounds only (`blast_ground` ...); contract 7 fills them, until then `SndBox` counts them.
**Bench.** `kit/bang/tests/board.png`: six kinds, eight pictures each, beside the old star; `kit/mech/tests/board.png`: two own machines in four states, plus a film of the last ten hits.
**Tests.** Every step of the smoke is one connected cloud until 60 % of its life (red with the trial's version); four throws differ by over 20 % of their pixels; colours only from the ramps in `pixel`; outline of a machine changes by over 6 % from state to state; a part that broke is gone from the hit box; storm keeps its count and time limit.

**Steps.** 1 fireball and bake tool (380). 2 smoke, dust, scorch, chain, looks (300). 3 storm (220). 4 machine, parts, states (380). 5 wreck, ride, tool (220). Total about 1,500.
**Feeds.** Chapter 37 part A, new sections "Explosions" and "Machines". Skill `run-and-gun`.
**Outside.** Nothing.

---

### 4. `people`: real human bodies for 3D fighters

**Goal.** The first look at a 3D fighter shows a person with muscles, a face, eyes that look at you, hair and cloth, not a plastic doll.

**What it makes.** `tools/people/people.py` builds a person from the CC0 human body data and fits it to our 27 bones, so every clip, blow and rule we have works at once. `RigFlesh` puts it on.

**Owns.** `tools/people/` (`people.py`, `ppl_*.py`, `tests/`, `folk/*.json`), `shelf/art/shelf/people/`, `shelf/items/people.json`, `kit/rig/rig_flesh.gd`, `kit/rig/flesh/*.gdshader`, `kit/rig/tests/test_rig_flesh.gd`, `shelf/tests/test_people.gd`.
**May not touch.** Existing files of `kit/rig` (`rig_body3.gd`, `rig_bones.gd`, `rig_looks.gd` ...). The hook is there: it hides `body.skin` and hangs its own mesh on `body.skeleton`.

**Calls.**
```
python3 tools/people/people.py get                       # reads the data files of the pinned commit into its own cache
python3 tools/people/people.py make folk/mara.json --out shelf/art/shelf/people
python3 tools/people/people.py look mara                 # front, side, back, face, fist in one picture
godot --headless -s tools/studio.gd -- add people ../my-game
```
```gdscript
var body := RigBody3.build(RigFlesh.look("res://art/shelf/people/mara.glb"))      # her own height and bones
RigFlesh.wear(body, "res://art/shelf/people/mara.glb", {"cloth": "3b2a5a"})
RigFlesh.hand(body, "r", "fist")                         # fist, open, grip, point
body.pose("hook", "active", 0.4)                         # everything else as before
```

**Data `folk/mara.json`.** `{"say": "tall ferry woman, broad shoulders", "height": 1.78, "targets": {"universal-female-young-maxmuscle-averageweight": 0.7, "stomach-tone-incr": 1.0}, "skin": ["a8653f", "5e2a1c"], "eyes": "7a5a2c", "hair": {"cut": "knot", "colour": "2a1a14", "cards": 90}, "wear": [{"piece": "trousers", "from": "tights", "cut": [0.06, 0.62], "loose": 0.02}, {"piece": "band", "at": "chest"}], "marks": ["scar_brow"]}`

**What must be better than the trial.** (a) *Fists:* closed over three joints with the thumb across, ready-made hand shapes instead of new bones. (b) *Hems:* clothes are cut out of the helper body (`helper-tights`, `helper-skirt`) along a clean line with thickness, not along the faces. (c) *Hair:* own hair cards with an own drawn strand picture and a soft hairline, plus fine down at the edge. (d) *Skin:* less shine, a red tone in the shade, pores from code. (e) *Sweat and dust* as one number.
**Ten face shapes** (names are frozen in step 0, moved by contract 8): `blink_l`, `blink_r`, `brow_down`, `brow_up`, `squint`, `jaw_open`, `grit`, `pain`, `shout`, `smile`.
**Twelve own people** of clearly different build, age and origin, told apart as black shapes. Adults only, dressed.

**Limits.** At most 24,000 triangles for a person with hair and clothes (faces under clothes are taken out), a `light` version under 12,000 for phones and web, 4 bones for a point, one 1,024 px texture set. Under 700 KB a person, under 7 MB the item. `RigFlesh.wear` under 60 ms. Compatibility renderer: skin by a shader with wrap light, no real scattering.

**Takes.** `RigBody3`, `RigBones`. The trial `gaps/fight3d/mine/mkbody.py` (146 lines), `proj/skin.gdshader`, `hair.gdshader` as a start.
**Bench.** `shelf/demo/people12.png`: twelve people in stance, two close faces, a fist, one hit, under arena light, beside today's body.
**Tests.** Each clip of `RigClips.names()` puts hand and foot within 1.5 cm of the plain body (so all hit data stays true); no skin comes through cloth in 12 poses (counted in a picture); triangle and size limits; hands closed: fingertip under 2 cm from the palm; every person has all ten face shapes; black shapes differ; the licence file is byte for byte that of the maker.

**Steps.** 1 body on our bones, hands (380). 2 clothes from the helper body (300). 3 face shapes, eyes, teeth, lashes (200). 4 hair and shaders (320). 5 twelve people, shelf, look tool (200). Total about 1,400.
**Feeds.** Chapter 28 new section, chapter 33 section 3. Skill `fighter-3d`.
**Outside.** MakeHuman data, CC0 (see 6). **Not one line of its code: that is AGPL.** The official data has no hair, no clothes, no skin pictures, no eyebrows: those we make ourselves.

---

### 5. `moves`: weapons, aiming, and foes that live

**Goal.** A spear feels different from fists or a great sword, a gunner aims in every direction while he runs, and enemy soldiers yawn, panic and fly through the air.

**Owns.** `kit/draw/` whole, `kit/action/act_hero.gd`, `act_hero_move.gd`, `act_attack.gd`, `act_clips.gd` with their tests, and in the last step `kit/pic/`.
**May not touch.** `act_map.gd`, `act_body.gd`, `act_world.gd` (contract 6), `act_foe.gd`, `kit/rig`, `kit/feel`.

**Calls.**
```gdscript
var set_ := DrwArms.family("spear")                       # fists, great, spear, twin, sword: {"moves": pictures, "attacks": [ActAttack data], "grip": ...}
hero.take_arms("spear", set_)                             # swaps blows and pictures in one step, also in the middle of a run
var kicks := DrwRig.moves(["front_kick", "hook", "sweep"], {"turn": 62})      # clips of the 3D body as drawn moves
skin.doll.moves.merge(DrwGun.moves())                     # stand, run, jump, crouch; aim is a number, -90 to 90
hero.aim = 45.0
DrwTrooper.body("lancer")   DrwTrooper.ACTS               # own soldiers and 30 acts
```
Command: `godot --headless -s kit/draw/tools/draw.gd -- body=porter arms=spear out=/tmp/spear.png`.

**What is in it.**
- *Bridge* `drw_rig.gd`: turns a `RigClips` clip into the words of a drawn pose (the trial `gaps/fight2d/probe/pic.gd` proves it). It has to stretch a punch to full length (the trial's were short) and mark `hand` as fist, open or grip.
- *Five weapon families,* each with three blows on the ground, one up, one in the air, one down, one special, with **their own timing**: fists 3 to 5 steps before the hit, great sword 14 to 18 with a long hold. The trial strip showed the same recovery everywhere; that is the fault to beat.
- *Held whirl:* `ActAttack` gets `loops` (goes on while the button is held, at most `loops` times) for spinning blows in ground and air that pull in small things.
- *Gun:* upper body aims in 9 angles, legs walk on; recoil, muzzle point, casing point.
- *30 acts of soldiers:* yawn, scratch, eat, sleep, play cards, talk, laugh, salute, startled, panic run, surrender, crawl away, rope down, climb over, parachute, kneel and aim, kneel and fire, stand and aim, stand and fire, throw, roll, shield walk, push a cart, and seven ways to go down (back, front, spin, blast, burn, water, slump). No blood.
- *Last step, `kit/pic`:* a painted foe takes `DrwFoeMoves` by itself; hands from the pack as fist or grip; the weapon can be put away.

**Limits.** A pose under 0.05 ms, a new family under 40 KB of data. Nothing changes for games that use none of it: all old tests stay green, the state hash of `test_act_same_way` is the same.
**Takes.** `RigClips` as data (tool time only: the finished moves are stored, so a 2D game need not take `kit/rig`).
**Bench.** `kit/draw/tests/arms.png` (five families, seven blows, contact picture big), `troopers.png` (30 acts), a film of a run with the aim turning once around.
**Tests.** Contact picture and hit box agree to 4 px for each blow; families differ in time to contact and reach; aim keeps the muzzle on its line to 1 px; whirl ends when the button is let go; bridge puts the fist within 3 % of body height of the 3D joint; a painted `ActFoe` when launched lies flat in the air (red today).

**Steps.** 1 bridge (230). 2 `take_arms`, `loops` (200). 3 five families (380). 4 gun and aim (250). 5 soldiers and acts (330). 6 `kit/pic` (110). Total about 1,500.
**Feeds.** Chapter 36 sections 2 and 9, chapter 37, chapter 43. Skills `hero-2d`, `run-and-gun`.
**Outside.** Nothing.

---

### 6. `ground`: slopes, and pixel rooms that do not repeat

**Goal.** The hero runs down hills and stairs without hopping, through rooms lit by their own lamps where you find no two equal tiles.

**Owns.** `kit/action/act_map.gd`, `act_body.gd`, `act_world.gd` and their tests; new `kit/stage/stg_ground.gd`, `stg_lamps.gd`, `stg_words.gd`, `kit/stage/grounds/*.json`, new tests; in the last step the few lines in `stg_room.gd`.
**May not touch.** Other files of `kit/stage`, `kit/sprite`, `act_hero*.gd` (contract 5).

**Calls.**
```gdscript
var map := ActMap.make([
	"                ",
	"    /####\\      ",       # / and \ are slopes of 45 degrees; for gentle ones over two tiles the builder takes two free signs
	"###############  "])       # (free: no key of ActMap.SIGNS, no mark or foe letter of games/castle)
map.outline()                                            # -> Array[PackedVector2Array], px, for pictures of the ground
map.floor_at(x, y)      body.on_slope                    # height under a foot, -1 / 0 / 1
room.wear(StgGround.make(map, "mossy_brick", 7))         # paints ground, edges, cracks, plants; 7 = seed
StgLamps.of(room).add(Vector2(210, 96), {"ramp": 1, "reach": 90, "flicker": 0.2})        # up to 6 lamps, each with its own colour
StgWords.place("a flooded library, two tall windows, chandeliers, dust")                 # -> place data for StgRoom, to be changed by hand
```
**Rules of slopes.** Feet stay on the ground going down up to run speed; same speed on the flat and the slope; no hop at the top; a dash goes along it; one-way slopes work; foes and shots know them through `ActWorld`. Signs of today keep their meaning; a map without `/` and `\` gives the same steps as before, number for number.
**`outline()` (shared with 2, frozen in step 0, the first thing this package delivers).** Closed lines in world px, clockwise as seen on the screen, solid ground on the right-hand side, corner points only.
**Ground by data.** `{"name": "mossy_brick", "ramp": 0, "stone": {"kind": "brick", "w": [14, 26], "h": 9, "loose": 0.3}, "edge": {"kind": "moss", "deep": 5}, "inside": "dark", "grows": ["fern", "root", "chain"], "wall": {"kind": "panel", "step": -2}}`. Eight grounds: brick, rough rock, earth and roots, planks, iron plates, bones and gravel, marble, ice. Drawn over the whole area by position, not by tile, so nothing repeats within 30 tiles.

**Limits.** 480 x 270, whole pixels, only colours of the ramps. A room of 120 x 34 tiles painted in under 4 s once, then a stored picture; 6 lamps under 0.6 ms a step. 3 people, 12 foes on slopes under 1 ms.
**Takes.** `StgRoom`, `StgStrokes`, `StgLight`, `StgBake` as they are.
**Bench.** `kit/stage/tests/rooms4.png`: four rooms from four sentences with a hero in each, and the same map in today's `SprTiles` beside it; film of a run over hills.
**Tests.** 2,000 random maps with slopes: nobody sticks, sinks in or leaves the ground when walking down; old maps give the same path (hash); the picture has no equal 16 x 16 block twice within 30 tiles beyond 4 % (today fails); only ramp colours; hero lighter or darker than the wall behind him by at least 2 steps in the walkable zone (the fault of `castle/1_doorman.png`); `outline()` closes and turns the right way.

**Steps.** 1 `outline()` (120, first). 2 slopes (330). 3 ground painter (380). 4 lamps (250). 5 words to a place, 8 grounds (300), last lines in `stg_room.gd`. Total about 1,400.
**Feeds.** Chapter 11 and 38 new sections, chapter 36 section 7. Skill `pixel-room`.
**Outside.** Nothing.

---

### 7. `sound`: a real band, real air, voices

**Goal.** A fight is carried by drums, strings and guitar that sound like instruments, each room has its own air, the hero shouts when he strikes, and a shot is felt even on a phone.

**Owns.** `kit/sound/` whole, `tools/sound/` (`cut.py`, `tests/`), shelf items `band`, `voices`, `announcer` with their entries.
**May not touch.** Games' own sound tools.

**Calls.**
```
python3 tools/sound/cut.py band --from <folder with the samples>       # picks, trims, 32 kHz 16 bit mono, finds loops, writes band/*.json
godot --headless -s kit/sound/tools/make_sounds.gd -- game/tune.txt    # as today; a tune may now name real instruments
```
```
voice strings sample=res://art/shelf/band/violins attack=0.05 release=0.4
voice kit     sample=res://art/shelf/band/drums
hall 0.28 2.2                       # how much, how long in seconds; baked into the tune
```
```gdscript
SndAir.room("cathedral")            # stone_hall, cave, forest, street, rain, wood_room: a bed of quiet sounds, and the hall of all effects
SndShout.listen(hero, "mara")       # efforts, hurt, last cry, by the weight of the blow; never the same one twice
SndTalk.say("Who rings at night?", {"voice": "old_man"})        # speech blips for text boxes, made by code
SndCry.of("mossback")               # a cry from a seed or a recipe's name, for creatures of kit/rpg and kit/beast
SndBox.play("call_round_1")         # announcer: rounds, numbers, fight, winner
```
**Shot, charge, blast.** New rows in `SndLayers.TABLE` and parts for: shot, charged shot, shot by weapon kind, blast in six kinds (the names of contract 3), shell casings. **Rule for all loud effects:** at least 35 % of their strength between 200 and 4,000 Hz, so a phone plays them. Today `blast` has 22 %, `run_big_blast` 14 %, `hit_heavy` 4 %.
**Two tunes** as proof, both our own: one for strings, horn, choir pad and big drums, one for guitar, bass and kit. Both for `SndBand` (layers that react).

**Limits.** Shelf: `band` under 5 MB, `voices` under 1.2 MB, `announcer` under 0.6 MB. Baking a tune of 32 bars under 120 s. Playing costs nothing new: tunes stay finished streams. `held_moon.res` is 3.2 MB for one tune today: the new ones should be stored packed (Godot's QOA format for WAV streams; builder checks that the synchronised layers stay in step), goal under 2 MB each.
**Without the shelf** the kit still works: a tune that names a missing sample falls back to its code voice and says so.
**Bench.** `kit/sound/tests/band.png` (loudness and pitch over time of both tunes) and **two finished tunes and a one-minute sound board as files for the owner to hear.** The section and the tunes say "nobody has heard this yet" until he has.
**Tests.** A sampled note is in tune to 5 cents at 12 keys; loops without a click; hall dies in the time it says; all loud effects pass the phone rule (red today for three); fallback; a hero's cry never twice in a row; levels of all items within 2 dB; every item has its licence and credit.

**Steps.** 1 `cut.py` and the band item (300). 2 sampler, hall (330). 3 rows, blasts, phone rule (200). 4 air, talk, cry (280). 5 shouts, announcer, two tunes (170). Total about 1,280.
**Feeds.** Chapter 05 sections 5 to 8, chapter 40 sections 5, 6, 8, 9. Skill `game-sound`.
**Outside.** VSCO 2 CE, VCSL, Virtuosity Drums, Meta electric bass and steel guitar (all CC0), Kenney Voiceover Fighter (CC0), Oculus Audio Pack 1 (CC-BY 4.0, credit line needed). See 6. Of the announcer leave out "flawless victory", "combo breaker" and every "kill" line: they belong to the feel of one known game.

---

### 8. `weight`: 3D blows that land in the body

**Goal.** A punch starts in the hip, the head snaps to the side it was hit from, faces grit their teeth, and a super is a short film.

**Owns.** `kit/rig/rig_weight.gd`, `rig_react.gd`, `rig_face.gd`, `kit/rig/tests/test_rig_weight.gd`, `test_rig_react.gd`; new `kit/cine/` (prefix `Cin`); `tools/moves/` (importer), shelf item `fight_moves` with its entry.
**May not touch.** Existing files of `kit/rig` (hooks: `style`, `hands()`, `RigClips.add`), `rig_flesh.gd` (contract 4), `games/arena`.

**Calls.**
```gdscript
RigClips.add(load("res://art/shelf/fight_moves/fight_moves.gd").CLIPS)        # 40 new clips in the kit's own format
var w := RigWeight.wear(body, {"heavy": 0.7})             # hips lead, feet stay planted, overshoot and settle, breath; changes no rule and no step count
RigReact.blow(body, body.joint("head"), Vector3(-1, 0.2, 0), 3)               # place, direction, level 1 to 4
RigFace.on(body).show("shout", 14)                        # and blinks by itself
var film := CinPlay.make(camera, {"who": a, "foe": b}, CinPlay.read("res://game/super.json"))      # film.step() every step, film.done
CinCutIn.make(canvas, skin, {"words": "Tide Bell", "way": 1})                 # 2D: the hero big across the picture, moving, not one still
```
Commands: `godot --headless -s tools/moves/import.gd -- <file.glb> clips=Punch_Cross,Hit_Head out=...`; `godot -s kit/cine/tools/cine.gd -- shot=... out=...` (nine pictures of a film, and its faults).

**Importer.** Reads a GLB with a plain skeleton, moves its motion to the kit's channels (hips, chest, head, hands, feet, ways of elbows and knees), thins it to keys, says the error. Phases by the fastest moment of the striking hand or foot. It has to say "this clip starts from a T-pose" or "feet slide 12 cm" instead of taking it quietly.
**From Mesh2Motion,** plain files at commit 573db9d: `Punch_Cross`, `Punch_Jab`, `Melee_Hook`, `Fighting Idle`, `Fighting Left Jab`, `Fighting Right Jab`, `Hit_Chest`, `Hit_Head`, `Hit_Knockback`, `Dizzy`, `Defend`, `Sword_*`, `Death01`, `LayToIdle`, `Victory`, `Angry`, `Confused`, `Jog_Fwd_Loop`, `Sprint_Loop`, `Roll`, `Power Up` and others, about 40. **Kicks are not in the plain files;** the newer single files are packed in a way Godot refuses. The kit's own kicks stay and get `RigWeight`.

**Film data.**
```json
{"name": "tide_bell", "steps": 110, "shots": [
  {"for": 28, "eye": ["who", "head", [0.7, 0.1, -1.0]], "look": ["who", "head"], "fov": 30, "drift": [0.2, 0, 0], "face": "grit", "speed": 0.0},
  {"for": 12, "eye": ["who", "hand_r", [0.3, -0.2, -0.6]], "look": ["who", "hand_r"], "fov": 40, "shake": 0.2},
  {"for": 70, "eye": ["mid", "", [3.2, 0.8, -2.4]], "look": ["mid", ""], "fov": 34, "hit": 6}]}
```
**Limits.** `RigWeight` + `RigReact` + `RigFace` under 0.25 ms for a body. The item `fight_moves` under 900 KB. Contact joint of a known blow moves by at most 3 cm through `RigWeight`, so hit data stays true. A film is at most 180 steps and can be skipped; with calm there is no shake and no more than two cuts.
**Bench.** `kit/rig/tests/weight.png`: the same hook today and after, eight pictures; four hits from four sides at three levels; `kit/cine/tests/super.png`: nine pictures of one super with two people of the shelf, or plain bodies if contract 4 is not ready.
**Tests.** Hips turn before the hand by 2 to 5 steps; planted foot slides under 1 cm; head turns away from the blow for 8 directions; body is back in its pose after the time that the level says; every film keeps both faces inside the picture or says why not; camera never inside a body.

**Steps.** 1 importer and item (330). 2 weight (280). 3 react (250). 4 face (150). 5 films and cut-ins (390). Total about 1,400.
**Feeds.** Chapter 33 sections 3 to 5, chapter 28. Skill `fighter-3d`.
**Outside.** Mesh2Motion clips, CC0 (see 6).

---

### 9. `starts`: a good first minute, with one command

**Goal.** Whoever types one command gets a small fighter or run-and-gun that fills the window, has real letters and buttons, and is fun before anything is changed.

**Owns.** `kit/action/act_hint.gd`, `act_menu.gd`, `act_text.gd`, `act_pixel_view.gd`; `kit/touch/tch_pad.gd`, `kit/look/look_paper.gd`; new `kit/versus/` (prefix `Vs`), new `kit/duel/` (prefix `Duel`); `games/street/`, `games/arena/` (only to use the lifted parts); new `starters/fighter-2d/`, `starters/fighter-3d/`, `starters/run-gun/`; the look of `starters/side-action/`; shelf item `letters`.
**May not touch.** `tools/studio.gd` (it reads new starters by itself), other kits.

**Calls.**
```
godot --headless -s tools/studio.gd -- new fighter-2d ../ring "My Ring"      # also fighter-3d, run-gun, side-action
godot --headless -s tools/studio.gd -- add letters ../ring
```
```gdscript
ActText.use("res://art/shelf/letters/jersey10")          # all kits write with it; without it the small built-in letters stay
ActPixelView.new(Vector2i(480, 270)).fill = "edge"        # "edge": the room goes on to the window's edge; "bars" as today; "sharp": other whole size
var match := VsMatch.make(sim, {"hud": VsHud.new(), "stage": stage, "skins": [a, b]})     # 2D: everything between FightSim and the picture
var show := DuelShow.make(sim, [body_a, body_b])          # 3D: camera, sparks, room light, actors from the arena game
```
**What it does.**
- *Letters:* ten open fonts for four moods (pixel, arcade, story, dark), with size and outline that fit; menu, hint, touch buttons and viewer use them. Reserved names stay as they are, no font file is changed.
- *Picture fills the window.* 480 x 270 in 1280 x 720 shows more of the room or the next whole size instead of a black frame.
- *Lift, do not copy:* the general halves of the two fighting games (match, hud, stage, sparks; camera, effects, room, actor) become kits, and both games use them. Their tests stay green without a change.
- *Three starters,* each at most 400 lines of game code with everything in `game/data.gd`, own `AGENTS.md` of at most 3,000 characters, two own fighters or one hero with three foes and a boss, one stage, a bot that reaches the goal. Small on purpose: they are doors, not games.

**Limits.** A new game is made and tested in under 4 minutes on this machine, under 25 MB, 60 steps on the slowest test. `letters` under 1.3 MB (DotGothic16 with Japanese signs weighs 2 MB and stays "only named").
**Takes.** 3 (blasts, machine), 5 (arms, gun, soldiers), 7 (rows, announcer), 4 and 8 for `fighter-3d` if they are ready; it works without them.
**Bench.** The first picture of each starter at 1280 x 720 and 1920 x 1080 and on a tall phone, side by side with today's.
**Tests.** `test_starters` for every kind; bot wins and loses; no black frame at 6 window sizes; every text fits its box in English and German; street and arena green; a game without `letters` still runs.

**Steps.** 1 letters, filling, hint, menu (330). 2 `kit/versus` (380, most of it moved). 3 `fighter-2d` (300). 4 `kit/duel` and `fighter-3d` (400, most of it moved). 5 `run-gun` (330). New code about 1,300 to 1,500; moved lines are shown as moves and counted apart.
**Feeds.** Chapter 12, chapter 32 and 33 ready prompts, `starters/README.md`. Skills `start-game`, `fighter-2d`, `fighter-3d`, `run-and-gun`.
**Outside.** Open fonts, OFL 1.1 (see 6).

---

### 10. `beast`: one recipe, every view of a creature

**Goal.** The creature you meet in battle is the same one that follows you on the map, jumps at you from the side and turns in 3D, and it moves like something alive.

**Owns.** `proof/arcade/kit/beast/` (prefix `Bst`). **May not touch** `kit/rpg`, `games/monsters`.

**Calls.**
```gdscript
var b := BstBeast.read("res://game/mossback.json")
b.front(64)    b.back(64)                 # Image, as MonPaint makes them today
b.walker(24)                              # SprSheet: four directions, for maps
b.side(48)                                # SprSheet with the clips an ActFoe asks for: idle, walk_f, hook, projectile, hit_mid, launched, knockdown, ko
b.body3()                                 # Node3D that breathes, walks, bites, falls
```
Command: `godot --headless -s kit/beast/tools/beast.gd -- recipe=game/mossback.json out=/tmp/m` writes all sheets and one board; `new plan=four_legs seed=12` starts a recipe; `twins folder=game/` names creatures that look too much alike.

**Recipe.** That of `MonPaint` with two more words, so all 18 of today work: `["ball", 1, 20, 34, 9, 12, 0, {"pair": 7}]` stands twice, 7 px to each side of the middle; `{"z": 3}` puts a part before or behind. `"plan": "four_legs"` and `"joints"` say what swings.
**Ten plans** with moves by rule: two legs, four legs, bird, snake, fish, blob, many legs, tree, ghost, golem. Way of walking, bite, jump, hurt and fall come from the plan, size and weight; a recipe can change each.
**Known faults to beat:** antlers and feelers lie in one plane (that is what `pair` is for); a baked real animal looks grey and natural beside our charm, so no outside animals.

**Limits.** All sheets of one creature under 3 s and 120 KB. `body3` under 2,500 triangles. Colours only from the recipe.
**Takes.** `MonPaint`, `SprSheet`, `ActFoe` clip names, `RigMesh`. `SndCry` by name if it is there.
**Bench.** `kit/beast/tests/board.png`: eight creatures in all views; film of one that attacks an `ActHero`.
**Tests.** All 18 old recipes give the same battle picture as before, pixel for pixel; every clip `ActFoe` asks for is there; feet do not slide over 1 px; from the front, `pair` parts stand at the same height; twin check finds two made twins; 3D and front outline agree to 80 %.

**Steps.** 1 recipe, pairs, front and back (250). 2 plans and side view (380). 3 walker and sheets (250). 4 3D body (300). 5 tool, twins, board (130). Total about 1,300.
**Feeds.** Chapter 39 section 7, chapter 40. Skill `creatures`.
**Outside.** Nothing.

---

## 6. Outside material: read by me, file by file

Copies of what I read lie in `/tmp/claude-0/s/718680101925/scratchpad/bp/gaps/plan/lic/`.

| For | What | Link and commit | What the licence file says |
|---|---|---|---|
| people | MakeHuman data: `makehuman/data/3dobjs/base.obj`, `targets/`, `rigs/default.mhskel`, `default_weights.mhw`, eyes | https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data | LICENSE.md, part C: "These assets have been released under CC0 1.0 Universal". Head of base.obj: "This asset was explicitly released as CC0 in september 2020". **The program itself is AGPL: take none of its code** |
| people (only if a mask is missing) | MPFB2 data | https://github.com/makehumancommunity/mpfb2 at 30c159e4632ce72a6c0c6ec9650987cf432608cc | Assets CC0, code GPLv3: data only |
| weight | Mesh2Motion `static/animations/human-base-animations.glb` (6.1 MB), `human-addon-animations.glb` (2.7 MB) | https://github.com/scottpetrovic/mesh2motion-app at 573db9d92144088181d8ec87ef51e6ebb6097691 | LICENSE-CC0.MD: "All 3d models, blend files, rigs, animations / CC0 1.0 Universal". README: "The art assets (3d models, rigs, animations) are all licensed under CC0." Take the motions only, not the figures under "variations" |
| sound | VSCO 2 Community Edition (strings, brass, choir, percussion) | https://github.com/sgossner/VSCO-2-CE at 440300901dfe9275fd84e0b7763af1f8443ae62e | "CC0 1.0 Universal". Readme: "You are permitted to use these samples for ANY purpose. We ask that you do not sell the samples directly", and asks for credit: we give it |
| sound | VCSL | https://github.com/sgossner/VCSL at c1ea7bcc3c7309650ab0da9d15c9cd1fbc4a4c7e | "Creative Commons Legal Code / CC0 1.0 Universal" |
| sound | Virtuosity Drums | https://github.com/sfzinstruments/virtuosity_drums at 9f04cf9a734527edfbb0a4eee1f674e45bbf71bc | "CC0 1.0 Universal" |
| sound | Meta Electric Bass, Steel Guitar | https://github.com/facebookincubator/Meta-open-sound at a35af6ccc89efbb119778d41d12db03ecafb3889, `systems/instruments/` | LICENSE: "Creative Commons Legal Code / CC0 1.0 Universal"; README: "The instruments are public domain under CC0 1.0 Universal" |
| sound | Oculus Audio Pack 1 (efforts, hurts, footsteps) | same repository, `corpora/oculus-audio-pack` | "Attribution 4.0 International". Credit needed in every game that uses it: "Oculus Audio Pack 01" by Oculus VR, LLC (https://developers.meta.com/vr/downloads/package/oculus-audio-pack-1/), licensed under CC BY 4.0, plus what we changed |
| sound | Kenney Voiceover Pack: Fighter | https://github.com/kapishdima/soundcn/tree/7cbfbb3f56e8548b81fb26410bdcea657447d087/assets/kenney_voiceover-pack-fighter | The maker's own License.txt: "License (Creative Commons Zero, CC0)", "You may use these assets in personal and commercial projects." |
| starts | Alegreya, Fondamento, Almendra, Jersey 10, Pixelify Sans, Tiny5, Russo One, Barlow Condensed, Teko, Cinzel | https://github.com/google/fonts/tree/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/ | each OFL.txt: "This Font Software is licensed under the SIL Open Font License, Version 1.1." Fondamento, Almendra and Russo have reserved names: do not change the files |

Six packages (`place`, `paint`, `bang`, `moves`, `ground`, `beast`) need nothing from outside.

---

## 7. Dropped, and kept for later

**Dropped because the licence leaves a doubt**
- Skins, hair and clothes of the ara3d package: second-hand, not in MakeHuman's own repository. (The trial pictures of contract 4 wore them.)
- Quaternius animals: only a third person's table says CC0, the maker's page could not be read.
- ACCAD and Kyokushin motion captures: terms not readable. Ninja Adventure art: no licence file.
- Xelu's button pictures in Controller Icons: only the README of somebody else says CC0. The kit draws its buttons itself.
- GDQuest button art (no commercial use), models for cutting out pictures (rembg) and for depth.

**Dropped because it brings little or is there**
- Kenney Particle Pack (our own fire is better, light pictures are on the shelf), pixel-grove (does not look like ours), wildlife with long credits, speech programs, packed kicks of Mesh2Motion that Godot refuses, a tile-solver add-on, a splitter for breaking things (`FxPieces` does it), outside town and nature packs beyond those on the shelf.

**Given to work that is already running**
- A tool that judges a picture for ugliness (contrast of the hero, repeated blocks, black frames, cut-off heads): to the builders of the MCP server, as one more word of `look`.
- One command that says "everything is ready", and rows in `AGENTS.md` for shelf, Godot tools, room kit, chapters 43 and 44: to the step with the skills. **Small and important: today another coding agent does not learn that these exist.**

**Later, in this order**
1. 3D character action (`act3`): run, camera, lock-on, dodge, parry as a kit out of the warden game.
2. Runs and rooms (`way`): doors, maps, gates, runs with choices as a kit out of the castle game.
3. A tile world with a town painter, and small ceremonies (finding, evolving, trading).
4. Talking faces and painted menus. Scenery and 3D stages that break. Foes who take turns in a crowd.
5. A fighter from a card of ten lines; a second layer of fighting rules (limbs, parry); a ring with a crowd.
6. Meeting by a code over the internet: needs a server, so money and care. The owner decides.

---

## 8. Scores: today, and after these ten

A guess by looking at pictures, not a measurement. 10 is a game of the kind that the owner named.

| Kind | Today | After | What still holds it back |
|---|---|---|---|
| Painted 2D | 3 | 7 | depends on real pictures of a picture maker; nobody has tried one yet |
| Pixel action, castles, runs | 6 | 7.5 | no kit for doors, maps and runs |
| Run and gun | 5 | 7 | levels and jokes by hand |
| 2D fighter | 4.5 | 6.5 | few drawings for each blow, faces |
| 3D fighter | 4.5 | 6.5 | hair, cloth and motion of a large studio |
| Monster RPG, 3D, small indie | 4.5 | 5.5 | only creatures and sound get better; 3D legs and worlds come later |
| Tools for any agent | 5.5 | 7 | blind trials with other apps |

---

## 9. Not checked

- **No sound has been heard by anybody**, neither those of today nor the samples from outside.
- **No picture of a real picture maker** went through `hero.py`, and none exists for `place.py`.
- Nobody has played by hand; there was no real graphics card, no phone, no Forward+ renderer. All speed numbers in the contracts are goals for this machine without a graphics card.
- I made no new Godot run for this plan; I looked at the examiners' pictures and read the code.
- Line counts are estimates from kits of similar size. If a package gets bigger, it drops its last step, not its tests.
- That Godot's packed WAV format keeps layers in step, and that ten face shapes with 27 bones run well in the Compatibility renderer: from memory, the builders try both first.

---

## 10. Changed after the study of games made with Godot (22 Dec, 21:35; ../look3d/godot-games.md, sections b to d)
Taken over by the coordinator:
- `people`: the look comes from the contest of three looks. No see-through hair cards on a body whatever wins; closed shapes for hair, beard, hems. Test: no hole in 12 poses, face readable at 48 px of head height.
- New packages 11 `mood` (light, air, colour table), 12 `show` (menus, cards, changes of screen that move), 13 `diorama` (pixel people in a lit 3D room). Order: `mood` before `weight`, `paint`, `starts`; `show` in wave 2; `diorama` after `beast`.
- Changes of the ten packages as in table (c) there.
- Letters in full resolution above a small picture (`starts`, letters step). On a phone ActHint shows the word of the thumb button (BLADE), not a controller cross.
- Every package goes through review and mend rounds until a strict reviewer gives 9 (owner: "Dont stop until it feels 10").

---

## 11. Facts from the engine (23 Dec)
Every package reads its line in /tmp/claude-0/s/718680101925/scratchpad/bp/sources/PLAN.md section 4 (notes for others) and section 1 (what was tried) first. Four more packages stand there: light, even, answers, hand_out.
The owner named the whole repo "Remi 2D and 3D Studio" on 23 December (short: Remi Studio). README title is done on bp/all.
Owner, 23 Dec: "Ok build remi studio completely mate i trust you": go on through all of PLAN.md (repo root) without asking; merging on GitHub stays with the owner.
