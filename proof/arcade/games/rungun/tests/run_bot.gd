class_name RunBot
extends RefCounted
## Plays the game with real buttons (Input.action_press on the actions of RunPad): sees the same world as a player,
## runs right, aims at the nearest foe, jumps over gaps, shots and waves, ducks under bridges, throws bombs at the big ones.

var who: int = 0
var held: Dictionary = {}
var stuck: int = 0
var last_x: float = 0.0
var steps: int = 0
var jump_wait: int = 0


func _init(number: int = 0) -> void:
	who = number


func press(id: String, on: bool) -> void:
	if held.get(id, false) == on:
		return
	held[id] = on
	if on:
		Input.action_press(RunPad.name_of(who, id))
	else:
		Input.action_release(RunPad.name_of(who, id))


func let_go() -> void:
	for id: String in held:
		press(id, false)


## One step. Call it before each physics frame.
func step(stage: RunStage) -> void:
	steps += 1
	jump_wait = maxi(jump_wait - 1, 0)
	if stage == null or who >= stage.heroes.size():
		return
	var h := stage.heroes[who]
	if h.st == "dead":
		let_go()
		return
	var view := ActWorld.view()
	var foe := _nearest(h, view)
	var way := 1
	var up := 0
	var jump := false
	var gate_shut := stage.gate_on
	if foe != Vector2.INF:
		var d := foe - (h.position - Vector2(0, 22))
		var a := absf(d.y) / maxf(absf(d.x), 1.0)
		if a > 0.4 and d.y < -14:
			up = -1
		elif a > 0.5 and d.y > 20 and not h.on_floor:
			up = 1
		if gate_shut:
			var far := 96.0 if stage.boss == null else 74.0
			way = signi(int(d.x)) if absf(d.x) > far or a > 2.4 else 0
			if d.y > 20 and h.on_floor and stage.boss == null:
				way = signi(int(d.x))           # he stands lower: go down to him
			if absf(d.x) < 40 and stage.boss != null:
				way = -signi(int(d.x))
		if d.x < -10 and h.facing > 0 or d.x > 10 and h.facing < 0:
			way = signi(int(d.x))
	elif gate_shut and _gift(view) != Vector2.INF:
		way = signi(int(_gift(view).x - h.position.x))
	elif gate_shut:
		way = signi(int(view.get_center().x - h.position.x)) if absf(view.get_center().x - h.position.x) > 30 else 0
	if gate_shut and h.position.x > view.end.x - 60:
		way = mini(way, 0)
	for a in ActWorld.actors:                   # a walker to ride
		var w := a as RunWalker
		if w != null and w.rider == null and h.ride == null and not gate_shut and h.position.x < w.position.x + 4 and w.position.x - h.position.x < 90:
			way = 1 if absf(w.position.x - h.position.x) > 5 else 0
			jump = jump or w.position.x - h.position.x < 46
	# what comes at me
	for s in stage.shots.list:
		if s.team == ActBox.FOE:
			var to: Vector2 = (h.position - Vector2(0, 14)) - s.at
			if to.length() < 46 + s.v.length() * 6 and to.dot(s.v) > 0 and absf(to.cross(s.v.normalized())) < 20:
				jump = true
	for a in ActWorld.actors:
		var b := a as RunBomb
		if b != null and b.team == ActBox.FOE and absf(b.position.x + b.vel.x * 14 - h.position.x) < 34 and b.position.y > h.position.y - 90:
			way = -1 if b.position.x + b.vel.x * 14 > h.position.x and h.position.x > view.position.x + 30 else 1
	if stage.boss != null and is_instance_valid(stage.boss):
		jump = jump or _boss_near(stage, h)
	var ahead := way if way != 0 else 0
	if h.on_floor and ahead != 0:
		if not h.ground_ahead(ahead, 10) or h.wall_near(ahead, 10) or (h.ride != null and h.ride.wall_near(ahead, 10)):
			jump = true
			if not h.ground_ahead(ahead, 10) and ActWorld.solid(Rect2i(int(h.position.x) + ahead * 16, int(h.position.y), 2, 80)):
				jump = false                    # only a step down
			elif gate_shut and not h.ground_ahead(ahead, 10):
				way = 0
				jump = false
	if stage.part.has("press") and way > 0:
		for l in ActWorld.solids:
			var p := l as RunLift
			if p != null and p.press:
				var gap := p.position.x - (h.position.x + 6)
				if gap > -2 and gap < 14 and not (p.position.y < 40 and p.clock % (2 * (p.steps + p.wait)) >= p.steps + p.wait):
					way = 0
	if absf(h.position.x - last_x) < 0.5 and way != 0 and not gate_shut:
		stuck += 1
	else:
		stuck = 0
	last_x = h.position.x
	if stuck > 40 and stuck % 50 < 26:
		jump = true
	var low := stage.part.has("arms") and (stage.bridge < 0 and stage.bridge_x > h.position.x - 40 and stage.bridge_x < h.position.x + 110)
	press("left", way < 0 and not low)
	press("right", way > 0 and not low)
	press("up", up < 0 and not low)
	press("down", (up > 0 or low))
	press("jump", jump and not low and jump_wait == 0)
	if held.get("jump", false) and h.on_floor:
		jump_wait = 6
	press("fire", steps % 8 < 5 or h.gun_id != "pea" or h.ride != null)
	press("throw", steps % 40 < 3 and foe != Vector2.INF and (gate_shut or h.ride != null) and absf(foe.x - h.position.x) < 150)


func _boss_near(stage: RunStage, h: RunHero) -> bool:
	if stage.boss is RunHush:
		var b := stage.boss as RunHush
		if b.now == "ray" and b.st == "attack" and absf(b.position.x + b.ray_x - h.position.x) < 44:
			return true
		if b.now == "sweep" and b.st == "attack" and absf(b.position.x + b.fist.x - h.position.x) < 66:
			return true
	if stage.boss is RunCrab:
		var c := stage.boss as RunCrab
		return c.now == "snip" and c.st == "attack" and c.t > 2 and c.t < 24
	return false


func _gift(view: Rect2i) -> Vector2:
	for a in ActWorld.actors:
		if a is RunPickup and view.has_point(Vector2i(a.position)):
			return a.position
	return Vector2.INF


func _nearest(h: RunHero, view: Rect2i) -> Vector2:
	var best := Vector2.INF
	for b in ActBox.all:
		if b.on and b.team == ActBox.FOE and b.safe <= 0:
			var at := Vector2(b.rect().get_center())
			if view.has_point(Vector2i(at)) and (best == Vector2.INF or at.distance_squared_to(h.position) < best.distance_squared_to(h.position)):
				best = at
	return best
