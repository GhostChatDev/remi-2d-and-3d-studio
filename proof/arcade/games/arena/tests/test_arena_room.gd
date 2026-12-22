extends TestKit
## Bodies do not go through each other: every way to strike at the nearest distance the rules allow, hit and guarded,
## while the picture is measured joint by joint.

const DEEPEST: float = 0.14           ## metres two trunks or heads may overlap ...
const SETTLED: int = 6                ## ... after this many steps from a contact

var fight: ArnFight


func run() -> void:
	for pair: Array in [["tove", "idris"], ["idris", "nima"], ["nima", "orso"], ["orso", "tove"]]:
		await _pair(pair[0], pair[1])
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
			fight.jump_to(start)
			fight.sim.fighters[0].x = -350
			fight.sim.fighters[1].x = 350
			fight.sim.fighters[0].meter = 1000
			fight.sim.rules.neutral_guard = guard
			for i in 6:
				fight.tick(0, 0)
				fight.display()
			FightAct.start(fight.sim, fight.sim.fighters[0], m.index, true)
			fight.sim.flash = 0
			var since: int = -1
			var deep: float = 0.0
			for i in mini(m.startup + m.active + m.recovery + 14, 80):
				fight.tick(0, 0)
				fight.display()
				if since >= 0:
					since += 1
				for e in fight.sim.events:
					if e.id in ["hit", "block"]:
						since = 0
				if since < 0 or since >= SETTLED:
					deep = maxf(deep, _overlap())
			count += 1
			worst = maxf(worst, deep)
			if deep > DEEPEST:
				bad.append("%s%s %.2f" % [m.id, " guarded" if guard else "", deep])
			if fight.room.gap > ArnRoom.MOST + 0.001:
				far.append(m.id)
	check(count > 40 and bad.is_empty(), "%s at the skin of %s, %d blows: trunks and heads never deeper than %.2f m in each other %s" % [a, b, count, worst, str(bad)])
	check(far.is_empty(), "and the picture never leaves the rules by more than %.2f m" % ArnRoom.MOST)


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
