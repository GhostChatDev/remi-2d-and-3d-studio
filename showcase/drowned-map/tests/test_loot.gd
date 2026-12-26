extends TestKit
## Chests in the rooms, loot that jumps out, and Moll who sells things further on in the second story and has two jobs.

var game: MapGame
const CHESTS: Array = ["willow_bank", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]


func run() -> void:
	MapKeys.file = "user://test_loot_keys.cfg"
	MapSettings.file = "user://test_loot.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_loot_"
	await frames(3)
	await _new_game()
	for room: String in CHESTS:
		await _chest(room)
	await _moll()
	await _beaten()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _new_game() -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	await frames(3)


func _into(room: String) -> void:
	while game.screens.top != null:
		game.screens.close()
	game.tale.now.room = room
	game.tale.enter(room, "L")
	game.build()
	for i in 4:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()


func _loot() -> int:
	return game.stage.scene.world.get_children().filter(func(n: Node) -> bool: return n is MapLoot).size()


func _chest(room: String) -> void:
	await _into(room)
	var chest: TalThing = null
	for t in game.room.things:
		if t.kind == "chest" and t.id.ends_with("V"):
			chest = t
	check(chest != null, "%s has a chest" % room)
	if chest == null:
		return
	var at := chest.position
	check(not game.stage.is_wet(at.x) and absf(game.stage.stands(at.x).y - at.y) < 40.0, "%s: it stands on dry ground: %s" % [room, at])
	var items: Dictionary = chest.row.get("items", {})
	var had := {}
	for id: String in items:
		had[id] = game.tale.bag.count(id)
	var coins: int = game.tale.now.coins
	await frames(2)
	game.tale.open(chest.id)
	await frames(4)
	check(items.keys().all(func(id: String) -> bool: return game.tale.bag.count(id) == had[id] + int(items[id])), "%s: what was in it is in the bag" % room)
	check(game.tale.now.coins > coins, "%s: and coins: %d" % [room, game.tale.now.coins - coins])
	check(_loot() >= 1, "%s: and it is seen to jump out" % room)


func _moll() -> void:
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote", "lamp_lit", "home", "to_tower"])
	await _into("wood_path")
	var there := game.room.thing("moll")
	check(there != null, "Moll is in the paper wood")
	check(there != null and absf(there.position.x - 1160.0) < 30.0, "where she was put, not at the way in: %s" % [there.position if there != null else Vector2.ZERO])
	var talk := game.tale.talk_to("moll")
	check(talk != null and talk.id == "moll_first", "she greets him")
	check(game.tale.book.shops.has("moll") and game.tale.book.shops.moll.sells.has("glass_nib"), "she sells a nib of glass")
	game.tale.quests.start("foxes")
	for i in 5:
		game.tale.beat("paper_fox")
	check(game.tale.quests.is_in("foxes", "done"), "five foxes finish her first job")


func _beaten() -> void:
	await _into("field")
	for n: Node in game.stage.scene.world.get_children():
		if n is MapLoot:
			n.free()
	var f := MapFoe.put(game.stage.scene, "nibbler", game.stage.stands(900.0))
	await frames(2)
	MapLoot.burst(game.stage.scene.world, f.middle(), {"coins": 9, "items": {"reed": 1}}, game.tale, f.position.y)
	check(_loot() == 1, "what a beaten one had jumps out")
	for i in 240:
		await physics_frame
	check(_loot() == 0, "and flies to him and is gone")
