extends TestKit
## Nerin sounds like herself: her swings are water, what she hits cracks like ice, and Remi keeps his own when he leads again.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_nsnd_keys.cfg"
	MapSettings.file = "user://test_nsnd.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_nsnd_"
	await frames(3)
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.tale.now.flags.append("nerin")
	game._nerin()
	await frames(10)
	check(game.form != null, "she has joined")
	_hers()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _line(event: String) -> String:
	return SndLayers.line(event, {"weight": 2, "material": "cloth"}, game.stage.remi.get_meta("snd_style", {}))


func _hers() -> void:
	var his := _line("swing")
	check("slash" in his, "his swing is the pencil's: %s" % his)
	game.form.turns(true)
	check("tide" in _line("swing"), "hers is water: %s" % _line("swing"))
	check("frost_cut" in _line("hit"), "and what she hits cracks like ice: %s" % _line("hit"))
	var wrong := SndLayers.problems(MapSounds.style("nerin"))
	check(wrong.is_empty(), "every part of her lines is there: %s" % [wrong])
	for id: String in ["tide_1", "tide_2", "tide_3", "tide_big_1", "tide_big_2", "frost_cut"]:
		check(SndBox.has("duel_" + id), "her sound %s is made" % id)
	game.form.turns(false)
	check(_line("swing") == his, "he has his own again: %s" % _line("swing"))
	check("slash" in str(MapSounds.style("remi").get("swing_2", "")), "and the book was not written over")
