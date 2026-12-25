extends "test_map_foes.gd"
## Block and repel in the real game: the button, and what the foes of the first rooms do about it. A bite repelled in time costs nothing and springs back, after a few of them a nibbler kneels and one
## stroke ends it; held too long it is a block; the old one's bite goes through. The room that teaches it is played by test_map_play and test_map_game.

const A := ActInput.ATTACK


func run() -> void:
	_button()
	_stage()
	hero.guards(CmbDuel.learn("res://game/data/duel.json").get("guard", {}))
	await _repels()
	await _blocks()
	await _old_ones_bite()
	scene.world.free()


func _button() -> void:
	MapKeys.file = "user://test_guard_keys.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapKeys.file))
	MapKeys.usual()
	check(MapKeys.name_of(CmbGuard.ACTION, false) == "E" and MapKeys.name_of(CmbGuard.ACTION, true) == "LT", "the button: %s and %s" % [MapKeys.name_of(CmbGuard.ACTION, false), MapKeys.name_of(CmbGuard.ACTION, true)])
	check(MapKeys.put(CmbGuard.ACTION, KEY_G) and MapKeys.name_of(CmbGuard.ACTION, false) == "G", "it can be put on another key")
	check(MapKeys.put(CmbGuard.ACTION, JOY_BUTTON_X, true) and MapKeys.name_of(CmbGuard.ACTION, true) == "X" and MapKeys.name_of("act_attack", true) == "LT", "and changes places with another button of the controller")
	var stroke := InputMap.action_get_events("act_attack").filter(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion)
	check(stroke.size() == 1 and stroke[0].axis == JOY_AXIS_TRIGGER_LEFT, "the stroke lies on the trigger then")
	MapKeys.usual()
	check(MapKeys.name_of(CmbGuard.ACTION, true) == "LT" and MapKeys.name_of("act_attack", true) == "X", "all as before")
	var touch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/touch.json"))
	check(TchLayout.problems(touch.play).is_empty() and (touch.play.buttons as Array).any(func(b: Array) -> bool: return b[0] == "LT"), "and thumbs have it: %s" % [TchLayout.problems(touch.play)])
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/tale/words.json"))
	check(words.move.has(CmbGuard.ACTION) and words.sign.has("repel") and words.hint.has("repel"), "it has its words")
	var teaches := false
	for row: Variant in JSON.parse_string(FileAccess.get_file_as_string("res://game/data/beats.json")).broken_lamp:
		teaches = teaches or CmbGuard.ACTION in (row as Dictionary).get("sign", [])
	check(teaches, "a sign in the third room teaches it")


## One of them before him, brave and hungry.
func _meets(kind: String) -> MapFoe:
	for f in CmbFoe.all.duplicate():
		f.free()
	bits = 0
	hero.go("stand")
	hero.hp = hero.feel.max_hp
	hero.hurt.safe = 0
	hero.guard.balance.mend()
	hero.place(Vector2(3000, hero.position.y))
	hero.facing = 1
	hero.vel = Vector2.ZERO
	var f := MapFoe.put(scene, kind, Vector2(3000 + 300, hero.position.y), {"patience": 4})
	f.facing = -1
	await frames(30)
	return f


## The button goes down so many steps before its teeth close, as somebody does who watches its mouth.
func _until_bite(f: MapFoe, presses: Callable, steps: int = 420) -> void:
	for i in steps:
		if not is_instance_valid(f) or f.hp <= 0:
			return
		bits = presses.call(f)
		await physics_frame


func _repels() -> void:
	for kind: String in ["nibbler", "nibbler_long", "nibbler_small"]:
		var f := await _meets(kind)
		var got := {"repel": 0, "open": 0, "hurt": 0, "end": 0}
		var a := func(_h: Dictionary, _c: int, _at: Vector2) -> void: got.repel += 1
		var b := func(_d: int) -> void: got.hurt += 1
		var c := func(_w: Variant) -> void: got.end += 1
		hero.repelled.connect(a)
		hero.was_hurt.connect(b)
		hero.final_stroke.connect(c)
		f.opened.connect(func(_f: Variant) -> void: got.open += 1)
		var held := [0]
		await _until_bite(f, func(it: MapFoe) -> int:
			held[0] = maxi(held[0] - 1, 0)
			if it.is_open():
				return A if int(it.t) % 12 < 2 else 0
			var mouth := it.st == "attack" and absf(it.position.x - hero.position.x) < 1.25 * TALL
			if mouth and held[0] == 0 and it.t <= 6:
				held[0] = 20
			return CmbGuard.BIT if held[0] > 14 else 0, 1500)
		check(got.repel >= 1 and got.open == 1 and got.end == 1, "%s: its bites spring off, it kneels, one stroke ends it: %s" % [kind, got])
		check(got.hurt == 0 and hero.hp == hero.feel.max_hp, "%s: and he lost nothing" % kind)
		check(not is_instance_valid(f) or f.hp <= 0, "%s: it is beaten" % kind)
		hero.repelled.disconnect(a)
		hero.was_hurt.disconnect(b)
		hero.final_stroke.disconnect(c)


func _blocks() -> void:
	var f := await _meets("nibbler")
	var got := [0]
	var a := func(_h: Dictionary) -> void: got[0] += 1
	hero.guarded.connect(a)
	await _until_bite(f, func(_it: MapFoe) -> int: return CmbGuard.BIT, 300)
	check(got[0] >= 1, "held all the time it is a block: %d" % got[0])
	check(hero.hp < hero.feel.max_hp and hero.hp > hero.feel.max_hp * 0.8, "that costs a little: %d of %d" % [hero.hp, hero.feel.max_hp])
	hero.guarded.disconnect(a)


func _old_ones_bite() -> void:
	var f := await _meets("old_nibbler")
	var before := hero.hp
	await _until_bite(f, func(_it: MapFoe) -> int: return CmbGuard.BIT, 500)
	check(hero.hp < before - 5, "the old one's bite goes through: roll, or be bitten (%d of %d)" % [hero.hp, before])
