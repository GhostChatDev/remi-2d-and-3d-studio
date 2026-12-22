extends NdBench
## What the reviewer of this game saw with his eyes, as checks: words that cover faces, a second window with a wrong name.


func run() -> void:
	await open_game()
	for kind: String in ["arena_3d", "classic_2d"]:
		await _faces(kind)
	await _places()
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


## Each station is a place of its own, a replay shows the same one, and nothing on the rim stands before the fighters.
func _places() -> void:
	var seen: Array = []
	for station in 4:
		game.station = station
		var began := Time.get_ticks_msec()
		game.start_station()
		var ms := Time.get_ticks_msec() - began
		await steps(4)
		seen.append(game.stage.scene.place)
		check(ms < 3000, "%s is built in %d ms, %d things" % [NdScene.NAMES[game.stage.scene.place], ms, game.stage.scene.get_child_count()])
	check(seen == [0, 1, 2, 3], "four stations, four places: %s" % [seen])
	var log := game.bout.log
	log.print_number = NetSetup.fingerprint()
	log.setup.place = 3
	log.save()
	game.stage.go_to(0)
	game.watch_last()
	check(game.mode == NdGame.Mode.REPLAY and game.stage.scene.place == 3, "a replay is shown where it was fought")
	var hidden: int = 0
	var blocks: int = 0
	for i in 24:                     # once round the floor, from the farthest the camera stands
		var out := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var look := out * 4.6 + Vector3(0, 1.1, 0)
		game.stage.scene.clear_view(look + out * 5.4, look)
		for n in game.stage.scene.rim:
			hidden += int(not n.visible)
			var way := (n.position - look).dot(out)
			blocks += int(n.visible and way > 1.0 and way < 5.4)
	check(hidden > 24 and blocks == 0, "what would stand before the picture steps aside")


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
