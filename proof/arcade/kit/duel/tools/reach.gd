extends SceneTree
## Does a blow hit where it is seen to hit? For each person and each blow: how far the drawn blade reaches while it strikes, and how far the rules let it count.
##   godot --headless --fixed-fps 60 -s kit/duel/tools/reach.gd      seen, counts, difference in mm
func _initialize() -> void:
	if not TduBook.open_by_words():
		return quit(1)
	_go.call_deferred()


func _go() -> void:
	for who in TduBook.ORDER:
		var s := TduStage.of({"left": who, "right": TduBook.ORDER[0], "stage": TduBook.STAGES.keys()[0], "number": 1})
		root.add_child(s)
		s.control = [func() -> int: return 0, func() -> int: return 0]
		while s.sim.phase_id != FightSim.FIGHT:
			await physics_frame
		for id: String in TduBook.BOXES:
			var steps: Array = await seen(s, id)
			print("%-12s %-10s counts %5d  seen %5d  step by step %s" % [who, id, s.sim.fighters[0].data.get_move(id).far, steps.max(), steps])
		s.queue_free()
		await physics_frame
	quit()


## The farthest place of the blade, in mm from his middle, in the steps in which the blow counts.
static func seen(s: TduStage, id: String) -> Array:
	var b := s.sim.fighters[0]
	var f := s.fighters[0]
	b.x = -5000
	s.sim.fighters[1].x = 5000
	b.y = 700 if id.begins_with("air") else 0
	b.vy = 0
	FightAct.start(s.sim, b, s.sim.fighters[0].data.get_move(id).index, true)
	var m := b.move()
	b.t = 0
	var out := []
	while b.state == FightBody.State.ATTACK and b.t < m.startup + m.active:
		await s.get_tree().physics_frame
		if b.t >= m.startup and b.state == FightBody.State.ATTACK:
			out.append(far_of(f))
	for i in 60:
		await s.get_tree().physics_frame
	return out


## Point or butt of the weapon or the hand, whichever is farthest before him.
static func far_of(f: TduFighter) -> int:
	var ends: Array = [f.tip(), f.hand()[0]]
	if f.skin_.fig.id.has("weapon") and f.skin_.fig.marks.has("blade"):
		ends.append(f.position + (f.skin_._blade_of(f.skin_.body.solve)[0] as Vector2))
	return ends.reduce(func(most: int, p: Vector2) -> int: return maxi(most, roundi((p.x - f.position.x) * f.facing / TduBook.PX)), 0)
