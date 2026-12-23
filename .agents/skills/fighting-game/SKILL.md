---
name: fighting-game
description: Builds a duel of two fighters in 2D or 3D, with fair moves as data, a computer rival and proof of the balance. Use when they want a fighting game, a versus game, combos, "one against one", a new fighter or move.
---
# Make a fighting game

Two people of your own on an empty floor, every move fair on paper, a rival who answers. Stage and beauty come after that.

Step 2 is for a shell in the studio folder, all others for one in the folder of the game; `<studio>` stands in its `AGENTS.md`. In an app with tools `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`.

## Do this
1. **2D or 3D?** `arena_3d`: side steps, chains, walls. `classic_2d`: jumps, shots, quarter circles. The rules for both are ready.
2. **An empty game** beside the studio, then go on in its folder:
```
godot --headless -s tools/studio.gd -- new empty ../my-fight "My Fight" kits=fight,rig,sound
```
   In 2D also the kit `sprite`.
3. **Two fighters as data,** `game/<id>.json`: the form of `kit/fight/data/tove.json` (3D) or `kit/fight/data/suna.json` (2D), never the person. `frames` = startup, active, recovery; `adv` = who may move first after a hit, after a guard. Everyone needs: fast normal (startup 10 or less, 2D 5), low, launch, throw, air attack, super, `lantern` and `snuff` (the comeback: your own name and look). In 3D also string, splat, armour, homing, get-up attack: 18 to 22 moves. In 2D special, command, overhead, knockdown: 11 to 15. The body: a dictionary as in `kit/rig/rig_looks.gd`.
4. **Fair on paper first,** as a test: `FightData.from_dict()`, `problems()` of each is empty, and `FightLab.new(a, b).search({"wall": true, "counter": true, "meter": true})` finds no combo over 50 % of `hp`.
5. **Show it** in `game/main.gd`. The rules decide, the picture only reads:
```
sim = FightSim.new(FightRules.arena_3d(), a, b, 1)
func _physics_process(_delta: float) -> void:
	sim.step(bits, cpu.think(sim, 1))            # bits: FightInput.LP | FightInput.RIGHT ...; cpu: FightCpu.new(2, 7)
	for i in 2:
		var f := sim.fighters[i]
		var v := f.view()
		bodies[i].position = Vector3(f.x, f.y, f.z) / 1000.0
		bodies[i].rotation.y = atan2(-f.face_x, -f.face_z)
		bodies[i].mirrored = not f.looks_right
		bodies[i].pose(v.clip, v.phase, v.t / 1000.0)
```
   Bodies: `RigBody3.build(look)`.
6. **Stage, camera, sparks, contact:** 33 §8 has the sizes, three lights, and which code of `games/arena` you may copy, in which order. Look after each file.
7. **Look at a blow:** `game until "<node>.sim.gap < 1000" do="hold <right>"`, then `game strip count=12 every=4 to=shots/blow.png`.
8. **Let machines fight,** also a test: every `FightOneTrick.all(a)` (he knows one move) against `FightCpu.new(5, 2)`, and ten matches of computer against computer, sides changed. One wins them all? Slow down the move that does most of the damage.
9. **2D: bake when the timing is final,** two minutes a fighter: `kit/sprite/tools/bake.gd` with a job file (its first lines say how), 110 px high. Then `SprSheet.open()` and `draw()`, 0.06 px for each mm.
10. **Then** `sound-and-music`, `menus-and-saves`, thumbs (`ship-it`), a practice room.

## Good looks like
- In the strip the fist is at the body when the health falls.
- Two or three cells in a row are the same picture: the freeze, 7 to 16 steps.
- Worst combo 40 to 50 % of a bar, 2 to 9 hits (2D: 6).
- At most 6 of 100 one-move players beat level 5; nobody wins more than 65 of 100 matches.

## Traps
- "K.O." in the middle hides the loser's head. Words stand over the legs.
- An armoured rush looked fine in the data, and he won 10 of 10. Startup 18 to 23, less damage: 3 of 10.
- Up is a side step when tapped, a jump when held over 6 steps.
- Say it: machines call it balanced, no person has fought yet.

## Read more
- `handbook read "32 §2"`: what a move is, numbers that work
- `handbook read "32 §6"`: balance by machines
- `handbook read "33 §8"`: stage, light, code to take
- `handbook read "35 §7"`: online, later
