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
		for by: String in ["blow", "throw"]:
			_beaten(kind, by, body)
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


## Who is knocked out falls once and stays down: the head only goes down, and nothing jumps when the back meets the floor.
func _beaten(kind: String, by: String, body: Node3D) -> void:
	var ids := FightData.ids(kind)
	var sim := bout(kind, ids[0], ids[1], 700)
	var loser: FightBody = sim.fighters[1]
	loser.hp = 1
	if by == "blow":
		hold(sim, 5, FightInput.LP, 2, 6)                 # who walks forward does not guard
		hold(sim, 5, 0, 12, 6)
	else:
		do_move(sim, sim.fighters[0].data.moves.filter(func(m: FightMove) -> bool: return m.kind == FightMove.Kind.THROW)[0])
	var low: float = 9.0
	var rise: float = 0.0
	var jerk: float = 0.0
	var last: float = -1.0
	var lay: int = 0
	for i in 300:
		sim.step(0, 0)
		if sim.round > 1:
			break
		if loser.pause > 0 or loser.state != S.DOWN and loser.state != S.LAUNCHED:
			last = -1.0
			continue
		var view: Dictionary = loser.view()
		body.call("snap", view.clip, view.phase, view.t / 1000.0)
		var head: float = (body.call("joint", "head") as Vector3).y + loser.y / 1000.0
		if last >= 0.0 and loser.vy <= 0:       # from the top of the flight on
			jerk = maxf(jerk, absf(head - last))
		if loser.state == S.DOWN:
			lay += 1
		if loser.vy <= 0:
			low = minf(low, head)
			rise = maxf(rise, head - low)
		last = head
	check(sim.wins[0] == 1 and lay > 60, "%s: knocked out by a %s (%d steps on the floor)" % [kind, by, lay])
	check(rise < 0.2, "%s: after a %s the beaten one stays down (head rises %.2f m)" % [kind, by, rise])
	check(jerk < 0.3, "%s: after a %s he falls without a jump in the picture (%.2f m in a step)" % [kind, by, jerk])
