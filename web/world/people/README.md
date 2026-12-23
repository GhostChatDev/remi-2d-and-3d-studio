# People of the city

A tool that makes eight dressed people for a city street from a table of looks, and the Godot script that brings them to life.
The finished `.glb` files are not in the repository. Make them as shown below.

| Id | Who | Wears |
|---|---|---|
| `hero` | man, 36, tired kind eyes, stubble | brown leather jacket with zip, open shirt, jeans, boots |
| `nadia` | woman, 29, hair in a bun | long camel wool coat, shirt and tie, dark trousers, ankle boots |
| `emil` | man, 68, grey hair | tweed coat, flat cap, glasses, shirt and tie |
| `haru` | man, 46 | navy pin stripe suit |
| `lia` | woman, 24, red hair, freckles | denim jacket, light shirt, black jeans, sneakers |
| `teo` | man, 21 | hoodie, knitted cap, jeans, sneakers |
| `bruno` | man, 44, heavy | work overalls, shirt, cap with a peak, boots |
| `mira` | woman, 57, grey bob | knitted sweater, wool trousers, glasses |

All of them are our own people. Nobody is made after a real person or after a person of another game.

## Make them

Needed: python3 with numpy, scipy and Pillow, Blender as a Python module (`bpy`, a tool on the machine only), and the material listed under Sources.

```
PYTHONPATH=<folder with bpy> python3 make_people.py \
  --makehuman <makehuman> --mpfb <mpfb2> --pack <asset packs> --photos <photos> --out <folder> [--quick] [id ...]
```

About 15 to 60 seconds a person. `--quick` makes a coarse soft shade, for tries. `--pictures DIR` also writes the painted pictures.
The tool stops when a thing from the packs is not listed as CC0.

It writes `<id>.glb`, three small fine patterns (`fine_*.png`) and `people.json` (height, triangles, speed of each move).

## Use them in Godot 4.7, Compatibility renderer

Put `person.gd` and the `.gdshader` files in one folder and the made files beside them in `made/`, or set `CityPerson.folder`.

```gdscript
var p := CityPerson.make("hero")
add_child(p)
p.move("walk")                          # idle, walk, run, talk, listen
p.position += -p.basis.z * p.pace("walk") * dt   # at this speed the feet stand still on the ground
p.look("smile")                         # calm, smile, glad, angry, worried, sad, tired, surprised
p.watch(other)                          # head and eyes follow; null lets go
p.pose("walk", 0.25)                    # stands still in a move, for pictures
```

People face -Z, with the feet at the origin. They blink by themselves and the mouth moves in `talk`.
Nearer than 11 m the fine body is drawn, up to 90 m the far one. With the light bodies of `light/` beside it a person has four sizes, and the machine (4 GB, 6 GB or more) chooses the distances: see `light/README.md`.

## What is in a file

- 59 bones, at most 4 weights a point, five moves of our own. Wearers of a long coat (`nadia`, `emil`) have 65: six more round the hips
  (`skirt_fl`, `skirt_sl`, `skirt_bl`, `skirt_br`, `skirt_sr`, `skirt_fr`) that open the coat as far as the legs need it in each move.
- Near: 11,600 to 14,000 triangles and 4 materials (skin with eyes and teeth, cloth, hair, and the see-through brows, lashes and glasses). Far: 2,550 to 3,010 triangles and 1 material.
- Face shapes: blink, talk, round, smile, anger, worry.
- Files: 4.7 MB for the hero, 1.9 to 2.5 MB for the others.
- Pictures: 1024 for the hero, 512 for the others. Skin under clothes is cut away.

## The parts of the tool

| File | Does |
|---|---|
| `looks.json` | the table: body, face, skin, hair, clothes, colours, way of walking |
| `make_people.py` | puts one person together and writes the file |
| `body.py` | the shape of the body, bones and weights, fits clothes |
| `mesh.py` | fewer triangles, soft shade, packing of the pictures |
| `paint.py`, `dress.py` | skin, stubble, leather, denim, wool, knitting, folds |
| `hair.py` | roots painted where the hair ends, fine tufts over the hairline, strand groups, parting, broken lower edge |
| `extra.py` | what the packs do not have: zip, hood, pocket, caps, rows of teeth, the long part of a coat; closes small holes in clothes and says how many edges stay open |
| `moves.py` | the moves, worked out from the length of each leg |
| `glb.py` | writes the file |
| `person.gd`, `*.gdshader` | the person in Godot |
| `light/` | lighter bodies for weak machines and crowds, made from the finished files |

A new person: copy a block in `looks.json`, change it, run the tool with the new id.

## Sources

Everything taken is CC0 1.0. Of MakeHuman and MPFB only data files are read; their programs (AGPL and GPL) are neither used nor copied.

| Taken | Author | Licence | From |
|---|---|---|---|
| base body, shape targets | MakeHuman team | CC0 | MakeHuman, `LICENSE.ASSETS.md` |
| skeleton and weights `game_engine` | MakeHuman team | CC0 | MPFB, `LICENSE.ASSETS.md` |
| face units | Mika Suominen | CC0 | MakeHuman pack `faceunits01` |
| male_casualsuit02, male_casualsuit05, male_elegantsuit01, male_worksuit01, female_casualsuit01 | makehuman_system | CC0 | MakeHuman system assets |
| shoes01, shoes03, shoes05, shoes06 | makehuman_system | CC0 | MakeHuman system assets |
| short01, short02, short04, ponytail01 | makehuman_system | CC0 | MakeHuman system assets |
| eyebrow001, 002, 003, 009, 010, 011, 012, eyelashes01, 02, 03 | makehuman_system | CC0 | MakeHuman system assets |
| eyes high-poly with brownlight (only its light and dark, the colours are ours), teeth_base (only as the measure for our own teeth), tongue01 | makehuman_system | CC0 | MakeHuman system assets |
| skins middleage_caucasian_male, middleage_african_male, middleage_asian_male, old_caucasian_male, young_caucasian_male, young_african_female | makehuman_system | CC0 | MakeHuman system assets |
| skin cutoff3d_indian_female_skin | CutOff3D | CC0 | makehumancommunity.org/node/3013 |
| skin toigo_light_skin_female_ginger | MargaretToigo | CC0 | makehumancommunity.org/node/1130 |
| toigo_female_double-breasted_suit | MargaretToigo | CC0 | makehumancommunity.org/node/1742 |
| toigo_fisherman_sweater | MargaretToigo | CC0 | makehumancommunity.org/node/1187 |
| toigo_wool_pants | MargaretToigo | CC0 | makehumancommunity.org/node/1194 |
| toigo_ankle_boots_female | MargaretToigo | CC0 | makehumancommunity.org/node/1738 |
| toigo_curled_under_bob | MargaretToigo | CC0 | makehumancommunity.org/node/1677 |
| jujube_newsboy_cap | jujube | CC0 | makehumancommunity.org/node/78 |
| spamrakuen_tbm_glasses_frames_01 | spamrakuen | CC0 | makehumancommunity.org/node/3330 |
| rehmanpolanski_hair_bun_brown | RehmanPolanski | CC0 | makehumancommunity.org/node/2477 |
| photographs brown_leather, denim_fabric, fabric_pattern_07 | Poly Haven | CC0 | polyhaven.com/textures |

Of shoes05 and shoes06 only the form is used. Their pictures carry marks of a maker, so we paint our own plain sneaker; the patch and pocket stitching of the jeans are painted over.

Our own: rows of teeth, tufts of hair, zip, hood, pocket, knitted cap, cap with a peak, long coats, glass of the spectacles, fine pores, grain of leather, all moves, all shaders.

## What was tested

Godot 4.7.2, Compatibility renderer, on a machine without a graphics card.

- Feet: walking at `pace("walk")`, the ball of the foot drifts 0.02 to 0.04 m/s on the average; running 0.05 to 0.14 m/s.
- Coats: worked out for each picture of each move, the cloth opens wide enough for the legs (at most 57 degrees in the walk, 72 in the run).
  Coat wearers only jog (`run` 2.35 in `looks.json`): with high knees no coat of this kind stays closed.
- One person for eight seconds: blinks, talks, looks aside, changes between moves, without an error.

## Not proven

- Speed on a phone, in a browser or on a real graphics card was not measured.
- The files were read by Godot while running, not taken in by the editor's import.
- Cloth does not swing: it follows the bones. A coat sits wrong in moves that are not made by this tool, because its six bones stand still there.
- Whoever makes these files anew must also make the light versions in `light/` anew.
