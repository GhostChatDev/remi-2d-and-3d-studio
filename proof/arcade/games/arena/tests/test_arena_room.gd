extends TestKit
## Bodies do not go through each other: every way to strike at the nearest distance the rules allow, hit and guarded,
## while the picture is measured joint by joint.

const DEEPEST: float = 0.04           ## metres two trunks or heads may overlap, at the contact too
const TOUCH: float = 0.16             ## metres between a fist or foot and the nearest skin at the contact, the best of the first 5 steps
const FACE: float = 0.03              ## metres the shin of a flying body may dip into the head of the one who struck

var fight: ArnFight


func run() -> void:
	for pair: Array in [["tove", "idris"], ["idris", "nima"], ["nima", "orso"], ["orso", "tove"]]:
		await _pair(pair[0], pair[1])
	await _apart()
	await _kick_seen()
	await _walls()
	await _folds()


func _begin(a: String, b: String) -> void:
	if fight != null:
		fight.queue_free()
		await process_frame
	var ids: Array[String] = [a, b]
	fight = ArnFight.make(ids, [0, 0], ArnStage.make("foundry"), 5, 9, 0, true)
	fight.short = true
	fight.demo = true
	root.add_child(fight)
	fight.tick(0, 0)


## How deep the trunks and heads are in each other, metres.
func _overlap() -> float:
	var out: float = 0.0
	for i: String in ["head", "chest", "hips"]:
		for j: String in ["head", "chest", "hips"]:
			out = maxf(out, ArnRoom.BALLS[i] + ArnRoom.BALLS[j] - fight.actors[0].body.joint(i).distance_to(fight.actors[1].body.joint(j)))
	return out


static func _from(p: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)) - r


## Metres from the limb of the first one to the skin of the second.
func _to_skin() -> float:
	var p: Vector3 = fight.actors[0].body.joint(fight.actors[0].striker())
	var o: RigBody3 = fight.actors[1].body
	var out: float = p.distance_to(o.joint("head")) - 0.115
	out = minf(out, _from(p, o.joint("chest"), o.joint("hips"), 0.15))
	out = minf(out, _from(p, o.joint("shoulder_l"), o.joint("shoulder_r"), 0.08))
	for s: String in ["_l", "_r"]:
		for q: Array in [["shoulder" + s, "elbow" + s, 0.05], ["elbow" + s, "hand" + s, 0.045], ["hips", "knee" + s, 0.08], ["knee" + s, "foot" + s, 0.055]]:
			out = minf(out, _from(p, o.joint(q[0]), o.joint(q[1]), q[2]))
	return out - 0.05


## How deep a shin of the second one is in the head of the first.
func _shin_in_face() -> float:
	var o: RigBody3 = fight.actors[1].body
	var head: Vector3 = fight.actors[0].body.joint("head")
	return -minf(_from(head, o.joint("knee_l"), o.joint("foot_l"), 0.17), _from(head, o.joint("knee_r"), o.joint("foot_r"), 0.17))


## Every blow from an ordinary distance and from a long one: what the rules call a hit is seen to touch, and nobody flies through a face.
func _apart() -> void:
	for pair: Array in [["tove", "idris"], ["idris", "nima"], ["nima", "orso"], ["orso", "tove"]]:
		await _begin(pair[0], pair[1])
		var start: PackedInt64Array = fight.sim.save()
		for half: int in [440, 560]:
			var short: Array[String] = []
			var face: Array[String] = []
			var count: int = 0
			var sum: float = 0.0
			for m in fight.sim.fighters[0].data.moves:
				if m.level == FightMove.Level.THROW or m.shot_speed > 0 or RigClips.striker(m.clip) == "" or m.from != 0 and not m.from & (FightMove.From.STAND | FightMove.From.CROUCH):
					continue
				_strike(start, m, half, false)
				var since: int = -1
				var best: float = 9.0
				var deep: float = 0.0
				for i in 90:
					fight.tick(0, 0)
					fight.display()
					since += int(since >= 0)
					for e in fight.sim.events:
						if since < 0 and e.id in ["hit", "counter"]:
							since = 0
					if since >= 0 and since < 5:
						best = minf(best, _to_skin())
					if since >= 0:
						deep = maxf(deep, _shin_in_face())
				if since < 0:
					continue
				count += 1
				sum += maxf(best, 0.0)
				if best > TOUCH:
					short.append("%s %.2f" % [m.id, best])
				if deep > FACE:
					face.append("%s %.2f" % [m.id, deep])
			check(count > 25 and short.is_empty(), "%s from %d mm: %d blows that hit are seen to touch, %.0f mm short on average %s" % [pair[0], half * 2, count, 1000.0 * sum / count, str(short)])
			check(face.is_empty(), "and no leg of the one who flies goes through the face of %s %s" % [pair[0], str(face)])


func _strike(start: PackedInt64Array, m: FightMove, half: int, guard: bool) -> void:
	fight.jump_to(start)
	fight.sim.fighters[0].x = -half
	fight.sim.fighters[1].x = half
	fight.sim.fighters[0].meter = 1000
	fight.sim.rules.neutral_guard = guard
	for i in 6:
		fight.tick(0, 0)
		fight.display()
	FightAct.start(fight.sim, fight.sim.fighters[0], m.index, true)
	fight.sim.flash = 0


## A kick from near is not lost behind the long coat: at the contact the leg is stretched out, not folded up under the cloth.
func _kick_seen() -> void:
	await _begin("idris", "nima")
	var start: PackedInt64Array = fight.sim.save()
	for id: String in ["jab_mid", "side_kick", "crown"]:
		_strike(start, fight.sim.fighters[0].data.get_move(id), 440, false)
		for i in 60:
			fight.tick(0, 0)
			fight.display()
			if fight.sim.fighters[0].pause == 4:
				break
		var body: RigBody3 = fight.actors[0].body
		var limb: String = fight.actors[0].striker().right(2)
		var ahead := Vector3(fight.sim.fighters[0].face_x, 0, fight.sim.fighters[0].face_z) / 1000.0
		var foot: float = (body.joint("foot" + limb) - body.joint("hips")).dot(ahead)
		check(foot > 0.58, "%s: the foot is %.2f m ahead of the hips" % [id, foot])


func _pair(a: String, b: String) -> void:
	await _begin(a, b)
	var start: PackedInt64Array = fight.sim.save()
	var bad: Array[String] = []
	var far: Array[String] = []
	var worst: float = 0.0
	var count: int = 0
	for m in fight.sim.fighters[0].data.moves:
		if m.level == FightMove.Level.THROW or m.from != 0 and not m.from & (FightMove.From.STAND | FightMove.From.CROUCH):
			continue
		for guard: bool in [false, true]:
			_strike(start, m, 350, guard)
			var deep: float = 0.0
			for i in mini(m.startup + m.active + m.recovery + 14, 80):
				fight.tick(0, 0)
				fight.display()
				deep = maxf(deep, _overlap())
			count += 1
			worst = maxf(worst, deep)
			if deep > DEEPEST:
				bad.append("%s%s %.2f" % [m.id, " guarded" if guard else "", deep])
			if fight.room.gap > ArnRoom.MOST_AIR + 0.001:
				far.append(m.id)
	check(count > 40 and bad.is_empty(), "%s at the skin of %s, %d blows: trunks and heads never deeper than %.2f m in each other %s" % [a, b, count, worst, str(bad)])
	check(far.is_empty(), "and the picture never leaves the rules by more than %.2f m" % ArnRoom.MOST_AIR)


## With the back to the wall nobody is pushed through it.
func _walls() -> void:
	await _begin("orso", "tove")
	var half: int = fight.sim.rules.half_x
	fight.sim.fighters[1].x = half
	fight.sim.fighters[0].x = half - 700
	fight.sim.rules.neutral_guard = false
	FightAct.start(fight.sim, fight.sim.fighters[0], fight.sim.fighters[0].data.get_move("drive_knee").index, true)
	var out: float = 0.0
	for i in 60:
		fight.tick(0, 0)
		fight.display()
		out = maxf(out, fight.actors[1].body.position.x - half / 1000.0)
	check(out < 0.06, "at the wall the one in front makes the room, %.2f m over the edge" % out)
	fight.sim.fighters[0].x = half - 2200
	for i in 120:
		fight.tick(0, 0)
		fight.display()
	check(fight.room.gap < 0.12, "and once there is room, both stand where the rules have them (%.2f m)" % fight.room.gap)


## A blow that meets a body in the air folds it: the same step of the flight looks different, and half a second later it no longer does.
func _folds() -> void:
	await _begin("idris", "tove")
	var b: FightBody = fight.sim.fighters[1]
	b.state = FightBody.State.LAUNCHED
	b.y = 1300
	b.vy = 0
	var actor: ArnActor = fight.actors[1]
	actor.reset(b)
	var feet := func() -> Vector3:
		actor.read(b)
		actor.display(1.0, false)
		return actor.body.joint("foot_r") - actor.body.joint("head")
	for i in 20:
		feet.call()
	var calm: Vector3 = feet.call()
	actor.jolt(0.8)
	var most: float = 0.0
	for i in 5:
		most = maxf(most, calm.distance_to(feet.call()))
	check(most > 0.12, "a blow in the air folds the body by %.2f m" % most)
	for i in 60:
		feet.call()
	actor._side = -actor._side
	for i in 30:
		feet.call()
	check(calm.distance_to(feet.call()) < 0.03, "and it goes limp again (%.2f m)" % calm.distance_to(feet.call()))
