extends TestKit
## The roll at the last moment: each foe's blow is slipped in its own way, he is not hurt, gets mana and a stronger stroke. Too early it is only a roll.

var stage: MapStage
var bits: int = 0
var said: Array = []


func run() -> void:
	ActInput.setup()
	var view := ActPixelView.new(Vector2i(1920, 1080))
	root.add_child(view)
	stage = MapStage.make(view.world, "field", {"hour": 14.0})
	stage.remi.control = func() -> int: return bits
	stage.remi.dodged.connect(func(kind: String, _f: CmbFoe) -> void: said.append(kind))
	for one: Array in [["nibbler", "under"], ["nibbler_small", "under"], ["nibbler_long", "aside"], ["old_nibbler", "over"], ["flitter", "aside"]]:
		await _slips(one[0], one[1])
	await _too_early()
	await _backwards()


func _foe(kind: String) -> MapFoe:
	for f in CmbFoe.all.duplicate():
		f.free()
	var remi := stage.remi
	bits = 0
	remi.go("stand")
	remi.place(stage.stands(2600.0))
	remi.facing = 1
	remi.hp = 100
	remi.hurt.safe = 0
	remi.skill.mana = 0.0
	remi.dash_rest = 0
	said.clear()
	await frames(50)
	remi.hurt.safe = 0
	var foe: MapFoe = stage.call_foes([kind], [stage.stands(2600.0 + 340.0)], {})[0]
	foe.rest_left = 0
	return foe


func _slips(kind: String, way: String) -> void:
	var remi := stage.remi
	var foe := await _foe(kind)
	var pressed := false
	for i in 900:
		await physics_frame
		if not is_instance_valid(foe):
			break
		if not pressed and foe.st in ["warn", "attack"] and RemiDodge.lands_in(foe) <= 7.0:
			pressed = true
			bits = ActInput.DASH
			await frames(2)
			bits = 0
			break
	check(pressed and said == [way], "%s: slipped, %s, %s" % [kind, way, said])
	check(remi.skill.mana >= RemiDodge.MANA and remi.sharp > 0, kind + ": mana, and the next stroke is sharper")
	await frames(110)
	check(remi.hp == 100, "%s: not hurt, %d" % [kind, remi.hp])
	check(remi.on_floor and remi.st in ["stand", "crouch"] and stage.skin.turned_by == Vector4.ZERO, "%s: he stands as before, %s" % [kind, remi.st])


func _too_early() -> void:
	var foe := await _foe("nibbler")
	for i in 900:
		await physics_frame
		if foe.st == "warn" and foe.t < 6:
			break
	bits = ActInput.DASH
	await frames(2)
	bits = 0
	await frames(3)
	check(said.is_empty() and stage.remi.st == "roll", "too early: only a roll, %s %s" % [said, stage.remi.st])


func _backwards() -> void:
	var remi := stage.remi
	var foe := await _foe("nibbler")
	foe.rest_left = 999
	var x := remi.position.x
	bits = ActInput.LEFT                           # away from the foe at his right
	await frames(1)
	bits = ActInput.LEFT | ActInput.DASH
	await frames(2)
	bits = 0
	check(remi.st == "dodge" and remi.dodge.kind == "back" and remi.facing == 1, "away from the foe and the roll: backwards, his eyes on it: %s %s %d" % [remi.st, remi.dodge.kind, remi.facing])
	await frames(30)
	check(remi.position.x < x - 240.0 and remi.on_floor and remi.facing == 1, "a good way back, on his feet: %.0f" % (remi.position.x - x))
	check(said.is_empty(), "that is no perfect dodge: nothing came")
	foe.free()
	await frames(40)
	x = remi.position.x
	bits = ActInput.RIGHT | ActInput.DASH
	await frames(2)
	bits = 0
	check(remi.st == "roll", "nobody near: forward as always, %s" % remi.st)
	await frames(60)
	check(remi.position.x > x + 200.0, "forwards: %.0f" % (remi.position.x - x))
	bits = ActInput.DOWN
	await frames(2)
	bits = ActInput.DOWN | ActInput.DASH
	await frames(2)
	bits = 0
	check(remi.st == "dodge" and remi.dodge.kind == "back", "down and the roll: backwards too, %s" % remi.st)
	await frames(40)
	var walker: MapFoe = stage.call_foes(["nibbler"], [stage.stands(1840.0)], {})[0]
	remi.place(stage.stands(1300.0))
	await frames(80)
	check(walker.position.x < 1800.0, "a foe walks down a gentle hill: %.0f" % walker.position.x)
