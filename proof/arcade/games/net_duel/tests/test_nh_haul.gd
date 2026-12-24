extends NdBench
## The haul on one machine: its own rules, then the whole way from the title to the last mast through real keys, with the helper.


func run() -> void:
	await _strength()
	await _knocks_and_falls()
	await _wind()
	await _lightning()
	await _storm_matters()
	await _rude()
	await _same_end()
	await _whole_way()


func fresh() -> NhGame:
	var g := NhGame.new()
	g.name = "Haul"
	root.add_child(g)
	g.hosting = true
	return g


func away(g: NhGame) -> void:
	g.free()
	await frames(2)


## One alone moves an end but cannot take the load off the floor; two can.
func _strength() -> void:
	var g := fresh()
	g.set_physics_process(false)
	await frames(2)
	var low: Array[float] = [0.0, 0.0]
	for n in 2:
		g.coil.put(Vector3(0, 0.36, 0), 0.0)
		for i in 150:
			g.coil.pull(0, Vector3(-0.3, 0, -1.78), Vector3.ZERO)
			if n == 1:
				g.coil.pull(3, Vector3(0.3, 0, 1.78), Vector3.ZERO)
			await physics_frame
		low[n] = (g.coil.global_transform * Vector3(0, -0.33, 1.2)).y
	check(low[0] < 0.06 and low[1] > 0.2, "one lifts only his end (the other at %.2f m), two carry (%.2f m)" % [low[0], low[1]])
	check(absf(g.coil.global_basis.y.y) > 0.97, "carried by two it hangs level")
	check(not g.coil.pull(0, Vector3(6, 0, 6), Vector3.ZERO), "too far away the grip is torn off")
	await away(g)


func _knocks_and_falls() -> void:
	var g := fresh()
	g._enter(1, "Tester")
	await frames(3)
	g.coil.put(Vector3(0, 0.40, 1), 0.0)
	await frames(50)
	check(g.care == 100, "putting it down softly costs nothing")
	g.coil.put(Vector3(0, 1.8, 1), 0.0)
	g.coil._rest = 0
	await frames(80)
	check(g.care < 95 and g.care > 60, "a fall from 1.4 m costs %d" % (100 - g.care))
	var before: int = g.care
	g.mark = 2
	g.coil.put(Vector3(10, -3.5, 5), 0.0)
	await frames(4)
	check(g.care == before - NhGame.FALL_COST and g.coil.global_position.distance_to(NhPlace.CHECKPOINTS[2]) < 1.5, "in the sea: back at the checkpoint, %d less" % NhGame.FALL_COST)
	g.me().global_position = Vector3(30, -4, 0)
	await frames(3)
	check(g.me().global_position.distance_to(NhPlace.CHECKPOINTS[2]) < 3.0, "who falls in is back at the checkpoint too")
	g._hurt(500)
	await frames(3)
	check(g.phase == NhGame.Phase.LOST and g.care == 0 and g.why != "", "no care left: lost, and it is said why")
	g.again()
	await frames(3)
	check(g.phase == NhGame.Phase.WORK and g.care == 100 and g.mark == 0 and g.coil.global_position.distance_to(NhPlace.START) < 0.5, "again begins from the start")
	g.clock = NhGame.CLOCK - 1
	await frames(2)
	check(g.phase == NhGame.Phase.LOST, "the storm ends the work")
	await away(g)


func _wind() -> void:
	var g := fresh()
	g._enter(1, "Tester")
	await frames(2)
	var gone: Array[float] = []
	for clock: int in [0, NhPlace.GUST_EVERY - NhPlace.GUST_STEPS]:
		g.clock = clock
		g.coil.put(Vector3(15, NhPlace.HIGH + 0.36, -16), 0.0)
		g.coil.physics_material_override.friction = 0.0
		await frames(70)
		gone.append(g.coil.global_position.x - 15.0)
	check(absf(gone[0]) < 0.1 and gone[1] > 0.5, "still air leaves it, a gust pushes it %.1f m over the bridge" % gone[1])
	for i in NhPlace.BRIDGES.size():
		g.clock = NhPlace.GUST_EVERY - NhPlace.GUST_STEPS
		var middle := NhPlace.BRIDGES[i].get_center()
		g.coil.put(Vector3(middle.x, NhPlace.HIGH + 0.36, middle.z), 0.0 if i == 0 else PI / 2.0)
		await frames(70)
		check((g.coil.global_position - middle).dot(NhPlace.WINDS[i]) > 0.5, "bridge %d: the wind pushes across it" % (i + 1))
	check(NhPlace.gust(NhPlace.GUST_EVERY - NhPlace.GUST_STEPS - 1) == 1, "a warning comes before each gust")
	await away(g)


## The ring lies where the coil will be, long enough to act; the stroke hits what is in it and nothing else.
func _lightning() -> void:
	var g := fresh()
	g._enter(1, "Tester")
	await frames(2)
	g._put_back(5)
	await frames(60)
	g._next_bolt = 0
	await frames(2)
	check(g.bolt_clock - g.clock > 70 and NhGame._flat(g.bolt_at, g.coil.global_position) < 0.2, "a ring around the coil that stands still, %d steps before the stroke" % (g.bolt_clock - g.clock))
	g.me().global_position = g.bolt_at + Vector3(1.0, 0, 0)
	g.me().hold = 0
	var before: int = g.care
	await frames(NhGame.BOLT_WARN + 2)
	check(g.care <= before - NhGame.BOLT_COST and g.me().hold == -1 and g.bolt_clock < 0, "who stays is hit: %d %% less, and the hands let go" % (before - g.care))
	await frames(90)
	g._next_bolt = 0
	await frames(2)
	before = g.care
	g.coil.put(g.bolt_at + Vector3(NhPlace.RING_M + 0.3, 0.36, 0), 0.0)
	await frames(NhGame.BOLT_WARN + 2)
	check(g.care == before, "just outside of the ring nothing happens")
	for at: Vector3 in [Vector3(15, 2, -16), Vector3(7.6, 2, -26), Vector3(3.2, 2, -26)]:
		g.bolt_clock = -1
		g._next_bolt = 0
		g.coil.put(at, 0.0)
		await frames(3)
		check(g.bolt_clock < 0, "no lightning on a bridge or behind the wall between them (%s)" % at)
	await away(g)


## Two who look after the coil against two who just go on: the storm must make the difference.
func _storm_matters() -> void:
	var care: Array[float] = [0.0, 0.0]
	var time: Array[float] = [0.0, 0.0]
	for careless in 2:
		for start in 2:
			var g := fresh()
			for n in 2:
				g.add_helper()
			for id in g.brains:
				g.brains[id].careless = careless == 1
			await frames(2)
			for w in g.people():
				w.global_position.x += start * 0.5
			for i in NhGame.CLOCK + 10:
				await physics_frame
				if g.phase != NhGame.Phase.WORK:
					break
			care[careless] += (g.care if g.phase == NhGame.Phase.WON else 0) / 2.0
			time[careless] += g.clock / 120.0
			print("HAUL: %s, start %d: phase %d, %.0f s, coil %d %%" % [["careful", "careless"][careless], start, g.phase, g.clock / 60.0, g.care])
			await away(g)
	check(care[0] > 70.0 and care[1] < care[0] - 30.0, "careful people bring %.0f %% of the coil, careless ones %.0f %%" % [care[0], care[1]])
	check(time[0] > 35.0 and time[0] < NhGame.CLOCK / 60.0 * 0.6, "the way is worth a storm: %.0f s of %.0f" % [time[0], NhGame.CLOCK / 60.0])


## Nonsense from the line changes nothing.
func _rude() -> void:
	var g := fresh()
	g._enter(1, "Tester")
	await frames(2)
	var w := g.me()
	w.seq = 0
	g._buttons(5, Vector2(NAN, 1), true, 1)
	var a: bool = w.seq == 0
	g._buttons(6, Vector2(900, 0), true, 1)
	check(a, "a direction that is no number is thrown away")
	check(w.move.length() <= 1.0, "nobody walks faster than others by saying so")
	for i in 3:
		g.add_helper()
	check(g.people().size() == NhGame.MOST, "four at most")
	g.talk._pass_on(1, PackedByteArray([1, 2]))
	g.talk._voice_up(PackedByteArray([1, 2, 3]))
	check(g.walker_of(1).speaker.got == 0, "a voice packet of a wrong size is not passed on")
	await away(g)


## Two helpers who grabbed the same end at the same moment sort it out and still arrive, from any place they start at.
func _same_end() -> void:
	for start in 3:
		var g := fresh()
		g.add_helper()
		g.add_helper()
		await frames(2)
		var n: int = 0
		for w in g.people():
			w.global_position = g.coil.stand([0, 2, 2][start] + n)
			w.hold = [0, 2, 2][start] + n
			n += 1
			if start == 2:
				w.hold = -1
				w.global_position = Vector3(3 + n, 0.05, -6)
		for i in 60 * 80:
			await physics_frame
			if g.phase != NhGame.Phase.WORK:
				break
		check(g.phase == NhGame.Phase.WON, "start %d: two helpers arrive after %.0f s, coil at %d %%" % [start, g.clock / 60.0, g.care])
		await away(g)


func _whole_way() -> void:
	await open_game()
	check(await press("HAUL"), "HAUL stands on the title page")
	check(await press("WITH A HELPER"), "and can be played alone with a helper")
	var haul: NhGame = game._haul
	await steps(20)
	check(game.mode == NdGame.Mode.HAUL and haul.people().size() == 2 and haul.view.camera.current, "two people at the coil")
	await key(KEY_ESCAPE)
	var clock: int = haul.clock
	await steps(20)
	check(paused and haul.clock == clock, "Escape: alone the work really stands still")
	check(await press("GO ON"), "and goes on")
	await steps(5)
	check(not paused and haul.clock > clock, "the clock runs again")
	var brain := NhBot.new()
	var down: Dictionary[int, bool] = {}
	var best_mark: int = 0
	for i in 60 * 100:
		var w := haul.me()
		var was: int = w.grabs
		brain.think(w, haul._taken(w), haul.clock, haul.bolt_at if haul.bolt_clock >= 0 else Vector3.INF)
		var want := w.move.rotated(haul.view.yaw)
		var grab: bool = w.grabs != was
		w.grabs = was                # the helper's thought only: what counts are the keys
		w.move = Vector2.ZERO
		for k: Array in [[KEY_A, want.x < -0.25], [KEY_D, want.x > 0.25], [KEY_W, want.y < -0.25], [KEY_S, want.y > 0.25], [KEY_E, grab]]:
			if down.get(k[0], false) != k[1]:
				send_key(k[0], k[1])
				down[k[0]] = k[1]
		best_mark = maxi(best_mark, haul.mark)
		await physics_frame
		if haul.phase != NhGame.Phase.WORK:
			break
	for k: Key in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_E]:
		send_key(k, false)
	await steps(5)
	print("HAUL: %.1f s, coil at %d %%, checkpoint %d" % [haul.clock / 60.0, haul.care, best_mark])
	check(haul.phase == NhGame.Phase.WON and best_mark == NhPlace.CHECKPOINTS.size() - 1, "the coil sits in the last mast, brought there with real keys")
	check(NdSave.haul_steps == haul.clock and NdSave.haul_care == haul.care, "the best result is kept")
	check(await press("AGAIN") and haul.phase == NhGame.Phase.WORK and haul.clock < 30, "once more from the end card")
	await key(KEY_ESCAPE)
	check(await press("LEAVE"), "leave from the pause")
	await steps(10)
	check(not paused and game.mode == NdGame.Mode.MENU and game.stage.is_inside_tree() and game.stage.camera.current, "the title is there again")
	await close_game()
