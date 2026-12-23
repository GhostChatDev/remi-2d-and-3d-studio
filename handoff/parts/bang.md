# Hand-over of package "bang" (kits bang and mech), branch bp/bang

## 1. For proof/arcade/CONTRACT.md
Prefixes to add to the list: `Bng` blasts, `Mch` machines.

## Blasts (`kit/bang/`, prefix Bng)
One line for a blast with everything in it: flash, fire that rolls and turns to smoke, dust, mark on the floor, light, shake, wind, loose bits, sound id. Needs action, feel, sound, test.
```
BngBlast.at(world, Vector2(410, 180), {"kind": "fuel", "size": 64})      ground, air, fuel, metal, water, small; helpers: puff, trail (behind what flies burning), burn, plume (the last two go on until stop(steps))
        words: size (pixels: drawn at the nearest size there is a sheet of, and it says how to bake yours), look "pixel" | "painted" (left out: painted where the camera is smooth), number 0..3, flip, quiet, freeze, back, team + damage + reach (then it hurts and breaks weak walls)
BngBlast.chain(world, Rect2(380, 120, 90, 60), 7, 40, {"kind": "fuel"})  seven small ones over 40 steps, faster and faster, then the big one; several when the place is wide or high (count 0: as many small ones as it needs)
BngBlast.warm(["small", "fuel"])                                         at the start of a level: the first blast of a kind loads its pictures, up to 90 ms
BngBlast.ramps = {"fire": [eight colours, hot to cold], ...}             other colours for painted blasts; for pixels bake a sheet: tools/bake.gd fire=...
BngStorm.on(world).casing(muzzle, Vector2(-1.4, -2.6))                   .spark .drop .bit(name, at, v, colour) .burst(kind, at, size); 600 in one draw, they bounce and lie; signal bounced
BngMark.on_floor(world, place, half: px)                                              the burnt mark
BngBoard.at(world3d, Vector3(2, 0, 0), {"kind": "fuel", "size": 1.6})    the same blast in 3D, size in metres, with lamp, loose bits and a burnt mark on the floor; "floor": its height for blasts in the air
godot --headless -s kit/bang/tools/bake.gd -- kind=fuel size=40 look=pixel out=art/bang      then BngSheet.also("res://art/bang")
```
At most 3 big flashes a second, none with ActJuice.calm. The place of ground, fuel and water is on the floor. It waits while ActStep holds the time.
Sound ids asked for (contract 7 fills them): `blast_ground blast_air blast_fuel blast_metal blast_water blast_small` (until then `blast`), `casing`, `clank` (a part hits the floor; silent until it exists).

## Machines (`kit/mech/`, prefix Mch)
A machine with parts, from a JSON file. Needs draw, action, feel, sound, bang, test. Two of ours: `kit/mech/machines/kettle_crab.json`, `lantern_toad.json`.
```
var crab := MchMachine.make(MchMachine.read("res://game/crab.json"))     an ActBody: place(), vel, facing, move; world.add_child(crab)
crab.part_broke(id)  state_changed(number)  wrecked  was_hit(id, damage)  entered(who)  left(who, thrown)          signals
crab.take({"at": Vector2(436, 146), "dir": 1, "damage": 4, "weight": 2})     the hit of ActFoe.take; "at" says which part. ActBox.strike finds the parts by itself
crab.aim("gun", hero.middle())    crab.muzzle("gun") -> Vector2    crab.kick("gun")
crab.get_in(hero) -> bool    crab.get_out()                              only with "ride" in the data
crab.parts.gun.gone, .hp, .condition    crab.main.hp    crab.stage    crab.gone
godot --headless -s kit/mech/tools/mech.gd -- machine=res://game/crab.json out=/tmp/crab.png [scale=3: for painted games, soft instead of woven]      faults in words, crab.webp + crab_sheet.json, a picture of all states; then --import once
```
One blow over several parts hurts one. A part broken off is gone from the hit boxes. The hull gets lighter, small parts turn white, at most every 20 steps. The brain (what it does when) stays in the game.

## 2. For chapter 37, part A

### Explosions
A reward has an order. Two pictures of white with rays, then the ball of fire, eight to twelve steps long. It rolls, tears open and turns to dark smoke from the outside in. The smoke stays longer than the fire. A round grey cloud from the start looks like dust, not like fire.

- One line: `BngBlast.at(world, place, {"kind": "fuel"})`. Kinds: ground (earth flies up), air (round), fuel (large, black smoke), metal (sparks and plates), water, small.
- Four throws of each kind and turned over: eight in a row never look the same.
- Loose bits come out of the fire late and behind it. Dark bits in front of the white ball make it dirty.
- A big foe dies in a chain: small ones over 40 steps, faster and faster, then the big one. `BngBlast.chain(...)`.
- Not more than three big flashes a second. The kit counts them.
- Load before the fight: `BngBlast.warm(["small", "fuel"])`. The first blast of a kind takes up to 90 ms otherwise.
- Look at `kit/bang/tests/board.png` at full size before you change a kind. The words of a kind stand in `kit/bang/bng_kinds.gd`.

### Machines
Copy `kit/mech/machines/kettle_crab.json`, change shapes and colours, bake, look, change again. All numbers are px from the feet (hull) or from the joint (parts), facing right.

| Word | What |
|---|---|
| ramps | lists of four or five colours, dark to light; strokes name them by number |
| parts: id, on, joint | exactly one part has no `on`: the hull |
| hp | without it a part cannot break; hits go to what it sits on |
| shape | strokes back to front: poly, soft, tube, ball, wheel, lamp, bolts, seam, slit, grille, track, leg (their numbers: head of `mch_paint.gd`) |
| aims | [lowest, highest] degrees; -90 is up. Nine pictures |
| breaks, leaves | flies, falls or hangs; `stump` stays at the joint |
| states | below (share of the health of the hull), dents, smoke, fire, tilt |
| wreck | burns (steps), blast (kind), tilt, dents (how torn), keeps ["far_legs"]: parts that stay with it. Belts always stay. A machine on legs needs one, or its wreck is a small heap |
| ride | seat [x, y], enter (steps) |

- **Damage changes the outline.** Paint over the same outline is not seen in a fight. The tool says so when a state changes less than 6 %. Ours change 8 to 79 %.
- Wounds sit where other parts do not hide them, two of three at the edge. More damage keeps the old holes and adds new ones.
- Wheels, belts and legs run by the ground that goes by, not by time.
- Health, speed, smoke may change without a new bake. Shapes, colours, dents and tilt need one.
- Order the player sees: hit, sparks, hole, smoke, a part flies off with a trail of smoke, fire, chain, big blast, burning wreck.

## 3. For AGENTS.md
Table A, row "Run-and-gun": add `bang mech` to the kits. Rows "Blade action", "Roguelite", "Castle", "2D fighter": `bang` if something blows up.
Table B, new row: `| Explosions, loose bits, machines that come apart | 37 §Explosions, 37 §Machines | 3D: BngBoard |`
One line: "Something blows up: `BngBlast.at(world, place, {"kind": "fuel"})`. A tank or a boss made of parts: copy `kit/mech/machines/kettle_crab.json` and bake it with `kit/mech/tools/mech.gd`. Never draw discs for fire."
Skill `run-and-gun`: name both lines and both board pictures.

## 4. Credits
Nothing from outside. Model, painter, data and pictures are our own.

## 5. Where it differs from contract 3
- 3D: no flat sheet file. BngBoard shows the painted sheet on a board that turns to the camera.
- Size: about 3,400 lines of our own code with tools, shaders and comments, instead of about 1,500.
- Sheets of bang 2.49 MB in decimal (2,431 KB; the test stops at 2,500 KB). There is no room for another kind.
- `MchMachine` is an ActBody, not an ActFoe: it has no brain.

## 6. What still looks wrong
- All blasts have the light from the upper left; the smoke of a metal blast is as solid as that of a fuel blast.
- Torn edges have one style on every machine.
- A hanging part swings a little stiffly, over the hull and in front of it.
- In 3D a blast is a flat board: a camera that flies round it fast sees that it turns along.
- Fire and ground blasts end flat on the floor in 2D: right on a floor, a cut line if a game sets one off in the air. Use `air` there.

## 7. Not checked
- No game uses the kits yet; no person has played with them. Sounds of their own are missing.
- No phone and no real graphics card. The painted look reads its sheet eight times for each px since the last change: cheap on a desktop, not measured on a phone.
- The reviewer ran both kits in a browser (WebGL 2) before the last changes of the shaders; not repeated.
- Machines on slopes and moving floors.
- The whole suite was not run, only the tests named in the report.

## 8. Findings of the reviewer: all ten mended, each with a test
Riding with the kit's own hero; a part on a part in the tool; part_broke once; two blasts are two blows; a boss whole on its paper and a square sheet; a word when no sheet has the size; rings beside painted blasts; the round foot in 3D; smoke column, water, earth; twenty slips in the data told in words. Found besides: a chain threw every other small blast at (0, 0); a sheet of a single throw crashed; a painted sheet with two rows for a throw showed wrong pictures.
