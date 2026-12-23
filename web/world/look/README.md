# The look of Remi Studio 3D: one street, one pier, three times of day
Trial code, not a kit: it shows where the picture goes and what it costs. The plan is in [../README.md](../README.md).

Two tries live here. **The street** (`street.gd` and `make/`, below) is the newer one. The first try (`city.gd`, `city2.gd`, `city3.gd`, `bake.py`, `get.py`, `person.gdshader`) stays, because its people still fill the street until the new ones of `../people` move in.

## Build it
Copy this folder without `.gdignore` into an empty folder, and `proof/arcade/kit/rig` of this repository into it as `kit/rig`. There:

    python3 -m pip install numpy pillow shapely scipy bpy
    GODOT=/path/to/godot bash make/all.sh

`bpy` is Blender as a Python module (tried with 5.3.1). It is only a tool on the machine: nothing of it goes into the game. The script fetches about 200 MB (CC0), builds everything in `made/` and imports it. `make/all.sh street` starts again at one step: `get layers signs sky tree props rooms cars street pier light`. On four cores without a graphics card the shapes take one minute, the eight shop rooms about ten and the light about fifteen.

The filling-in people need the pictures of the first try: `python3 bake.py` and `python3 get.py`. Without people: `EMPTY=1`. The first try itself: `-s shot.gd -- city3 1600 first`.

    godot --rendering-driver opengl3 --resolution 1600x900 -s shot.gd -- day 1600 day        shots/day.png and its cost
    CAM="x,y,z,to_x,to_y,to_z,angle" godot ... -s shot.gd -- day 1600 close                  from another place
    godot --rendering-driver opengl3 --resolution 640x360 -s tools.gd -- day 640 air         every tool of Godot, one by one (or: shape)

Scenes: `day`, `sunset` (the pier), `night` (rain just over). `carzoo` shows the cars alone.

## What is where
| | |
|---|---|
| `street.gd` | loads the finished shapes, gives them their shaders, sets cars, air, sky, steam and leaves. The table `LOOK` holds every number of the three times of day |
| `mirror.gd` | a second camera below the floor: water at sunset, wet road at night |
| `look/` | the shaders: wall, ground, glass with rooms behind it, far towers, signs, cars, leaves, water |
| `make/mesh.py`, `facade.py`, `things.py`, `towers.py`, `street.py`, `pier.py` | all shapes, by code |
| `make/car.py` | four cars of our own, each in three finenesses |
| `make/light.py`, `light_out.py`, `light.json` | bakes the soft light into one picture of 2048 px for each time of day |
| `make/rooms.py` | eight shop rooms, painted once, seen with depth through the glass |
| `make/signs.py` | all shop names, posters, plates: our own |

People come from outside: `folk.gd` with `static func fill(world, soft)`. `facts.people` says where they stand (x, y, z, turn), `soft.call(i)` is the baked light there.

## The 15 worst things, and what was done
| | Seen in the first picture | Now |
|---|---|---|
| 1 | Skyline: grey boxes with a grid of dots | nine kinds of tower in three depths, windows with relief, blinds and light, a lantern tower on the axis |
| 2, 3 | Cars like toys, glass flat and shut | own bodies with gaps, lamps, seats behind the glass; the van has flat sides |
| 4 | Shops flat, nothing to buy | rooms with goods, menus and posters behind the glass |
| 5 | One road picture repeated, zigzag cracks | two kinds of asphalt, patches, oil, cracks that branch, worn stripes, puddles at night |
| 6 | No kerb, no gutter | stone kerb, dark gutter, drains |
| 7 | Light and shade equal | baked soft light, warm sun, cool shade |
| 8 | Trees like confetti | branches with leaf cards that let light through |
| 9 | All windows the same grey | sky in the glass, curtains, blinds, some lit |
| 10 | Signals are black boxes | three lenses, plates, arms, light at night |
| 11 | Empty street | steam, falling leaves, paper, bags, news boxes; birds at the pier |
| 12 | Brick too orange, no dirt | four bricks, dirt at the foot, streaks below sills |
| 13 | Awnings thin as paper | cloth with a hem and a frame |
| 14 | Poles and wires flat black | steel and wood with light on them |
| 15 | Railway pale and bare | girders, rivets, rail, a train of three cars |

## Godot's own tools, each tried in the Compatibility renderer
"Changed" is the part of the picture that differs by more than 4 of 255, at 640 x 360. Street by day, or the pier (P).

| Tool | Tried | Changed | Kept |
|---|---|---|---|
| Baked light | `LightmapGI` cannot bake without a graphics card, so Blender bakes into one picture | not measured alone | **yes**: soft light under awnings, in doors, at the foot of walls |
| `ReflectionProbe` | one, drawn once | 27% | **yes**: cars and glass mirror the street |
| Glow | soft, threshold 1.1 | 52% | **yes**: 0.35 by day, 0.9 at night where lamps need it |
| Fog by distance | 30 to 520 m | 14% | **yes**: gives the towers their depth |
| Fog by height | from 6 m down | 64% | no: it works, but the crossing drowns in milk |
| SSAO | radius 1.5, strength 3 | 4% (P 0.4%) | no: works, but the baked corners show more, for nothing |
| Colour table, contrast | a warm ramp; 1.1 and 1.1 | 66%, 71% | no: both work; `fine.gdshader` does the same in the last step and sharpens too |
| Sun shadow, 1, 2, 4 parts | same place | 9% each | **2 parts**: 1 is coarse near by, 4 draws the shadow twice as often |
| Shadow picture 2048, 4096 | 3072 is rounded up to 4096 | 13% | **4096** here; 2048 is the first thing to give up on a weak machine |
| Soft edge of the shadow | quality 0, 2, 3, 5 | 11%, 0%, own, 17% | **3**: 2 looks the same, 5 costs more reading and is hardly softer |
| Size of the sun | 3 degrees | 9% | no: hardly to be seen; 0.6 |
| MSAA | off, 2, 4, 8 | off: 20% | **4**. 2 and 8 gave the very same picture as 4 on this machine, so it says nothing about a real card |
| FXAA, SMAA | without MSAA | not one pixel | no: no effect in this renderer here |
| Drawn smaller, 0.75 | | 49% | no, but it is there for weak machines |
| LOD of the mesh | threshold 1, 4, 8 | 0%, 0.4%, 2% | **2**. 8 saves 16% of the triangles and is still hard to see |
| Visibility ranges | cars near, to 30 m, beyond | | **yes**: a far car has about 1,450 triangles in place of 21,500 |
| Occluders | four boxes for the house rows | 0%, no call saved | no: from the crossing nearly everything is in sight. Try again when one can walk round the corner |
| `MultiMesh` | leaves, paper, halos | | **yes**: hundreds of things, one call each |
| Merged meshes | houses, street things, towers | | **yes**: 451 calls became 159 |
| `GPUParticles3D` | steam, falling leaves | | **yes**, few |
| Packed pictures | BC1, BC3, BC7; ETC2 and ASTC | | **yes**. The phone kinds import and are the same size; not yet seen on a phone |
| SSIL, SSR, SDFGI, fog with volume | switched on | not one pixel | not possible: only in Forward+ |

The wet road and the water need no SSR: `mirror.gd` draws the street a second time from below, small. That is the dearest thing at night (131,000 triangles, 70 calls).

**A trap worth knowing:** a picture whose alpha holds data (here: what shines at night) needs `process/fix_alpha_border=false`. Godot's importer otherwise paints the colour of the letters into all pixels with alpha 0; every sign looked fat and broken.

## What it costs
1600 x 900, edges smoothed four times, measured on a machine without a graphics card.

| | First try | Day | Night | Sunset | Day, no people | Aim |
|---|---|---|---|---|---|---|
| Triangles in sight | 244,000 | 195,400 | 326,500 with the mirror | 41,700 with the mirror | 116,100 | 150,000 |
| Calls to draw | 451 | 159 | 153 | 44 | 136 | 250 |
| Pictures on the card, all | 360 MB | 157 MB | 159 MB | 157 MB | 154 MB | |
| of these, what we load | not split | about 76 MB, no people | | | 76 MB | 64 packed (plan) |

What we load is what stays when the picture is only 64 px wide. The rest, about 78 MB, is the picture itself at 1600 x 900 with four samples; at 960 x 540 the whole day street needs 104 MB. The eight filling-in people (and the leaves) cost 79,000 triangles. Night without them: 188,000 with the mirror. The sun's shadow draws another 270,000 triangles by day.
The towers with their signs are about 5,700 triangles and throw no shadow.

**Speed on a real graphics card or phone is not measured**, nor in a browser. This machine has none.

## Sources
All CC0, all from polyhaven.com (surfaces, two skies, street things and shop goods; the full list is at the top of `make/get.py`). CC0 needs no naming; we thank Poly Haven and its authors anyway. The letters on signs are drawn with DejaVu, Inter and Liberation, free fonts of the machine; only pictures of them are used. Everything else is made by the code in this folder.

## Weak
- Over the aim: triangles with the old people, at night also without them because of the mirror. Lighter people and a mirror that leaves out street things are the next step.
- Shop rooms are pictures with depth. Things close to the glass look flat from the side.
- Close by, the paint of light cars looks milky and its mirror is blurred: one probe for the whole street.
- Cars, train and signals stand still. Only stills were judged, no film and no walk around the corner.
