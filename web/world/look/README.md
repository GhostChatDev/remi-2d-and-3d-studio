# The look of Remi Game Studio 3D: one street, one pier, three times of day
Trial code, not a kit: it shows where the picture goes and what it costs. The plan is in [../README.md](../README.md).

**The street** (`street.gd` and `make/`) is the one to look at. The first try (`city.gd`, `city2.gd`, `city3.gd`, `bake.py`, `get.py`, `person.gdshader`) is only kept to compare; the street needs none of it any more.

## Build it
Copy this folder without `.gdignore` into an empty folder. There:

    python3 -m pip install numpy pillow shapely scipy bpy
    GODOT=/path/to/godot bash make/all.sh

`bpy` is Blender as a Python module (tried with 5.3.1). It is only a tool on the machine: nothing of it goes into the game. The script fetches about 200 MB (CC0), builds everything in `made/` and imports it. `make/all.sh street` starts again at one step: `get layers signs sky tree props rooms cars street pier light`. On four cores without a graphics card the shapes take one minute, the eight shop rooms about ten and the light about fifteen.

**The people** come from `../people`. Make them as its README says, then put `person.gd` and its shaders into `people/`, the made files into `people/made/`. For the lighter bodies far away also put the `.gd`, `.gdshader` and `.gdshaderinc` files of `../people/light` into `people/light/` and its `_light.glb` files and `light.json` into `people/made/`. Import once more. Without these files the street is simply empty; `EMPTY=1` leaves the people out on purpose.

    godot --rendering-driver opengl3 --resolution 1600x900 -s shot.gd -- day 1600 day        shots/day.png and its cost
    VIEWS="a:x,y,z,to_x,to_y,to_z,angle;b:..." godot ... -s shot.gd -- day 1600 try          several places in one go: try_a.png, try_b.png
    PATH_FROM="x,y,z,to_x,to_y,to_z,angle" STEP="0,0,-0.1" godot ... --fixed-fps 10 -s film.gd -- night 960 walk 30     a short walk, to judge flicker
    godot --rendering-driver opengl3 --resolution 640x360 -s tools.gd -- day 640 air         every tool of Godot, one by one (or: shape)

Scenes: `day`, `sunset` (the pier), `night` (rain just over). `carzoo` shows the cars alone. The two pictures from the street: `close` is `-1.7,1.55,-14.2,-7.6,1.45,-18.6,50`, `towers` is `0.7,2.3,-2,0.4,14,-60,20`.

**Changed a shape in `street.py` or `pier.py`? Bake the light again** (`make/all.sh light`): every face has its own place in the light picture, and a new shape moves the places.

## What is where
| | |
|---|---|
| `street.gd` | loads the finished shapes, gives them their shaders, sets cars, air, sky, steam and leaves. The table `LOOK` holds every number of the three times of day |
| `folk.gd` | puts the people of `../people` into the street and gives them the light of the wall behind them |
| `mirror.gd` | a second camera below the floor: water at sunset, wet road at night |
| `look/` | the shaders: wall, ground, glass with rooms behind it, far towers, signs, cars, leaves, water. `calm.gdshaderinc` takes the sparkle out of small shiny shapes |
| `make/mesh.py`, `facade.py`, `things.py`, `towers.py`, `street.py`, `pier.py` | all shapes, by code |
| `make/car.py` | four cars of our own, each in three finenesses |
| `make/light.py`, `light_out.py`, `light.json` | bakes the soft light into one picture for each time of day, 2048 px for the street, 1024 px for the pier |
| `make/rooms.py` | eight shop rooms, painted once, seen with depth through the glass |
| `make/signs.py` | all shop names, posters, plates: our own |

Who stands where is the table `PEOPLE` in `make/street.py` (x, height, z, turn, who, move, part of the step). Who gets less than a quarter of the open sky is lifted to that, or a dark coat under an awning is only a hole in the picture.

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

## The second round: what a strict judge found, and what was done
| Found | Now |
|---|---|
| The street was a stage set: behind you there was nothing | house rows close all four ends, with towers behind them, lamps, trees and parked cars. Pictures from the middle of the crossing in four directions show no hole |
| The pier hung in the sea | a quay with a stone wall, eight houses, lamps, benches; low shores left and right |
| Car paint like chrome, black cars looked white | rougher paint, half the clear coat, the probe no longer sees cars and people |
| Holes over windows and shops, open ends of cornices | closed; looked at from the pavement upwards |
| Old people from the first try | the new ones, in the same soft light as the wall behind them |
| Flakes in the wet road, sparkle by day | the mirror waves are broad now, the long streaks are drawn from a blurred picture, sharpening went from 0.30 to 0.12 |
| Night car floated, its halo hung in the wrong place | dark contact shade under every car and person, black tyres, halos sit on the lamps and fade when seen from the side |
| Black lower third at night | longer mirrors, light of the lamps on the road |
| Lantern tower a bare lit box | light runs down the tower and up the roof |
| Empty boards, slits in the kiosk, bench of planks only | boards with writing, closed walls, a bench with iron feet, a hydrant of our own |

## Godot's own tools, each tried in the Compatibility renderer
"Changed" is the part of the picture that differs by more than 4 of 255, at 640 x 360. Street by day, or the pier (P).

| Tool | Tried | Changed | Kept |
|---|---|---|---|
| Baked light | `LightmapGI` cannot bake without a graphics card, so Blender bakes into one picture | not measured alone | **yes**: soft light under awnings, in doors, at the foot of walls |
| `ReflectionProbe` | one, drawn once | 27% | **yes**: cars and glass mirror the street. Its `cull_mask` leaves cars and people out, or each car mirrors itself |
| Shadow only shapes (`SHADOW_CASTING_SETTING_SHADOWS_ONLY`) | plain boxes for the house rows, the middle car for the near one | not to be seen | **yes**: by day the shadow draws 130,000 triangles, before it was about 270,000 |
| Values for one instance (`instance uniform`) | soft light of each car and person | | **yes**: one material for all. Give them a fixed place (`instance_index`), or two shaders on one body quarrel |
| Render layers | who is seen by the mirror, the probe, the lamps | | **yes**: people on the far side of the crossing and small street things are not in the wet road |
| Glow | soft, threshold 1.1 | 52% | **yes**: 0.35 by day, 0.9 at night where lamps need it |
| Fog by distance | 30 to 520 m | 14% | **yes**: gives the towers their depth |
| Fog by height | from 6 m down | 64% | no: it works, but the crossing drowns in milk |
| SSAO | radius 1.5, strength 3 | 4% (P 0.4%) | no: works, but the baked corners show more, for nothing |
| Colour table, contrast | a warm ramp; 1.1 and 1.1 | 66%, 71% | no: both work; `fine.gdshader` does the same in the last step and sharpens too |
| Sun shadow, 1, 2, 4 parts | same place | 9% each | **2 parts**, to 45 m: 1 is coarse near by, 4 draws the shadow twice as often |
| Shadow picture 2048, 4096 | 3072 is rounded up to 4096 | 13% | **4096** here; 2048 is the first thing to give up on a weak machine |
| Soft edge of the shadow | quality 0, 2, 3, 5 | 11%, 0%, own, 17% | **3**: 2 looks the same, 5 costs more reading and is hardly softer |
| Size of the sun | 3 degrees | 9% | no: hardly to be seen; 0.6 |
| MSAA | off, 2, 4, 8 | off: 20% | **4**. 2 and 8 gave the very same picture as 4 on this machine, so it says nothing about a real card |
| FXAA, SMAA | without MSAA | not one pixel | no: no effect in this renderer here |
| Drawn smaller, 0.75 | | 49% | no, but it is there for weak machines |
| LOD of the mesh | threshold 1, 4, 8 | 0%, 0.4%, 2% | **2**. 8 saves 16% of the triangles and is still hard to see |
| Visibility ranges | cars near, to 30 m, beyond | | **yes** for things in one piece: a far car has about 1,450 triangles in place of 21,500. No for people: each part measures its own distance, and for a moment there was a head without a coat |
| Occluders | four boxes for the house rows | 0%, no call saved | no: from the crossing nearly everything is in sight. Try again when one can walk round the corner |
| `MultiMesh` | leaves, paper, halos | | **yes**: hundreds of things, one call each |
| Merged meshes | houses, street things, towers | | **yes**: 451 calls became 159 |
| `GPUParticles3D` | steam, falling leaves | | **yes**, few |
| Packed pictures | BC1, BC3, BC7; ETC2 and ASTC | | **yes**, now also the baked light (BC7): 11 MB less, no difference to be seen. The phone kinds import and are the same size; not yet seen on a phone |
| SSIL, SSR, SDFGI, fog with volume | switched on | not one pixel | not possible: only in Forward+ |

The wet road and the water need no SSR: `mirror.gd` draws the street a second time from below, small. That is the dearest thing at night (101,000 triangles and 64 calls of the 264,000 and 152).

**A trap worth knowing:** a picture whose alpha holds data (here: what shines at night) needs `process/fix_alpha_border=false`. Godot's importer otherwise paints the colour of the letters into all pixels with alpha 0; every sign looked fat and broken.

## What it costs
1600 x 900, edges smoothed four times, on a machine without a graphics card. Seen + shadow = all triangles the card has to draw. At night "seen" holds the mirror too. The calls of the sun's shadow are not counted by the engine in this renderer, so they are not in here.

| | Seen + shadow | Calls | Aim |
|---|---|---|---|
| Day, first round | 195,400 + about 270,000 = about 465,000 | 159 | under 300,000 with shadow, under 150 calls |
| **Day** | 162,695 + 129,882 = **292,577** | 150 | |
| Day, no people | 142,728 + 98,131 = 240,859 | 121 | |
| Close, by the shop | 142,830 + 177,902 = 320,732 | 129 | |
| Towers, from the crossing | 88,331 + 80,942 = 169,273 | 79 | |
| Middle of the crossing, looking north | 183,052 + 145,915 = 328,967 | 154 | |
| Night, first round | 326,500 + 0 | 153 | |
| **Night** | 263,565 + 0 = **263,565** | 152 | |
| Night, no people | 241,857 + 0 = 241,857 | 131 | |
| **Sunset at the pier** | 64,070 + 46,234 = **110,304** (first round: 41,700 seen) | 46 | |

The first aim of 150,000 triangles is only met at the pier.

Pictures on the card: 157 MB by day, 160 MB at night, 140 MB at the pier. About 78 MB of that is the screen itself at 1600 x 900 with four samples. What we load is about 79 MB with all eight people and about 63 MB without (76 MB before); the aim is 96. At 960 x 540 the whole day needs 107 MB. Shapes take 39 MB more, 23 without people.

**Speed on a real graphics card or phone is not measured**, nor in a browser. This machine has none. No phone was tried.

**Flicker.** Three seconds of walking, 30 pictures, old and new from the same path without people: at night the share of road that jumps by more than a fifth of full brightness from one picture to the next and back fell from 3.6% to 1.7%. By day the whole picture went from 14.7% to 13.8%, but the road itself from 6.7% to 8.5%, because new shadows of wires cross it. Most of these numbers is plain movement, not flicker.

## Sources
[SOURCES.md](SOURCES.md) lists every thing from outside with its maker, address and the file it went into. All surfaces, skies and models are CC0 from Poly Haven. Everything else is made by the code in this folder.

## Weak
- Close to the shop and in the middle of the crossing the day is still over 300,000 triangles with the shadow.
- Shop rooms are pictures with depth. Things close to the glass look flat from the side.
- One probe for the whole street: cars mirror the crossing also when they stand elsewhere, and car glass is very blue by day.
- Leaves are cards; under a tree or right beside it you see that.
- The small signals in the wet road still break into short pieces.
- In the scenes of this folder cars, train and signals stand still and the people step on the spot. The living street, where all of it moves and one can walk, is in [`../life`](../life/README.md). For it the lamps of the signals, the train and the gulls are pieces of their own (`signals`, `train`, `gulls`), and `street.json` tells where posts and signals stand.
- Beyond the four ends there is only one row of houses. Who walks there finds plain fronts and then nothing.
