extends NdBench
## The duel played from the title to the ending through the real keys: tour, pause, losing, replay, and a match over real UDP.


func run() -> void:
	await open_game()
	check(game.menu.page == "title" and game.mode == NdGame.Mode.MENU and game.bout.sim.step_no > 0, "the title, with a match running behind it")
	await _pages()
	await _lose()
	await _tour()
	await _replay()
	await _online()
	await _free_line()
	check(game.menu.page == "title", "giving up goes back to the title")
	await key(KEY_ESCAPE)
	await steps(5)
	check(not is_instance_valid(game) and current_scene is Launcher, "Escape at the title goes back to the launcher")
	current_scene.free()


func _pages() -> void:
	for page: Array in [["HOW TO PLAY", "help"], ["TRY A LINE", "free"], ["TWO PLAYERS HERE", "here"], ["OPTIONS", "options"], ["PLAY ONLINE", "online"]]:
		var found := await press(page[0])
		check(found and game.menu.page == page[1], "%s opens" % page[0])
		await key(KEY_ESCAPE)
	await press("OPTIONS")
	for i in 20:
		if (root.gui_get_focus_owner() as Control) is Button and (root.gui_get_focus_owner() as Button).text.begins_with("LESS MOTION"):
			break
		await key(KEY_DOWN)
	await key(KEY_RIGHT)
	check(NdSave.calm, "less motion is switched with the arrow key")
	var file := ConfigFile.new()
	check(file.load(NdSave.path) == OK and file.get_value("save", "calm") == true, "and kept in the file")
	await key(KEY_LEFT)
	await key(KEY_ESCAPE)


## Standing still loses.
func _lose() -> void:
	game.tour_rules = {"rounds": 1, "clock": 1500, "intro": 30}
	await press("THE LONG LINE")
	check(game.menu.page == "tour" and await press("START") and game.mode == NdGame.Mode.FIGHT, "the tour begins at the first station")
	await steps(60)
	await key(KEY_ESCAPE)
	var at := game.bout.sim.step_no
	await steps(30)
	check(game.menu.page == "pause" and game.bout.sim.step_no == at, "Escape stops both ends of a made line")
	await key(KEY_ESCAPE)
	await steps(10)
	check(game.menu.page == "" and game.bout.sim.step_no > at, "and lets them go on")
	await key(KEY_T)
	check(game._other_stage != null, "T shows the far end")
	await steps(20)
	var walked := game.bout.sim.fighters[0].x
	send_key(KEY_A, true)
	await steps(25)
	send_key(KEY_A, false)
	check(game.bout.sim.fighters[0].x < walked - 100, "the key A walks to the left")
	for i in 3000:
		await physics_frame
		if game.showed_end:
			break
	check(game.bout.sim.winner == 1 and game.menu.page == "result" and game.tour_lost == 1, "who does nothing loses, and it is counted")
	check(game.bout.net.state == NetRollback.State.PLAY and game.rival.theirs.sim.winner == 1, "both ends saw the same")
	check(await press("TRY AGAIN") and game.station == 0 and game.mode == NdGame.Mode.FIGHT, "try again gives the same station")


func _tour() -> void:
	game.tour_rules = {"rounds": 1, "clock": 1200, "intro": 30}
	var tries: int = 0
	var reached: Array[int] = []
	while game.menu.page != "ending" and tries < 24:
		tries += 1
		await play_match(FightCpu.new(5, 20 + tries))
		if not game.showed_end:
			break
		if game.bout.sim.winner == 0 and not reached.has(game.station):
			reached.append(game.station)
			var n := game.bout.net
			print("NET DUEL: station %d won, ping %.0f, back %d times, deepest %d, waited %d" % [game.station + 1, n.ping, n.rollbacks, n.deepest, n.waits])
		if game.menu.page == "result":
			await press("NEXT" if game.bout.sim.winner == 0 else "TRY AGAIN")
	check(reached == [0, 1, 2, 3] and game.menu.page == "ending", "the bot wins at all four stations in %d matches and sees the ending" % tries)
	check(NdSave.tour_steps == game.tour_steps and NdSave.tour_steps > 0 and NdSave.tour_lost == game.tour_lost, "the best tour is kept: %s, %d lost" % [NdSave.clock(NdSave.tour_steps), NdSave.tour_lost])
	check(not NdSave.tour_done(NdSave.tour_steps + 1, NdSave.tour_lost) and not NdSave.tour_done(1, NdSave.tour_lost + 1), "a worse one does not take its place")


func _replay() -> void:
	var winner := game.bout.sim.winner
	var length := game.bout.end_step
	check(await press("WATCH THE LAST MATCH") and game.mode == NdGame.Mode.REPLAY, "the last match can be watched")
	await steps(100)
	near(game.bout.sim.step_no, 100, 6, "at its own speed")
	await key(KEY_SPACE)
	var at := game.bout.sim.step_no
	await steps(20)
	check(game.bout.sim.step_no == at, "space stops it")
	send_key(KEY_RIGHT, true)
	for i in 1200:
		await physics_frame
		if game.bout.sim.step_no >= game.bout.log.steps:
			break
	send_key(KEY_RIGHT, false)
	check(game.bout.log.steps == length and game.bout.sim.phase == "over" and game.bout.sim.winner == winner, "wound to the end it has the same winner")
	send_key(KEY_LEFT, true)
	await steps(20)
	send_key(KEY_LEFT, false)
	check(game.bout.sim.phase != "over", "and it winds back")
	await key(KEY_ESCAPE)


## The other player is a bare lobby and match over a second socket.
func _online() -> void:
	await press("PLAY ONLINE")
	check(await press("HOST A MATCH") and game.mode == NdGame.Mode.LOBBY, "hosting opens the lobby")
	var line := NetEnet.join("127.0.0.1")
	var guest := NetLobby.new(line, false, "Guest")
	var there := func() -> void:
		guest.tick()
		line.flush()
	for i in 400:
		OS.delay_msec(1)
		there.call()
		await physics_frame
		if not game.lobby.them.is_empty() and not guest.them.is_empty():
			break
	await steps(2)
	check(guest.them.get("name") == "Tester" and game.lobby.them.get("name") == "Guest", "both see each other's name")
	guest.me.ready = true
	game.lobby.extra = {"rounds": 1, "clock": 400, "intro": 20}
	check(await press("READY"), "ready")
	for i in 400:
		OS.delay_msec(1)
		there.call()
		await physics_frame
		if game.mode == NdGame.Mode.FIGHT and not guest.setup.is_empty():
			break
	check(game.kind == NdGame.Kind.ONLINE and game.bout.setup.seed == guest.setup.seed, "the match begins at both with one seed")
	var far := NetMatch.online(guest.setup, line, 1)
	var rng := RandomNumberGenerator.new()
	var last: int = 0
	send_key(KEY_U, true)
	for i in 3000:
		OS.delay_msec(1)
		last = NetBench.mash(rng, last)
		far.tick(last)
		line.flush()
		await physics_frame
		if game.showed_end and far.ended != "":
			break
	send_key(KEY_U, false)
	check(far.ended == "over" and game.bout.ended == "over" and far.sim.winner == game.bout.sim.winner and far.log.inputs[0] == game.bout.log.inputs[0], "played to the end over UDP, the same at both")
	await steps(2)
	check(await press("PLAY AGAIN") and game.mode == NdGame.Mode.LOBBY and game.played == 1, "and another one can follow")
	guest = NetLobby.new(line, false, "Guest", 1)
	guest.leave()
	for i in 100:
		OS.delay_msec(1)
		await physics_frame
		if game.lobby.trouble != "":
			break
	check(game.lobby.trouble_text().contains("left"), "when the guest goes, it is said: %s" % game.lobby.trouble_text())
	line.close()
	await key(KEY_ESCAPE)
	check(game.line == null and game.menu.page == "title", "leaving closes the line")


func _free_line() -> void:
	await press("TRY A LINE")
	game.free_line = {"ping": 200, "jitter": 40, "loss": 20, "level": 1}
	await press("START")
	await steps(300)
	check(game.bout.net.ping > 150 and game.bout.net.replayed > 5 and game.bout.sim.step_no > 270, "a line of one's own: ping %.0f, %d steps played again, %d of 300 steps gone" % [game.bout.net.ping, game.bout.net.replayed, game.bout.sim.step_no])
	await key(KEY_ESCAPE)
	await press("GIVE UP")
