---
name: look-and-light
description: Gives a game one look, few colours, a painted room with depth and moving light, effects with a meaning. Use when they say "make it beautiful", "it looks boring", "art style", "lighting".
---
# Look and light

Fewer decisions, kept everywhere: one big colour, one second, one loud one, and one light that means something.

Calls are written for a shell in the folder of the game. Our start moves well, so begin; in a game of gray boxes first `game-feel`.

## Do this
1. **See what is there:** `node tools/godot/cli.mjs game start`, then `game shot to=shots/before.png`. Say in words what one sees first, second, third.
2. **Five decisions** (24 §1) into `STYLE-LOCK.md`: feeling, shape, light, colour, surface. From this person's story, not from a game they named.
3. **One ramp for the room:** 8 to 10 steps, dark to light, from one colour family, and a second of 4 to 6 for the light. `COLOURS` in `game/data.gd` (`wall`, `deep`, `edge`, `soft`) are steps of the same ramp, or the walls look glued on. `blade` in `FEEL`: the light of his blows, too.
4. **Look at the shelf before you write a shader:** `godot --headless -s tools/studio.gd -- shelf shader`, one name shows its use, `-- add <item>` brings it: water, fire, burning away, blur, a ring in the air.
5. **Paint the room as data** (pixel games): bring the kit, copy `kit/stage/places/wood.gd` to `game/<place>.gd`, change every word of it: far view, one light, big shapes one step apart, then the edges that look at the light.
```
node tools/godot/cli.mjs studio kit_add stage
godot --headless --import
godot --headless -s kit/stage/tools/stage.gd -- place=res://game/<place>.gd look=shots/place.png x=0 big=2
godot --headless -s kit/stage/tools/stage.gd -- place=res://game/<place>.gd out=res://art/<place>
godot --headless --import
```
6. **Into the game,** `game/room.gd`: `var stage: StgRoom`, then `stage = StgRoom.open("res://art/<place>")`, last in the list that is added in `_init`. In `_ready`, after the hero stands: `stage.light_on(hero)`, the same for each foe (he turns dull far from the light? `light_on(hero, 0.4)`: less shade), and `FxFeel.of(hero).lit.connect(stage.answer)`: great blows light the room.
7. **Look in the game,** never only at `look=`: a shot at the start, in the middle, in a fight, and high up. Shrink one to 200 px and make it grey. Mend light and dark first, one thing at a time.
8. `node tools/godot/cli.mjs studio check`, and show `before` beside after.

In 3D: `three-d`, and the last line below.

## Good looks like
- Grey and 200 px wide you still find hero, danger and way out.
- `node tools/godot/cli.mjs asset palette shots/after.png`: the big family 70 % or more, the loud colour under 5 %, and only where it means something (home, danger, goal).
- One light. Edges of hero, posts and walls shine on its side; his coat trails before a calm wall.
- Far things have less contrast than near ones; where blows fall the wall has one or two tones.
- Somebody can say the place in one sentence: "a ferry landing at dusk, one window lit".

## Traps
- The room of our start paints flat pillars in `_draw`, over the stage. Take out all before `var beat` but `col`. Platforms are painted in `_tile`.
- A room higher than one picture is painted down to its floor, but layers of another depth slide up and down in it. Give the near one depth 1.0, set the others by eye in the game, water only for the lowest view.
- Red on dark green is loud in colour and gone in grey. A bright hat, blade or edge saves him.
- `takes`, `top` and `low` say what light does to a layer. Is the near layer as bright as the hero, lower its `top`.
- Do not hide a dull picture under bloom, shake or particles.
- The kit is not tried on pictures of 540 lines and more, nor on phones. You judged stills: say so.

## Read more
- `handbook read "24 §2"`: the squint tests
- `handbook read "24 §9"`: a lit room by code
- `handbook read "03 part 2"`: the style lock sheet
- `handbook read "27 §1"`: light in 3D, in this order
