extends TestKit
## The two quick slots under the faces: potions for his health and for the blue bar, and the pencil that loses a piece when he is bitten.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_potions_keys.cfg"
	MapSettings.file = "user://test_potions.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_potions_"
	await frames(3)
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	await frames(4)
	await _what_lies_there()
	await _drinking()
	await _pencil()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _what_lies_there() -> void:
	var t := game.tale
	check(MapQuick.which(t, "hp") == "" or t.bag.count(MapQuick.which(t, "hp")) >= 0, "a new game can be asked")
	t.bag.add("health_potion", 2)
	t.bag.add("mana_potion", 1)
	t.bag.add("berry_cake", 1)
	check(MapQuick.which(t, "hp") == "health_potion" and MapQuick.which(t, "mp") == "mana_potion", "the potions lie on the two slots")
	t.now["quick_hp"] = "berry_cake"
	check(MapQuick.which(t, "hp") == "berry_cake", "what was chosen in the bag lies there")
	t.now["quick_hp"] = ""
	check(t.book.items.has("health_potion") and t.book.t("item.health_potion") == "Health potion" and t.book.t("item.mana_potion") == "Mana potion", "they have their names")


func _drinking() -> void:
	var t := game.tale
	var remi := game.stage.remi
	var skill := remi.skill
	remi.hurt.safe = 9999
	check(not MapQuick.drink(game.screens, "hp", skill), "whole, he drinks nothing")
	check(t.bag.count("health_potion") == 2, "and the potion stays")
	remi.hp = 20
	await frames(3)
	check(MapQuick.drink(game.screens, "hp", skill), "hurt, he drinks")
	await frames(2)
	check(remi.hp == 80 and t.bag.count("health_potion") == 1, "it closes 60: %d" % remi.hp)
	skill.mana = 10.0
	game.hud.drinks("mp")
	check(skill.mana >= 70.0 and t.bag.count("mana_potion") == 0, "a tap on the blue slot fills the blue bar: %.0f" % skill.mana)
	skill.mana = 10.0
	check(not MapQuick.drink(game.screens, "mp", skill), "none left: nothing happens")
	remi.hp = 30
	await frames(3)
	Input.action_press("tal_eat")
	await frames(3)
	Input.action_release("tal_eat")
	await frames(2)
	check(remi.hp == 90, "Q drinks the health potion: %d" % remi.hp)
	t.bag.add("mana_potion", 1)                  # the key that guards must not drink: a fighter presses it all the time
	skill.mana = 10.0
	for code: Key in [KEY_E, KEY_U]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		k.pressed = true
		Input.parse_input_event(k)
		Input.flush_buffered_events()
		await frames(3)
		k = k.duplicate()
		k.pressed = false
		Input.parse_input_event(k)
		Input.flush_buffered_events()
		await frames(3)
	check(t.bag.count("mana_potion") == 1, "the guard keys drink nothing")
	var r := InputEventKey.new()
	r.physical_keycode = KEY_R
	r.pressed = true
	Input.parse_input_event(r)
	Input.flush_buffered_events()
	await frames(3)
	r = r.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	Input.flush_buffered_events()
	await frames(2)
	check(t.bag.count("mana_potion") == 0 and skill.mana >= 70.0, "R drinks the mana potion: %.0f" % skill.mana)


func _pencil() -> void:
	var remi := game.stage.remi
	var hud := game.hud
	await frames(60)
	remi.hp = 40
	await frames(4)
	check(hud._bits.size() > 0, "a bite makes wood fly")
	check(hud._lost > hud._was, "the piece that goes is still seen a moment")
	await frames(120)
	check(hud._bits.is_empty() and is_equal_approx(hud._lost, hud._was), "then the pencil is just shorter")
	check(hud.slot_rect("hp").position.y > hud.screens.look.size * 4.0, "the slots lie under the faces")
