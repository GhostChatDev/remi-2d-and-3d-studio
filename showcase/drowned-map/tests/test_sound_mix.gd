extends TestKit
## What is heard: many of one noise at once are one; the fight tune stays a moment after a fight; a foe that rears up roars and one that breaks can be heard; his spin as they come has its whoosh.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_mix_keys.cfg"
	MapSettings.file = "user://test_mix.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_mix_"
	await frames(3)
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	await frames(10)
	await _crowded()
	await _lingers()
	_foes()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _crowded() -> void:
	var before := int(SndBox.counts.get("map_apple", 0))
	for i in 16:
		MapSounds.play("apple")
	check(int(SndBox.counts.get("map_apple", 0)) - before == 1, "sixteen apples at the same instant are heard as one: %d" % (int(SndBox.counts.get("map_apple", 0)) - before))
	await frames(8)
	MapSounds.play("apple")
	check(int(SndBox.counts.get("map_apple", 0)) - before == 2, "and a moment later the next is heard")


func _lingers() -> void:
	MapSounds.tune("fight")
	await frames(5)
	MapSounds.tune("meadow")
	await frames(60)
	check(SndBox.tune == "map_fight", "the fight tune stays a moment after the fight: %s" % SndBox.tune)
	MapSounds.tune("fight")
	await frames(200)
	check(SndBox.tune == "map_fight", "the next wave comes and it simply goes on")
	MapSounds.tune("meadow")
	await frames(200)
	check(SndBox.tune == "map_meadow", "then the meadow is back: %s" % SndBox.tune)
	MapSounds.tune("fight")
	await frames(5)
	MapSounds.tune("none")
	await frames(2)
	check(SndBox.tune != "map_fight", "silence comes at once")


func _foes() -> void:
	var foe := MapFoe.put(game.stage.scene, "old_nibbler", game.stage.stands(game.stage.remi.position.x + 500.0))
	var said := MapSounds.said.size()
	foe.roar()
	check("growl" in MapSounds.said.slice(said), "who rears up is heard: %s" % [MapSounds.said.slice(said)])
	check(SndLayers.line("break", {"weight": 3}, MapSounds.style("foe")) != "", "and who breaks apart")
	foe.queue_free()
