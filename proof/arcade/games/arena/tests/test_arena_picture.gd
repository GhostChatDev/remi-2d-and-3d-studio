extends TestKit
## The picture follows the rules: both fighters stay in sight, sparks hang in the hit pause, time crawls at the right moments.

var fight: ArnFight
var heard: Array[Dictionary] = []


func begin(a: String, b: String, stage: String = "garden", calm: bool = false) -> void:
	if fight != null:
		fight.queue_free()
		await process_frame
	var ids: Array[String] = [a, b]
	fight = ArnFight.make(ids, [0, 0], ArnStage.make(stage), 5, 1, 60, calm)
	fight.short = true
	root.add_child(fight)
	heard.clear()
	fight.said.connect(func(e: Dictionary) -> void: heard.append(e))
	fight.tick(0, 0)
	fight.display()


func near_by() -> void:
	fight.sim.fighters[0].x = -450
	fight.sim.fighters[1].x = 450
	fight.camera.reset(fight.sim)
	fight.sim.rules.neutral_guard = false              # who only stands gets hit


func run() -> void:
	ArnSave.load_all()
	await _both_in_sight()
	await _pause_and_sparks()
	await _strength()
	await _last_blow()
	await _all_of_the_fallen()
	await _aura()
	await _close_call()
	await _super()
	await _limbs()
	await _throw()


## A whole match of two strong computer players: heads and feet of both are in the picture, and it never jumps.
func _both_in_sight() -> void:
	for pair: Array in [["idris", "nima", 1], ["orso", "tove", 4]]:
		await begin(pair[0], pair[1])
		var cpus: Array[FightCpu] = [FightCpu.new(5, pair[2]), FightCpu.new(5, pair[2] + 50)]
		var shown: int = 0
		var lost: int = 0
		var most_turn: float = 0.0
		var turned: float = 0.0
		var angle: float = fight.camera.angle
		for i in 3000:
			fight.tick(cpus[0].think(fight.sim, 0), cpus[1].think(fight.sim, 1))
			fight.display()
			if fight.sim.phase_id != FightSim.FIGHT or fight.camera.shot != ArnCamera.Shot.FIGHT:
				angle = fight.camera.angle
				if fight.sim.phase_id == FightSim.OVER:
					break
				continue
			var now: float = absf(angle_difference(angle, fight.camera.angle))
			most_turn = maxf(most_turn, now)
			turned += now
			angle = fight.camera.angle
			for a in fight.actors:
				shown += 1
				var h: Vector3 = a.body.joint("head")
				if not fight.camera.sees(h) or not fight.camera.sees(a.body.joint("hips"), 0.02):
					lost += 1
					if lost % 40 == 1:
						print("  lost: ", fight.sim.fighters[a.who].state_name(), " ", h, " in the picture at ", fight.camera.unproject_position(h) / fight.get_viewport().get_visible_rect().size)
		check(shown > 1500 and lost * 100 <= shown, "%s against %s: both seen in %d of %d looks" % [pair[0], pair[1], shown - lost, shown])
		check(turned > 0.5 and most_turn < 0.12, "the camera turned %.1f radians in all, never more than %.3f in a step" % [turned, most_turn])


func _pause_and_sparks() -> void:
	await begin("tove", "idris")
	near_by()
	for i in 3:
		fight.tick(FightInput.RP, 0)
	var place: Vector3 = Vector3.ZERO
	var held: bool = false
	for i in 40:
		fight.tick(0, 0)
		if not heard.is_empty() and heard[-1].id == "hit":
			held = true
			break
	check(held and fight.sim.fighters[0].pause > 0 and fight.fx.bits.size() > 8, "a hit freezes both and throws %d sparks" % fight.fx.bits.size())
	var b: ArnFx.Bit = fight.fx.bits.filter(func(x: ArnFx.Bit) -> bool: return x.shape == ArnFx.SPARK)[0]
	place = b.at
	fight.tick(0, 0)
	var slow_way: float = place.distance_to(b.at)
	while fight.sim.fighters[0].pause > 0:
		fight.tick(0, 0)
	place = b.at
	fight.tick(0, 0)
	check(slow_way > 0.0 and slow_way < place.distance_to(b.at) * 0.6, "sparks hang in the pause and then fly: %.3f and %.3f m" % [slow_way, place.distance_to(b.at)])
	check(fight.fx.shades.is_empty() or fight.actors[1].shades().size() >= 1, "and there is a shadow under the feet")
	check(fight.ghost[1] > fight.sim.fighters[1].hp, "the late part of the bar still shows the health that is gone")


func _strength() -> void:
	var sizes: Array[float] = []
	var counts: Array[int] = []
	for row: Array in [[1, false], [2, false], [3, false], [4, false], [2, true]]:
		var fx := ArnFx.new()
		fx.hit(Vector3.ZERO, Vector3.RIGHT, row[0], Color.WHITE, row[1], false)
		counts.append(fx.bits.size())
		var ring: bool = fx.bits.any(func(b: ArnFx.Bit) -> bool: return b.shape in [ArnFx.THIN, ArnFx.RING])
		check(ring == (row[0] >= 3), "a blow of strength %d has %s ring" % [row[0], "a" if row[0] >= 3 else "no"])
		var most: float = 0.0
		for b in fx.bits:
			most = maxf(most, maxf(b.from, b.to) * b.long)
		sizes.append(most)
		fx.free()
	check(sizes[0] < sizes[1] and sizes[1] < sizes[2] and sizes[2] < sizes[3] and counts[0] < counts[3], "stronger blows make more: sizes %s, pieces %s" % [str(sizes), str(counts)])
	check(sizes[4] > sizes[1] * 1.3 and counts[4] > counts[1], "a counter hit is bigger than the same hit")
	var fx := ArnFx.new()
	fx.block(Vector3.ZERO, Vector3.RIGHT, 2, false)
	check(fx.bits.any(func(b: ArnFx.Bit) -> bool: return b.shape == ArnFx.PLATE) and not fx.bits.any(func(b: ArnFx.Bit) -> bool: return b.shape == ArnFx.CORE), "a guarded blow has its own shape")
	fx.clear()
	fx.calm = true
	fx.hit(Vector3.ZERO, Vector3.RIGHT, 3, Color.WHITE, false, false)
	check(fx.bits.size() < counts[2] * 0.7, "less motion: %d pieces and not %d" % [fx.bits.size(), counts[2]])
	fx.free()


func _last_blow() -> void:
	await begin("tove", "idris", "foundry")
	near_by()
	fight.sim.fighters[1].hp = 1
	for i in 40:
		fight.tick(FightInput.LP if i < 3 else 0, 0)
		if fight.sim.phase_id == FightSim.KO:
			break
	check(fight.pace < 0.3 and fight.camera.shot == ArnCamera.Shot.LAST, "the last blow slows time to %.2f and has its own shot" % fight.pace)
	var before: int = fight.sim.step_no
	for i in 30:
		fight.tick(0, 0)
		fight.display()
	check(fight.sim.step_no - before < 10, "30 steps on the screen are %d of the rules" % (fight.sim.step_no - before))
	for i in 400:
		fight.tick(0, 0)
		fight.display()
	check(fight.pace == 1.0 and fight.sim.phase_id == FightSim.OVER and fight.camera.shot == ArnCamera.Shot.WIN, "then the winner is shown and it is over")


## Slow and low, the shot of the last blow still has to show the whole of both, until the winner gets his own.
func _all_of_the_fallen() -> void:
	for row: Array in [["tove", "nima", "crane"], ["idris", "orso", "jab"], ["orso", "idris", "grapple_l"]]:
		await begin(row[0], row[1], "foundry")
		near_by()
		if row[2] == "grapple_l":
			fight.sim.fighters[0].x = -300
			fight.sim.fighters[1].x = 300
		fight.sim.fighters[1].hp = 1
		var m: FightMove = fight.sim.fighters[0].data.get_move(row[2])
		check(m != null, "%s has %s" % [row[0], row[2]])
		FightAct.start(fight.sim, fight.sim.fighters[0], m.index, true)
		var looks: int = 0
		var out: Array[String] = []
		var nearest: float = 9.0
		var alone: int = 0
		for i in 330:
			fight.tick(0, 0)
			fight.display()
			if fight.camera.shot == ArnCamera.Shot.WIN:
				nearest = minf(nearest, fight.camera.global_position.distance_to(fight.actors[0].body.joint("chest")))
				alone += int(not fight.camera.sees(fight.actors[0].body.joint("chest")))
			if fight.camera.shot != ArnCamera.Shot.LAST:
				continue
			looks += 1
			if looks < 10:                             # it is still coming from the shot before
				continue
			for a in fight.actors:
				for joint: String in ["head", "hips", "foot_l", "foot_r"]:
					if not fight.camera.sees(a.body.joint(joint), 0.02):
						out.append("%d %s %s" % [looks, fight.sim.fighters[a.who].state_name(), joint])
		check(looks > 60 and out.is_empty(), "%s, last blow with %s: both from head to foot in %d looks %s" % [row[0], row[2], looks, str(out.slice(0, 6))])
		check(nearest > 1.5 and nearest < 4.0 and alone == 0, "and then it goes round the winner, not through (%.2f m), and never loses him (%d)" % [nearest, alone])


## The light of the lantern lies along the outline of the body, and only while it burns.
func _aura() -> void:
	await begin("tove", "idris")
	var a: ArnActor = fight.actors[0]
	check(a.body.material.next_pass == null, "no fire on the body without the lantern")
	fight.sim.fighters[0].glow = 60
	for i in 30:
		fight.tick(0, 0)
		fight.display()
	var fire: ShaderMaterial = a.body.material.next_pass
	check(fire != null and fire.get_shader_parameter("strength") > 0.9 and a._aura.visible, "a burning lantern puts fire along the outline")
	check(fight.actors[1].body.material.next_pass == null, "of the one who lit it")
	for i in 70:
		fight.tick(0, 0)
		fight.display()
	check(a.body.material.next_pass == null, "and it goes out")


func _close_call() -> void:
	await begin("tove", "idris")
	near_by()
	fight.sim.fighters[0].hp = 5
	fight.sim.fighters[1].hp = 5
	fight.tick(FightInput.RP, FightInput.LK)
	var slowest: float = 1.0
	for i in 20:
		fight.tick(0, 0)
		slowest = minf(slowest, fight.pace)
	check(fight.close_calls == 1 and slowest < 0.3, "two blows that could both end it: time crawls to %.2f" % slowest)
	await begin("tove", "idris")
	near_by()
	fight.tick(FightInput.RP, FightInput.LK)
	for i in 20:
		fight.tick(0, 0)
	check(fight.close_calls == 0, "with full health it does not")


func _super() -> void:
	await begin("nima", "orso", "temple")
	near_by()
	fight.sim.fighters[0].meter = 1000
	var seen: bool = false
	var hidden: bool = false
	for i in 60:
		fight.tick(FightInput.AUX2 if i < 3 else 0, 0)
		fight.display()
		if fight.sim.flash > 0:
			seen = seen or fight.camera.shot == ArnCamera.Shot.SUPER
			hidden = hidden or not fight.actors[1].visible
	check(seen and hidden, "a super has its own shot with nobody in the way")
	check(fight.camera.shot != ArnCamera.Shot.SUPER and fight.actors[1].visible, "and gives the picture back")


func _limbs() -> void:
	await begin("idris", "tove")
	var lit: Dictionary = {}
	var early: bool = false
	fight.tick(FightInput.RK, 0)
	for i in 50:
		fight.tick(0, 0)
		fight.display()
		var b: FightBody = fight.sim.fighters[0]
		for id: String in fight.actors[0]._trails:
			if fight.actors[0]._trails[id].lit:
				lit[id] = true
				early = early or b.state != FightBody.State.ATTACK or b.t < b.move().startup * 0.4
	check(lit.size() == 1 and lit.keys()[0].begins_with("foot") and not early, "a kick draws its ribbon with that foot only, in the fast part: %s" % str(lit.keys()))


## Held over the head, thrown down: the held one stays in the picture and near the hands, and lies where the rules say.
func _throw() -> void:
	await begin("orso", "nima", "foundry")
	near_by()
	fight.sim.fighters[0].x = -300
	fight.sim.fighters[1].x = 300
	var top: float = 0.0
	var out: int = 0
	var apart: float = 0.0
	for i in 130:
		fight.tick(FightInput.LP | FightInput.LK if i < 3 else 0, 0)
		fight.display()
		if fight.sim.fighters[1].state == FightBody.State.HELD:
			var hips: Vector3 = fight.actors[1].body.joint("hips")
			top = maxf(top, hips.y)
			apart = maxf(apart, hips.distance_to((fight.actors[0].body.joint("hand_l") + fight.actors[0].body.joint("hand_r")) * 0.5))
			out += int(not fight.camera.sees(hips))
	check(heard.any(func(e: Dictionary) -> bool: return e.id == "throw") and top > 1.7 and out == 0, "a throw lifts the other one to %.2f m and the camera sees it" % top)
	check(apart < 0.95, "the hands hold it, never more than %.2f m away" % apart)
	var b: FightBody = fight.sim.fighters[1]
	check(b.state == FightBody.State.DOWN and Vector2(fight.actors[1].body.position.x - b.x / 1000.0, fight.actors[1].body.position.z - b.z / 1000.0).length() < 0.05, "then it lies where the rules have it")
