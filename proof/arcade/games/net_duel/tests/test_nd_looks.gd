extends NdBench
## What the reviewer of this game saw with his eyes, as checks: words that cover faces, a second window with a wrong name.


func run() -> void:
	await open_game()
	for kind: String in ["arena_3d", "classic_2d"]:
		await _faces(kind)
	await _second_window()
	await close_game()


## In a whole match, every step a big word stands on the screen: how far are the heads under its band?
func _faces(kind: String) -> void:
	game.to_title()
	game.rules = kind
	game.tour_rules = {"rounds": 2, "clock": 3600, "intro": 60}
	game.start_tour()
	var cpu := FightCpu.new(5, 3)
	var near_by: float = 999.0
	var said: Dictionary = {}
	var when: String = ""
	for i in 9000:
		var bits: int = cpu.think(game.bout.sim, 0)
		for k in 10:
			send_key(NdPad.KEYS[0][k], bits >> k & 1)
		await physics_frame
		var band := game.hud.band()
		if band.size.y > 0.0:
			said[game.hud._word] = true
			for f in 2:
				var top := game.stage.camera.unproject_position(game.stage.bodies[f].joint("head") + Vector3(0, 0.14, 0))
				var room: float = top.y - band.end.y
				if game.bout.sim.fighters[f].y == 0 and room < near_by:
					near_by = room
					when = game.hud._word
		if game.showed_end:
			break
	for k in 10:
		send_key(NdPad.KEYS[0][k], false)
	check(said.has("ROUND 1") and said.has("FIGHT") and said.has("DOWN") and said.size() >= 5, "%s: the words were said: %s" % [kind, said.keys()])
	check(near_by > 0.0, "%s: no word lies over a face (nearest %.0f px under the band, at %s)" % [kind, near_by, when])


## The button for real: a second program is started, comes in by itself and has its own name and file.
func _second_window() -> void:
	game.to_title()
	NdSave.name = "Tester"
	NdSave.write()
	var id := game.second_window(["--headless", "--audio-driver", "Dummy"])
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 20000 and game.lobby.them.is_empty():
		OS.delay_msec(5)
		await physics_frame
	check(game.lobby.them.get("name") == "Second", "the second window comes in as \"%s\"" % game.lobby.them.get("name", "nobody"))
	OS.kill(id)
	var file := ConfigFile.new()
	file.load(NdSave.path)
	check(file.get_value("save", "name") == "Tester", "and does not write over the settings of the first")
