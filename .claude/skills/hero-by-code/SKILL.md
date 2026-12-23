---
name: hero-by-code
description: Draws a pixel hero or foe as data and bakes all his moves in minutes. Use when they say "make my own character", "pixel hero", "change how he looks", and no picture is at hand.
---
# A pixel hero by code

One file says how he is built; the kit `draw` paints him in every move. No picture, no program for drawing.

Calls are written for a shell in the folder of the game. The hero is `BODY` in `game/hero_body.gd`, the foe the same in `game/foe_body.gd`.

## Do this
1. **Three words first:** one shape (a wide hat, a hump, a long coat), one colour one remembers, one thing that flies behind him. They come from the person's idea. Write them on top of the file.
2. **Shape: `bones`, then the big parts.** Short legs and `head_size` 1.2 to 1.3: stout, a child, a toy. Long `thigh` and `shin`, 0.9: tall and grown. Then `trunk`, `head`, hat, weapon in `groups`; points are px, he looks right, y goes down. A new group also goes into `order` (back to front), or `problems()` names it.
3. **Look after each change, a few seconds,** before you bake:
```
godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
```
   Open `shots/look.png`. First the black shapes: who is it, which way does he look, where is the weapon? Only when they are clear, the colours.
4. **Colours: `ramps`,** five each, dark to light. Shadows go towards blue or violet, lights towards yellow. Coat, hair, legs and boots far apart in brightness; one part cold when the rest is warm. Lighter than the wall.
5. **He holds something that is no sword?** `own_poses` in `BODY`: write `ready` anew, how he stands with it. Then look at `clips=sword_1,sword_3,start,land`; what still holds a sword you copy from `kit/draw/drw_moves.gd` into `own_moves` and change only there (`crush` in `game/hero_body.gd` shows the form). A blade that hangs below its shaft, like a scythe: `"tip": ["weapon", x, y]`, so it stays out of the floor.
6. **Bake and import,** 1 to 3 minutes for all 28 moves, in the background. Only the line "DRAW: ... pictures" says that it is done:
```
godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd out=art/hero
godot --headless --import
```
7. **Rules follow the body.** More than a third taller or smaller than 72 px: `size` in `HERO`, `game/data.gd`. Longer blade: `reach` in `bones` and the `box` of his blows together. The colours of its light: `blade` in `FEEL`.
8. **See him in the game:** `node tools/godot/cli.mjs look move combo` and `node tools/godot/cli.mjs look move run`; LOOK at both `film.png`. Mend one thing, back to 3.
9. **The foe is another shape, not another colour.** Same steps, `body=game/foe_body.gd out=art/foe`.
10. `node tools/godot/cli.mjs studio check`.

## Good looks like
- In the black shapes of `look.png` you find head, weapon and direction in every step of the run.
- Beside the foe he is still found within 1 second, also at 480 x 270 and with half closed eyes.
- Three big areas of colour, not seven small ones. The face is 10 to 14 px and has one dark eye.
- About 440 pictures of 28 moves (a foe 135 of 8), `check` is green.
- Nothing left of the ramps, the hair and the blade we shipped.

## Traps
- Only new colours on our shape is our hero in a new coat. Change the outline first.
- Hood, scarf and hair on one side melt into one lump. Let something stick out in front or on top.
- A scarf at the collar flies over the hat in a deep blow (look at `sword_3`). Make it shorter: `long` 26 to 20 cured it, more `stiff` made it worse.
- Details under 2 px vanish. Leave them out instead of making them darker.
- After any change `check` is red until you baked and imported again: the sheet knows its body.

## Read more
- `handbook read "40 §7"`: how the kit thinks, all moves
- `handbook read "24 §5"`: characters before any sprite
- `handbook read "03 part 2"`: colours of a ramp
- `handbook read "19 §3"`: sizes of a figure
