# Hand-over of "place" (contract 1), branch bp/place

## 1. Block for proof/arcade/CONTRACT.md (under "Shapes that several parts share", after the example of place.json)

`place.json` in more words. Written only by `tools/pictures/place.py`; nothing in it is set by hand (sizes and sway of a thing: `place.py set`).
- `files` of a layer stand side by side, left to right, all with the same height; together they are one round, the last goes on into the first. `y` is their upper edge in the picture of `view`. Every layer goes down to the lower border. No PNG side is over 2,048 px.
- `haze` (0 to 0.6, left out below 0.04) is what the GAME still lays over the layer: `colour + (haze - colour) * share`. What the picture has already is not counted again.
- `depth` of the sky: 0 with one picture, it stands still. With two or more it is 0.05: it goes by very slowly, so after some screens there are other clouds (it loops like every layer).
- `blur` is only told: the softness is baked into the picture.
- `ground`: `top`, `side` and `steep` are strips with their outer edge upwards; one stands `lip_px` below the upper edge of each. All go on for ever sideways. Their lower part runs out clear, so `fill` (1,024 x 1,024, endless both ways) must lie below them. `side` is for upright edges (turn it a quarter), `steep` for slopes over about 35 degrees. For whoever lays them along a line (as `plc_look.py` does): (1) end a strip before the line bends over it: inwards where another part of the line is nearer, and below a hollow after about 1.1 x the radius of the bend, or it is pulled out like a fan (`plc_look.room`); (2) a face turned away from `light.from` is darker and cooler, down to about 0.6, one turned to it a little brighter (`plc_look.lit`): the pictures all have their light on the upper edge, so an upright edge on the shady side looks wrong without this; (3) no corner in the line, radius about 40 px at an upright edge, 100 px on hills.
- `props`: `box` is [x, y, wide, high] on the sheet, `foot` is px from the corner of the box to the point that stands on the ground (a little above the lowest grass, so that it sinks in). Sizes are right beside a hero of 240 px at 1,080 lines.
- `told`: the faults that were left, the grave ones first.
- With `--pixel 270`: the folder `pixel_270/` has the same files with hard edges, one or two ramps for each layer, a `place.json` with `view` [480, 270], and `place.gd`, a place script for `kit/stage` (`"picture"` strokes, `takes: []`: the light of the stage works on a layer only when you name it there).

## 2. Chapter 45 "Painted worlds", part A

# 45. Painted worlds: seven pictures become a place

One big picture behind the hero is a wall. A world is five layers that move at their own speed, a ground that never shows where it begins again, and things that stand on it, all in ONE light. `tools/pictures/place.py` leads you from one line of words to that, start with its first command and do what the last line of each answer says ("next: ...").

**Not proven yet:** all numbers here come from a sample place painted by code and from made pictures with the usual faults of picture makers built in (`tools/pictures/tests/place`). No picture of a real picture maker has gone through it. Look at `look.jpg` before you trust it, and tell the person that this is the first real one.

It needs Python 3.9 or newer with Pillow and numpy, no network. Seven pictures of 1920 x 1080 take about a minute of one slow core and 650 MB of memory, sixteen of them (the sample) about a minute and a half and 770 MB.

## 1. The way

```
python3 tools/pictures/place.py order --what "a river ford between willows, late summer evening" --light left --out art/ford
```
1. **Order.** `--what` is the place and the time of day in one line. `--light left` or `right`: one light for all pictures. `--props "old willow, mossy boulder, tall reeds"` names up to eight things. Add `--key green` when the place itself is pink or violet, `--style pixel` when it becomes pixel art. It prints seven texts: sky, far, middle, trees, props, ground, near. Give them **word for word**: size, ground colour and light are in them, and the tool counts on them.
2. **The sky first, alone.** It carries the light, and every other picture gets it as the reference. Go on only when its bright side is right and its lower part is calm haze. The person should like this picture: the whole place takes its mood.
3. **Check.** `place.py check art/ford` reads every picture and says `good`, `to know`, `look` or `MAKE AGAIN`, with the words for the new order.
4. **Cut.** `place.py cut art/ford` joins, matches, cuts, writes `place.json` and `look.jpg`: the whole place, three screens wide, with a body in it to see the sizes.
5. **Look at `look.jpg`, large.** Joins, light, sizes beside the body. A thing too tall or too stiff: `place.py set art/ford reeds.tall=1.2 reeds.sway=0.9`, then cut again.
6. **Longer.** The same tree again after one screen is what the eye finds first. `place.py order --more trees --out art/ford` orders a second picture that goes on where the first one ends; also for far, middle, near. Three or four pictures of trees and two of sky, far and middle are worth more than any other picture you can order. `order --more props --props "tree stump, broken cart, tall flowers"` orders up to eight more things (`props_2.png`): in `look.jpg` each tall thing stands only once. `order --more sky`: with one sky the same cloud stands behind every screen of the way.

## 2. What the tool mends, what it only tells

| Fault of the picture | What happens |
|---|---|
| The right end does not go on into the left one | mended: both ends overlap by a sixth, the crests are bent to one height, the cut goes where the pictures differ least |
| Another colour of light than the sky | drawn a part of the way to it, and told |
| A frame, lines, letters, specks | taken away, and told (letters nearly as bright as the sky behind them are not seen) |
| A ground colour that is not even, soft edges, JPEG dirt | cut out anyway; the pink is taken out of the rims and gaps. In very soft pictures a few pale px stay in thin leaves |
| Another size, too low or too high in the picture | brought to size and to its height, and told |
| Two things that touch | cut apart where they are thinnest, and told |
| **Light from the other side** | **told, never mended.** A mirrored tree would be right, a bridge or a place that goes on would not. Order it again |
| A thing or a band of ground is missing | told: order it again |

## 3. What makes a painted world good

- **Big shapes first.** One great thing far away that one wants to reach, not in the middle. One thing in the middle distance that tells a story. Few trees, each another kind, size and shape, with wide gaps.
- **Light with one direction.** Warm on the lit side, cool in the shade, never grey. It must be readable on the smallest stone.
- **Air.** The farther, the paler, the nearer to the colour of the horizon, the fewer contrasts. The darkest dark stands right before the eye.
- **Soft and hard edges.** Hard only where light meets shade and where one stands. No outline round far things.
- **A quiet band where people fight.** Between the knee and the head of the hero lie no small contrasts.

## 4. The same place as pixel art

`place.py cut art/ford --pixel 270 --colours 48` makes `art/ford/pixel_270/`: every layer in one or two ramps from dark to light, hard edges, whole px, and `place.gd` for `kit/stage`. See it and bake it with the two commands in its first lines. Only then name `"takes": ["glow"]` on the layers the lamp should reach. 32 colours look bolder, 64 softer.

## 3. Line for AGENTS.md

- `tools/pictures/place.py` (Python): a painted world from seven pictures of a picture maker: `order` (also `--more sky|far|middle|trees|props|near`), `check`, `cut` (also as pixel art), `set`. Writes `place.json`. Chapter 45. Tests: `tools/pictures/tests/test_plc_*.py`; sample painted by code: `tests/place/bench.py <folder>`, its pictures `ford_more.py`.

## 4. For the skill `painted-place`

Say what place, order, sky first, look at it, six more with the sky as reference, check, cut, LOOK at look.jpg, `--more trees`, cut again. Never repair light from the wrong side by mirroring. Never skip looking.

## 5. Credits

None. No outside code, picture or sound; the sample is painted by our own code. Needs Pillow and numpy, as hero.py does.

## 6. Not checked

- **No picture of a real picture maker has gone through the tool.** All faults were built into made pictures (`tests/place/faults.py`): a wrong end, light from the other side, other sizes, soft edges, a frame, letters, things that touch, an uneven ground colour, JPEG.
- Whether a real picture maker keeps to the order (four bands on one picture, eight things in a grid, an empty lower part).
- `kit/paint` does not exist on this branch: `PntPlace.open` in the last line of `cut` is the call of the plan, nobody has run it. The pixel version was baked with `kit/stage` headless (Godot 4.7.2).
- Only Python 3.13, Pillow 13 and numpy 2.5 were run; 3.9 is by reading the code. The test pictures with letters need Pillow 10.1.
- Letters in the sky are only found when they stand out clearly from it; pale letters on a bright sky were NOT found in one trial.
- The side of the light is read from the outlines of forms (for the sky: where it is brighter), and told only when it is clear. A picture with flat light or few outlines passes in silence, and the ground is not looked at: use your eyes.
- Two pictures of the same layer that were painted at a very different scale are brought to one height, not to one scale of leaves.

## 7. State after the last round, and what is still weak

Mended: the same tree, fence, stone and cloud again within two screens (`order --more props`, `order --more sky`, a second look at where the sample puts its things); the flat dark earth (the order asks for stones, roots and a paler layer, the sample has them); the straight cut at the step (one line without a corner, faces away from the light dark, strips end before a bend).

Weak still:
- Pixel art: a thing with a small spot of a strange colour (rose blooms, red mushroom hats) loses it, all things share two ramps.
- The top strip comes again after about 1,600 px: who looks for it finds the same grey stones.
- A far layer of two pictures comes again after 3,200 px of its own; at its speed that is more than eight screens of way, but in `look.jpg` (no movement, all layers side by side) the bridge can be seen twice.
- The things in `look.jpg` are set by a simple rule, not by a painter: here and there one stands before a trunk.
- `cut` says of one join in the sample's sky "1.7 times a usual step". I looked at it large and found no line.
- `look.jpg` is not the game: whether `kit/paint` lays strips round corners as softly is for its builder (points 1 to 3 at `ground` above).

