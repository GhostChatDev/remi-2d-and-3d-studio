# Remi Game Studio 3D: build a small 3D world in the browser and walk into it

Step 1 and 4 of [REMI-STUDIO-GODOT.md](../../REMI-STUDIO-GODOT.md), "door 1" for 3D. A page of its own beside `web/remi`, with the frog and the colours of Remi Game Studio. One builds a small town or an island, taps Play and runs through it. What comes out is a normal Godot project with a normal scene.

## The look: a real city of about 2008, clean and sharp
The owner tried three looks and chose: first painted and pixelated, then a painted forest, then this one. **"Remove the pixelated on 3D", "GTA IV graphics", "solid and well optimized on 4 GB and 6 GB".** That time is the reference for light, surfaces and depth. Never the city, people, cars, signs, map, menus or music of that game or of any other. Pixel art stays in the 2D studio.

- **Picture:** 1280 x 720, edges smoothed four times, shown smoothly larger. No steps of colour, no black outlines, no pixels.
- **Light:** one low warm sun with long soft shadows, cool light in the shade, dark corners (the engine's own SSAO), haze that makes the street deep, a real sky that shines back from paint and glass, a filmic curve with a little warmth.
- **Surfaces:** brick, asphalt, pavement, stone, metal, cloth, each with colour and relief, dirt at the foot of walls, worn stripes, cracks, oil. Today painted by code (`look/bake.py`); photo surfaces only when CC0, made small.
- **Things:** houses with deep windows, blinds and curtains, fire stairs, cornices, shops with goods behind the glass, awnings, lamps, wires, trees with clumps of leaves, cars with true wheel arches and shining paint, a skyline with a raised railway.
- **People:** natural height and walk, cloth with weave and folds, real clothes, and hands that do not hang like a fighter's.

### The way there
Each step ends with pictures from the same three places (street corner, water at sunset, night with rain), next to the ones before.

| | Step | Done when |
|---|---|---|
| 1 | The street corner: surfaces, light, houses, shops | **Tried, see `look/`.** The owner: "Good, improve it more, to higher" |
| 2 | Photo surfaces (CC0) where they beat ours; relief and shine for each; real window frames, fire stairs, street things | **Tried, `look/city3.gd`.** Ground and walls hold up |
| 3 | Cars: smoother bodies, lamps, mirrors, seats behind the glass, dirt | A car fills half the picture and still looks right |
| 4 | People: faces, hair, jackets with collar and hem, bags; a calm way of standing | The hero from behind and a talk face to face |
| 5 | Life: walkers, cars that drive and brake, signals that change, birds, paper in the wind | Ten seconds of film without anything odd |
| 6 | Times of day: noon, sunset at the water, night with lit windows, wet road | Three pictures, one city |
| 7 | Make it light: merge what stands still, packed textures, near and far shapes, shadow only near | The table below, measured |
| 8 | Into `kit/city` (new) and the starter, then the page | One walks through it in the browser |

## What it may cost (measured by tests, on the build that ships)
| | At most |
|---|---|
| Download, engine and game | 20 MB |
| Memory of the page's own process, after five minutes | 450 MB |
| Textures on the graphics card | 64 MB packed; the shadow 2048 px, 1024 on weak machines |
| Triangles in the picture / calls to draw | 150,000 / 250 (same things are drawn together, MultiMesh). The trial with photographs: 244,000 / 451 and 360 MB of pictures, nothing merged or packed yet |
| Script in one step, 12 people alive | 4 ms on this test machine |
| A new thing, a new world | 5 ms / 1.5 s |
It steps down by itself when pictures come too slowly: dark corners, then shadow, then 960 x 540; never the rules of the game. **Not measured yet:** pictures per second on a real graphics card or phone. This machine has none.

## Parts
| | |
|---|---|
| `starters/world-3d/` | the game itself: a kind for `tools/studio.gd new world-3d`, playable without the page, with its tests. People, town and light come from `kit/city` and `kit/rig`, some moves from `shelf/moves` |
| `web/world/godot/` | what only the page's build has: `ear.gd` (hears the page), `bench.gd` (camera, choosing, moving, the ring around a thing), `keep.gd` (writes the project) |
| `web/world/page/` | the page: plain JS without a build step, like `web/remi/page`; takes `tokens.css`, `remi.js` and the unpacking of `loader.js` from there at build time, never a copy in git |
| `web/world/kinds.json` | the one list of all things that can be placed, with words, limits and dials. Page and game both read it |
| `web/world/tools/build.js` | `node web/world/tools/build.js --out <folder>`: a new game from the starter, exported with `tools/web/web_3d.zip`, packed, with the page around it |
| `web/world/tests/` | `node --test` for the rules, `browser.cjs` for the page on desk and phone, a Godot test for the ear |

## world.json
```
{"remi3d": 1, "name": "Green Isle",
 "land": {"look": "town|grass|sand|snow", "size": 24..64 (metres, a square of cells), "hills": 0..100, "seed": 0..9999, "water": true|false},
 "sky": "morning|noon|evening|night|rain",
 "hero": {"look": one of eight people, "top": "#rrggbb", "hair": "#rrggbb", "weapon": "bat|sword|umbrella|staff"},
 "feel": {"speed": 0..100, "jump": 0..100, "blow": 0..100, "camera": 0..100},      50 is the tested one
 "win": "light|coins|foes",
 "things": [{"id": 1, "kind": "tree", "at": [x, y, z], "turn": degrees, "size": 0.5..2, "color": "#rrggbb"?, "dial": 0..100?}]}      at most 300
```
- `at` y is the height above the land at that place (0 = stands on it), so nothing floats after the hills change.
- Cleaned by the same rules twice (`page/rules.js`, `starters/world-3d/game/world_rules.gd`), proven the same by one list of inputs, `tests/same.json`. Whatever comes in, a whole and allowed world comes out: one `start`, one `light`, unknown kinds away, numbers in their limits. A world of a newer number is left alone.
- **Kinds** (`kinds.json`, by group): town (house small, house tall, shop, wall, fence, gate, street, crossing, pavement, stairs, bridge, lamp, sign, drinks machine, bench, bus stop, bin, bicycle), nature (tree, blossom tree, pine, bush, rock, flowers, water), living (start, a neighbour who says a line, three kinds of foes: our own small spirits of lost things, never of another game), things (coin, chest, key, locked gate, crate that breaks, light = the goal), movers (lift, moving plank with a dial for its way, spring), block of any size and colour.
- Everything one can stand on has a true collision body; stairs are a slope for the feet.

## The game
Third person. The camera follows, turns with right mouse, right stick or a finger on the free half, never goes through a wall. Run, jump (coyote and buffer), roll, three blows, shield later. Foes see, warn, strike, can be hit out of it; every blow has its weight (freeze, shake, spark, sound as in 36 §3). Hearts, coins, foes left on the screen. Falling into water: back to the last firm place, one heart less. Won: he cheers, coins and time are shown. Numbers in `game/data.gd`. Keys: WASD or arrows, Space jump, X, J or left mouse cut, C or Shift roll, Esc pause; pads; thumbs on phones by the page.
A bot walks from start to light in the starting world, and a test proves that what the starter ships can be won.

## The lines between page and game
One JSON line each way, `window.remiHear(text)` from the page, `window.remiSay(text)` from the game, as in `web/remi`. Only known words, anything else is dropped without harm.

| Page says `{"do": ...}` | Game |
|---|---|
| `world`, world | shows this whole world (only what changed is built anew, one changed thing in under 5 ms) |
| `bench` / `play` / `again` / `pause`, on | building or playing |
| `take`, kind / `take`, kind null | this kind hangs at the pointer as a ghost; a tap puts it down, on the land or on top of a thing |
| `choose`, id or null | the ring stands around it |
| `turn`, by / `size`, by / `lift`, by / `move`, x, z / `copy` / `remove` | changes what is chosen |
| `snap`, on | half metre and 15 degrees |
| `look`, home, top, hero | the camera |
| `press`, act, down / `stick`, x, y / `camera`, dx, dy | thumbs |
| `quiet`, on / `calm`, on / `touch`, on | no sound, less shake, thumbs |
| `picture` | a PNG of what is seen |
| `project` | writes the Godot project |

| Game says `{"e": ...}` | |
|---|---|
| `ready` · `mode`, bench, play, won, lost · `now`, coins, all, hearts, foes, seconds (4 times a second while playing) | |
| `changed`, things, chosen | after every change by hand, once at its end: the page keeps it, for Undo |
| `chosen`, id, kind, box on the screen | |
| `full` | 300 things |
| `picture`, png · `project`, files | |
| `slow`, ms | when a frame takes over 30 ms for two seconds: the page offers fewer blades of grass |

## Pointer on the bench
One finger or left mouse on a thing: chooses and drags it over the land; on nothing: turns the camera around the middle. Two fingers or wheel: nearer, farther, and shove. Right mouse: shove. Q and E turn, R and F lift, Delete removes, Ctrl+D copies, Ctrl+Z is the page's Undo.
