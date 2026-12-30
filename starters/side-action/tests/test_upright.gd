extends TestKit
## A phone held upright: the picture fills it, with ground under the thumbs; a room made for a wide picture only (upright() is 0) stays whole.


func run() -> void:
	GameMain.settings_file = "user://test_upright.cfg"
	var game: GameMain = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	root.size = Vector2i(390, 844)
	await frames(3)
	var seen := game.view.size
	var room := game.room
	if room.upright() == 0:
		check(seen == GameData.PICTURE and TchPad.turns, "it stays as it is, and the player is asked to turn the phone")
	else:
		check(seen.x >= room.upright() and absf(float(seen.y) / seen.x - 844.0 / 390.0) < 0.01, "%s fills the phone" % seen)
		check(room.camera.size == seen and room.place.view.size == seen and not TchPad.turns, "camera and place know it, nobody has to turn the phone")
		var feet := room.hero.position.y - room.camera.corner.y
		check(feet < seen.y * 0.72, "his feet stand above the thumbs: %d of %d" % [feet, seen.y])
		check(room.camera.corner.y + seen.y <= room.map.area().end.y + GameRoom.UNDER * GameData.TILE, "below there is ground, no hole")
		check(Rect2(Vector2.ZERO, seen).encloses(game.hud.menu_box()), "the menu fits")
		for line in GameHud._lines(GameData.WORDS.keys, seen.x - 16.0).split("\n"):
			check(ActText.width(line) <= seen.x, "the words fit: %s" % line)
	root.size = Vector2i(960, 540)
	await frames(3)
	check(game.view.size == GameData.PICTURE and room.place.view.size == GameData.PICTURE, "turned back it is as it was")
	game.free()
	await frames(2)
