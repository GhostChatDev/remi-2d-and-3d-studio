# Hand-over of package 6, ground (branch bp/ground)

## 1. CONTRACT.md

### Replace the line "ActMap  a level from lines of text ..." by
```
ActMap                    a level from lines of text (solid, one-way, ladder, spikes, slopes, spawn letters) to collision and tiles
  slopes:  /  \  one tile up, one tile along      ,' up and ', down: a gentle hill, always the two signs together
           ground behind and under it: a hill. Hanging free: stairs, you go through from below, down + jump drops through
           the landing of a stair is a "-" in the row of its top step. ActMap.problems(lines) finds slopes that do not meet
  map.floor_at(x, y)      first ground a foot finds from there down, world px      map.outline()  the edges of the ground as closed lines
ActBody.on_slope          -1 the way goes up to the left, 1 up to the right, 0 flat. He keeps his feet on the ground when he walks down
ActLegs                   by itself: beside slopes the legs of any skin with a Sprite2D reach the ground under them; rules untouched. ActLegs.on = false
```

### After the block of StgRoom in "Lit rooms"
```
StgWords.place("a flooded library, two tall windows, chandeliers, dust", {"map": map, "seed": 7})  -> place, plain data: change it by hand
StgWords.room(place, map, seed)       -> StgRoom with the ground of the map and its lamps. place.unheard: words it did not understand. StgWords.known()
room.wear(StgGround.make(map, "mossy_brick", 7))      the ground as one picture, nothing repeats; a 4th argument true: also a calm wall behind
  mossy_brick rough_rock root_earth old_planks iron_plates bone_gravel gilded_marble blue_ice      your own: a JSON file, its words are told in stg_ground.gd
StgLamps.of(room).add(Vector2(210, 96), {"ramp": 1, "reach": 90, "flicker": 0.2, "shows": "torch"})  -> lamp: lamp.on, lamp.at, lamp.reach may change
  shows: torch candle lantern fire or "" (light alone); "stand": px of a pole; the six nearest to the middle of the picture shine
                                         a chandelier ("candles") takes its light and flames along when it swings
StgFloors.of(map)                     the storeys of a map (from, to, floor, heads, grounds): StgWords dresses each one; use it to put things yourself
```
A room with its own ground: `StgWords.room(...)`, add the room, then the map, then the heroes, then `room.light_on(hero)`. The first painting takes one to three
seconds for 120 x 34 tiles, then room and ground are kept in `StgGround.folder` (`user://grounds`) and only opened (about 50 ms). To ship them: `StgGround.folder =
"res://art/grounds"` before the room is made, run the game once from the editor's Godot, commit the two files (tried in a web export: both are found).
Tiles of any size: 16, 24, 32.
Bench: `xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --audio-driver Dummy --resolution 480x270 -s kit/stage/tests/rooms4.gd -- out=rooms4.png hero=res://games/held_moon/art/hero`;
`words="..." big=3` one room, `film=folder` a run over hills.

## 2. Chapters

### 11-LEVEL-DESIGN.md, new section after "Building levels in Godot": "Hills and stairs"
(Rules of thumb, not yet proven with players.) A floor of equal steps looks like a floor of tiles. Give every room at least one line that is not flat: a gentle hill (`,'` up, `',` down) where he runs, a steep
one (`/`, `\`) where he should feel height, a hanging stair where two floors meet. Rules: a gentle hill for running and fighting, a steep one never longer than four
tiles, no foe that must be hit low on a steep one, nothing deadly at the foot of a hill that is seen late. A hill needs flat ground of three tiles above and below, or
the camera never rests. `ActMap.problems()` tells slopes that do not meet and half signs. `map.floor_at(x, y)` puts a torch, a pick-up or a foe on the ground, never
a number by hand.

### 38-CASTLES-AND-RUNS.md, new section after "Rooms are text": "A room from a sentence"
The text of a room says where one can stand; a sentence says how it looks: `StgWords.room(StgWords.place("a dark crypt, two green torches, chains", {"map": map}), map)`.
Give each quarter of the castle its own ground, mood and colour of flame, and keep them: the player knows where he is before he reads the map. Turn the great light down
(`dark`, or `room.light.power = 0.4`) and let lamps tell the way: the lit door is the right one, the dark one hides something. The sentence is a start: then change
`place.ramps`, `place.layers` and `place.lamps` by hand. When it stays, ship what was painted: `StgGround.folder = "res://art/grounds"`, start once, commit the files (a room
from a sentence is not baked with `kit/stage/tools/stage.gd`: that keeps neither its ground nor its lamps). Colour, size and mood before a thing are said of this
thing ("three red lanterns"), before the place or alone ("at night") of the whole room. Read `place.unheard`: a word it does not know is left out, not guessed.
A tower may be one map: every storey gets its own windows, things and lamps.
The same seed is the same room.

### 36-2D-ACTION-KIT.md section 7, add to the signs
`/` `\` a steep hill, `,'` up and `',` down a gentle one; hanging free they are stairs. He runs down without hopping, `body.on_slope` tells which way it goes.
How it looks is not in the text: `room.wear(StgGround.make(map, "mossy_brick", 7))` lays one picture over the whole land in which no two tiles are alike.

## 3. AGENTS.md, one line (table A or beside kit stage)
`Rooms: StgWords.room(StgWords.place("a cave, blue crystals, three torches", {"map": map}), map)` gives ground, lamps and depth in one call; hills are `/ \ ,' ',` in the map text.

## 4. Skill pixel-room
1. Write the map as text, with hills; `ActMap.problems(lines)` must be empty. 2. One sentence: place, two or three things with a number, light, mood. 3. Look:
`rooms4.gd -- words="..." big=3 out=look.png`. 4. Read what it printed as not understood. 5. Change by hand: `ground`, `ramps.main`, `lamps`, single strokes in `layers`.
6. Look again with the hero in it: is he the first thing the eye finds? If not: `power` down or lamps away from the wall behind him.

## 5. Credits
Nothing from outside. No file, picture or code of others.

## 6. stg_room.gd (being mended on another branch): two places, seven lines
- in `_stand()`:  `l.shift = to`  became  `l.shift = to - l.get("off", Vector2i.ZERO)`
- before `place_of()`:
```
## The ground of a map, painted, right behind the heroes:  room.wear(StgGround.make(map, "mossy_brick", 7))
func wear(ground: StgGround) -> void:
	ground.put_into(self)
```
StgLamps puts its words into the text of `stg_layer.gdshader` and `stg_actor.gdshader` at run time (`StgLamps.lit`). If another branch changes one of the six lines it
looks for, `test_stg_lamps.gd` is red and says which file and line; mend it in the list `changes` there.

## 7. For the coordinator
- The branch holds kit/stage as it is on bp/all 394dfb7 (commit 1bf69d2), so high rooms are baked right and the way round it is gone. `git merge-tree` with bp/all: no conflict.
- `kit.json` of stage and action are unchanged (versions, "says"). Suggested: both one minor version up; stage: "... ground from a map, lamps, rooms from a sentence."
- `StgView.picture` does not know lamps. A map must be at least as big as the picture and at most 8192 x 5400 px.
- New files beside those of the plan, because of the 400 lines: `stg_stones.gd`, `stg_edges.gd` (below `StgGround`), `stg_things.gd` (what `StgWords` paints),
  `stg_floors.gd`, `stg_lamps.gdshaderinc`, `kit/action/act_legs.gd` (one call in `act_body.gd`).
- The hero test of the plan is now `test_stg_stand.gd`: in every kind of room at most 14 % of what is behind a standing hero is as dark as his line and at most 4 %
  as bright as his lit edge. The rule "his edge is 2 steps from what is behind him everywhere" is not met: 20 to 66 % of the edge, his red hood carries the rest.
- Not mine and still a little hard: the rings of the one great light (stg_light.gdshaderinc) end in steps of 8 x 6 px on calm walls; soft dots as in
  stg_lamps.gdshaderinc would suit them.
- Words it does not know yet and people will say: deep, mushrooms, sacks, carpet, table, throne. They are told in `unheard`.
