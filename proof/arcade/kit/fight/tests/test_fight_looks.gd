extends FightBench
## Rules and picture say the same: with the bodies of kit/rig, blows end about where the boxes end, low moves look low,
## and a fight shown step by step never makes a body jump. Without that kit there is nothing to look at, and it says so.

const CLIPS: String = "res://kit/rig/rig_clips.gd"
const BODY: String = "res://kit/rig/rig_body3.gd"
const LOOKS: String = "res://kit/rig/rig_looks.gd"
const SHORT: int = 200       # mm a box may end after the hand or foot: a body is about this thick
const LONG: int = 280        # mm a hand or foot may go farther than the box


func run() -> void:
	if not ResourceLoader.exists(BODY):
		check(not ResourceLoader.exists(CLIPS), "NOT CHECKED: the body kit is not in this project")
		return
	var clips: Object = load(CLIPS)
	var body: Node3D = load(BODY).call("build", load(LOOKS).get("ALL").values()[0])
	root.add_child(body)
	for clip in FightCheck.CLIPS + FightCheck.STUNS + FightCheck.LOOPS:
		if not clips.call("has", clip):
			check(false, "the body has no clip %s" % clip)
	for kind: String in ["arena_3d", "classic_2d"]:
		for id in FightData.ids(kind):
			_moves(FightData.load_id(id), clips, body)
			_smooth(id, kind, body)
	for kind: String in ["arena_3d", "classic_2d"]:
		_stays_down(kind, body)
	for clip: String in FightBody.STRIDES:
		check(absi(roundi(absf(clips.call("stride", clip)) * 1000) - int(FightBody.STRIDES[clip])) <= 1, "%s: the stride is the one of the body" % clip)


func _moves(c: FightData, clips: Object, body: Node3D) -> void:
	var far: Array[String] = []
	var high: Array[String] = []
	for m in c.moves:
		if m.low_body:
			for phase: String in ["startup", "active", "recovery"]:
				for i in range(5 if phase == "startup" else 0, 5 if phase == "recovery" else 11):   # on its way down and up again it may be higher
					body.call("snap", m.clip, phase, i / 10.0)
					if body.call("joint", "head").y > 1.42 and not high.has(m.id):
						high.append(m.id)
		if m.shot_speed > 0 or m.kind == FightMove.Kind.SUPER or m.safe_to > 0 and m.rise_to > 0:
			continue
		var over: int = m.far - roundi(float(clips.call("reach", m.clip)) * 1000)
		if over > SHORT or over < -LONG - (90 if m.level == FightMove.Level.THROW else 0):
			far.append("%s %+d" % [m.id, over])
		var strike: int = roundi(clips.call("strike_point", m.clip).y * 1000)
		if m.from != FightMove.From.AIR and (strike < m.low_y - 100 or strike > m.high_y + 250):
			far.append("%s at %d mm" % [m.id, strike])
	check(far.is_empty(), "%s: hands and feet reach where the boxes are %s" % [c.id, str(far)])
	check(high.is_empty(), "%s: crouching moves look low %s" % [c.id, str(high)])


## Two computers fight; the body follows the view. The farthest way the head or the hips go in one step by the fighter's own
## doing. Being knocked off the feet may tear a body away.
func _smooth(id: String, kind: String, body: Node3D) -> void:
	var sim := FightSim.new(FightRules.of_kind(kind), FightData.load_id(id), FightData.load_id(FightData.ids(kind)[0]), 3)
	var cpu: Array[FightCpu] = [FightCpu.new(4, 1), FightCpu.new(4, 2)]
	var last: Dictionary = {}
	var before: String = ""
	var worst: float = 0.0
	var where: String = ""
	body.call("snap", "guard_idle", "loop", 0.0)
	for i in 6000:
		sim.step(cpu[0].think(sim, 0), cpu[1].think(sim, 1))
		var me: FightBody = sim.fighters[0]
		if me.pause > 0 or sim.flash > 0:
			continue
		var view: Dictionary = me.view()
		body.call("pose", view.clip, view.phase, view.t / 1000.0)
		var now: String = "%s %s %d" % [view.clip, view.phase, view.t]
		for joint: String in ["head", "hips"]:
			var at: Vector3 = body.call("joint", joint)
			if last.has(joint) and at.distance_to(last[joint]) > worst and me.state != S.LAUNCHED and me.state != S.HELD and me.state != S.CRUMPLE and me.state != S.SPLAT:
				worst = at.distance_to(last[joint])
				where = "%s, %s to %s" % [joint, before, now]
			last[joint] = at
		before = now
	check(worst < 0.45, "%s: no jerk of the body in a whole fight: %.2f m at the most (%s)" % [id, worst, where])


## Who is knocked out falls once and lies there: after touching the floor the head never comes up again.
func _stays_down(kind: String, body: Node3D) -> void:
	var outs: int = 0
	var by_throw: int = 0
	var up: float = 0.0
	var end: float = 0.0
	var ids := FightData.ids(kind)
	for fight in 8:
		var sim := FightSim.new(FightRules.of_kind(kind), FightData.load_id(ids[fight % 2]), FightData.load_id(ids[1 - fight % 2]), fight)
		var cpu: Array[FightCpu] = [FightCpu.new(1, fight), FightCpu.new(5, fight + 40)]
		var me: FightBody = sim.fighters[0]
		if fight % 4 == 3:           # the last blow is a throw
			me.hp = 1
			sim.fighters[1].x = me.x + 600
		var low: float = 9.0
		var held: bool = false
		var on_floor: int = 0
		for i in 9000:
			if fight % 4 == 3:
				sim.step(0, FightInput.LP | FightInput.LK if i % 30 == 29 else 0)
			else:
				sim.step(cpu[0].think(sim, 0), cpu[1].think(sim, 1))
			held = held or me.state == S.HELD
			var view: Dictionary = me.view()
			body.call("pose", view.clip, view.phase, view.t / 1000.0)
			if me.hp > 0 or me.state != S.DOWN:
				continue
			var head: float = body.call("joint", "head").y
			low = minf(low, head)
			up = maxf(up, head - low)
			on_floor += 1
			if on_floor == 40:
				end = maxf(end, head)
				outs += 1
				by_throw += int(held and fight % 4 == 3)
				break
			if sim.phase == "over":
				break
	check(outs >= 6 and by_throw >= 1, "%s: %d knock-outs looked at, %d by a throw" % [kind, outs, by_throw])
	check(up < 0.12 and end < 0.5, "%s: who is out falls once and stays down (the head comes up %.2f m, ends at %.2f m)" % [kind, up, end])
