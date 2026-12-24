class_name RunStage
extends Node2D
## One part of the stage, built from its data: ground, things that wake up when the picture reaches them, gates with their
## fights, the low bridges of the train, and what happens at the end. It knows rules and places; the game around it knows
## lives, score and menus.

signal finished
signal scored(points: int, at: Vector2, who: int)
signal freed(kind: String)
signal hero_down(hero: RunHero)
signal boss_came(boss: RunBoss)
signal opened                                   # a gate is free: go on

const AHEAD: int = 26                           # px before the edge in which things wake up
const BRIDGE_WARN: int = 90                     # steps
const BRIDGE_LOW: float = 24.0                  # px over the roof that stay free under a low bridge
const FOES_MAX: int = 9

var part: Dictionary = {}
var number: int = 0
var map: ActMap
var camera: RunCamera
var shots: RunShots
var juice: ActJuice
var fx: RunFx
var back: RunBack
var heroes: Array[RunHero] = []
var boss: RunBoss = null
var t: int = 0
var done: bool = false
var gate_i: int = 0
var gate_t: int = 0
var gate_on: bool = false
var gate_men: Array = []                        # who must fall before it opens
var bridge: int = 0                             # steps until the next low bridge
var bridge_x: float = -1000.0
var _todo: Array = []
var _calls: Array = []                          # who comes later: {in, spec}
var _bridge_done: Dictionary = {}
var _over: int = 0                              # steps to the end after a boss


## buttons: one Callable for each player.
static func build(which: int, buttons: Array) -> RunStage:
	var s := RunStage.new()
	s.number = which
	s.part = RunParts.ALL[which]
	s.name = "Stage"
	s._make(buttons)
	return s


func _make(buttons: Array) -> void:
	map = ActMap.make(RunParts.lines(part))
	map.painter = _tile
	back = RunBack.make(part, map)
	camera = RunCamera.new()
	shots = RunShots.new()
	shots.z_index = 20
	juice = ActJuice.new()
	juice.numbers = false
	fx = RunFx.new()
	for n: Node in [map, back, shots, fx, juice, camera]:
		add_child(n)
	for l: Array in part.get("lift", []):
		add_child(RunLift.lift(l))
	for p: Array in part.get("press", []):
		add_child(RunLift.stamp(p))
	for i in buttons.size():
		var h := RunHero.make(i, buttons[i])
		heroes.append(h)
		add_child(h)
		h.place(map.spawn("P") + Vector2(i * 24, 0))
		h.died.connect(_on_down.bind(h))
	camera.heroes = heroes
	camera.start(Vector2i.ZERO)
	_todo = part.things.duplicate()
	_todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	bridge = part.get("arms", 0)
	_next_gate()


func _next_gate() -> void:
	camera.gate = part.gates[gate_i].x if gate_i < part.gates.size() else map.cols * 16


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	t += 1
	var view := ActWorld.view()
	while not _todo.is_empty() and _todo[0][0] < view.end.x + AHEAD:
		var thing: Array = _todo.pop_front()
		put(thing[1], thing[0], thing[2])
	for c: Dictionary in _calls:
		c["in"] -= 1
		if c["in"] <= 0:
			gate_men.append(send(c.spec))
	_calls = _calls.filter(func(c: Dictionary) -> bool: return c["in"] > 0)
	_run_gate(view)
	if part.has("arms"):
		_run_bridge(view)
	if part.has("water"):
		for h in heroes:
			if h.st != "dead" and h.position.y > part.water + 14 and h.st != "ride":
				RunFx.splash(Vector2(h.position.x, part.water))
	if _over > 0:
		_over -= 1
		if _over == 0:
			finish()
	elif gate_i >= part.gates.size() and not done:
		for h in heroes:
			if h.st not in ["dead"] and h.position.x > map.cols * 16 - 34:
				finish()


func finish() -> void:
	if not done:
		done = true
		finished.emit()


# --- gates and who comes

func _run_gate(view: Rect2i) -> void:
	if gate_i >= part.gates.size():
		return
	var gate: Dictionary = part.gates[gate_i]
	if not gate_on:
		if view.position.x >= gate.x:
			gate_on = true
			gate_t = 0
			gate_men = []
			var wait := 0
			for f: Array in gate.foes:
				wait += f[0]
				_calls.append({"in": wait + 1, "spec": f})
			if gate.has("boss"):
				_send_boss(gate.boss)
		return
	gate_t += 1
	gate_men = gate_men.filter(func(m: Variant) -> bool: return is_instance_valid(m) and not (m as Node).is_queued_for_deletion() and m.st != "dead")
	if _calls.is_empty() and gate_men.is_empty() and (boss == null or not is_instance_valid(boss)):
		gate_on = false
		gate_i += 1
		_next_gate()
		if gate.has("boss"):
			boss = null
			_after_boss()
		else:
			opened.emit()
			SndBox.play("run_go")


## After a boss the heroes get a moment for the things it left behind, then the part ends.
func _after_boss() -> void:
	for h in heroes:
		h.hurt.safe = 600
	_over = 170


func _send_boss(id: String) -> void:
	SndBox.music("boss")
	var left := float(part.gates[gate_i].x)
	boss = RunCrab.put(self, Vector2(left + 226, 160)) if id == "crab" else RunHush.put(self, Vector2(left + 196, 94), 160.0)
	boss.wants.connect(func(what: String) -> void:
		RunFx.puff(Vector2(left + 60, 10))
		RunPickup.lay(self, what, Vector2(left + 40 + (t * 7) % 120, 8), Vector2.ZERO))
	boss.part_broken.connect(func(_id: String) -> void: scored.emit(3000, boss.position - Vector2(0, 60), _who(boss.killer)))
	boss.died.connect(func(b: RunBoss) -> void:
		SndBox.stop_music(0.3)
		ActStep.slow(50, 0.35)
		scored.emit(b.points, b.position - Vector2(0, 60), _who(b.killer)))
	boss.start()
	boss_came.emit(boss)


## [steps, what, "L" / "R" / px in the picture, options]
func send(spec: Array) -> Node:
	var view := ActWorld.view()
	var opts: Dictionary = spec[3]
	var hangs: bool = opts.get("from", "") == "hang"
	var x := float(view.position.x - 18) if spec[2] is String and spec[2] == "L" else (float(view.end.x + 18) if spec[2] is String else float(view.position.x + int(spec[2])))
	if RunMachine.MACHINES.has(spec[1]):
		var m := RunMachine.machine(spec[1], opts)
		_foe(m)
		m.place(Vector2(x + signf(x - view.get_center().x) * 30, opts.get("y", 40.0 if spec[1] == "gyro" else 160.0)))
		if spec[1] == "boat":
			m.home = Vector2(view.end.x - 70, opts.get("y", 172))
		m.go("move")
		return m
	var f := RunFoe.person(spec[1], opts)
	_foe(f)
	f.place(Vector2(x, view.position.y - 4) if hangs else Vector2(x, ground_y(x, 40)))
	f.go("hang" if hangs else "move")
	return f


## The first floor under row 0, or under `from` px.
func ground_y(x: float, from: int) -> float:
	for y in range(from, map.rows * 16):
		if ActWorld.solid(Rect2i(int(x) - 2, y, 4, 1)) or ActWorld.one_way(y, int(x) - 2, int(x) + 2):
			return y
	return 160.0


func _foe(f: RunFoe) -> void:
	add_child(f)
	f.died.connect(_on_foe_died)
	f.attacked.connect(func(what: String) -> void:
		if what == "call" and foes() < FOES_MAX:
			_calls.append({"in": 30, "spec": [0, "soldier", "R" if f.called % 2 else "L", {}]}))


func foes() -> int:
	return ActWorld.actors.reduce(func(n: int, a: ActBody) -> int: return n + int(a is RunFoe), 0)


## A thing of the level data at its place.
func put(what: String, x: int, opts: Dictionary) -> Node:
	var row: int = opts.get("row", 10)
	var y: float = opts.get("y", ground_y(x, row * 16 - 4) if row < 10 else ground_y(x, 128))
	if RunBox.KINDS.has(what):
		return RunBox.put(self, what, Vector2(x, y), opts.get("gift", ""))
	if what in RunCaptive.KINDS:
		var c := RunCaptive.tie(self, what, Vector2(x, y), opts.get("gift", "note_big"))
		c.freed.connect(func(who: RunCaptive) -> void:
			freed.emit(who.kind)
			scored.emit(1000, who.position - Vector2(0, 40), 0))
		return c
	if what == "walker":
		return RunWalker.put(self, Vector2(x, y))
	var over := opts.duplicate()
	var f: RunFoe
	if RunMachine.MACHINES.has(what):
		if opts.get("stiff", false):
			over["brain"] = "stiff"
		f = RunMachine.machine(what, over)
	else:
		f = RunFoe.person(what, over)
	_foe(f)
	f.place(Vector2(x, y if opts.get("from", "") != "hang" else -6.0))
	if opts.has("side"):
		f.facing = opts.side
	if what == "officer":
		f.friends = ActWorld.actors.filter(func(a: ActBody) -> bool: return a is RunFoe and a != f)
	return f


func _on_foe_died(f: ActFoe) -> void:
	var foe := f as RunFoe
	if foe.killer != null:
		scored.emit(int(foe.data.points), foe.position - Vector2(0, foe.size.y + 6), _who(foe.killer))
	if foe.kind == "officer":
		for a in ActWorld.actors:
			if a is RunFoe and a != foe:
				(a as RunFoe).scare()


func _who(killer: Variant) -> int:
	if not is_instance_valid(killer):
		return 0
	if killer is RunWalker:
		return (killer as RunWalker).rider.who if (killer as RunWalker).rider != null else 0
	return (killer as RunHero).who if killer is RunHero else 0


func _on_down(h: RunHero) -> void:
	for a in ActWorld.actors:
		if a is RunFoe:
			(a as RunFoe).laugh()
	hero_down.emit(h)


## A hero comes back under his balloon, near the friend or in the middle of the picture, over firm ground.
func back_to_life(h: RunHero) -> void:
	var view := ActWorld.view()
	var x := view.position.x + 70
	for i in 14:
		var at := view.position.x + 60 + (i * 40) % 220
		var firm := map.kind((at - 8) / 16, map.rows - 1) == ActMap.SOLID and map.kind((at + 8) / 16, map.rows - 1) == ActMap.SOLID
		if firm and not ActWorld.solid(Rect2i(at - 10, view.position.y, 20, 70)):
			x = at
			break
	h.fly_in(Vector2(x, view.position.y + 30))
	RunFx.say(h, "ONCE MORE!", 50, 60)


# --- the train

func _run_bridge(view: Rect2i) -> void:
	if done:
		return
	bridge -= 1
	if bridge == BRIDGE_WARN:
		for a in ActWorld.actors:
			var f := a as RunFoe
			if f != null and f.is_person() and f.st in ["move", "busy", "recover"] and f._tone % 4 != 0:
				RunFx.say(f, "DUCK!", 50)
				f.go("cower")
	if bridge > 0 and bridge <= BRIDGE_WARN and bridge % 30 == 0:
		SndBox.play("run_bell")
	if bridge == 0:
		bridge_x = view.end.x + 30
		_bridge_done = {}
	if bridge < 0:
		bridge_x -= part.train
		var r := Rect2i(int(bridge_x) - 14, -40, 28, 200 - int(BRIDGE_LOW))
		for b: ActBox in ActBox.all.duplicate():
			if b.taker.get_object() is RunFoe and ((b.taker.get_object() as RunFoe).st == "cower" or not (b.taker.get_object() as RunFoe).is_person()):
				_bridge_done[b.get_instance_id()] = true
		ActBox.strike(ActBox.NEUTRAL, r, {"damage": 3, "dir": -1, "knock": -4.0, "launch": 4.0, "kind": "blow", "pierces_guard": true, "freeze": 4, "weight": "heavy"}, _bridge_done)
		if bridge_x < view.position.x - 60:
			bridge = part.arms


func bridge_warning() -> bool:
	return part.has("arms") and bridge > 0 and bridge <= BRIDGE_WARN


# --- pictures of the ground

func _tile(canvas: Node2D, _map: ActMap, cell: Vector2i, kind: int, at: Vector2) -> bool:
	if part.has("cars"):
		return cell.y >= RunParts.FLOOR              # the cars are drawn whole
	var sheet := SprTiles.texture(part.place)
	var from := Vector2i.ZERO
	match kind:
		ActMap.SOLID:
			var solid := func(x: int, y: int) -> bool: return y >= map.rows or map.kind(x, y) == ActMap.SOLID
			from = SprTiles.ground(SprPaint.mask(solid, cell.x, cell.y))
		ActMap.ONE_WAY:
			var l := map.kind(cell.x - 1, cell.y) == ActMap.ONE_WAY
			var r := map.kind(cell.x + 1, cell.y) == ActMap.ONE_WAY
			from = SprTiles.NAMES["plank" if l and r else ("plank_right" if l else ("plank_left" if r else "plank_single"))]
		_:
			return false
	canvas.draw_texture_rect_region(sheet, Rect2(at, Vector2(16, 16)), SprTiles.region(from))
	return true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if part.has("cars"):
		var view := ActWorld.view()
		var wide := (RunParts.CAR + 2) * 16
		for i in int(part.cars):
			var x := i * wide
			if x < view.end.x + 10 and x + wide > view.position.x:
				var bob := int(t / 9 + i * 3) % 7 == 0
				RunArt.draw(self, "car", i % 3, Vector2(x, 160 + int(bob)))
				if i > 0:
					RunArt.draw(self, "ladder", 0, Vector2(x - 7, 160))
				RunArt.draw(self, "link", 0, Vector2(x + 256 + 4, 200))
		RunArt.draw(self, "engine", t / 3 % 4, Vector2(part.cars * wide, 160))
		RunArt.draw(self, "car", 2, Vector2(part.cars * wide + 196, 160))
	if bridge < 0:
		var x := roundf(bridge_x)
		draw_rect(Rect2(x - 14, -10, 28, 170 - BRIDGE_LOW), Color("#15121c"))
		draw_rect(Rect2(x - 12, -10, 24, 168 - BRIDGE_LOW), Color("#5d4a5a"))
		draw_rect(Rect2(x - 12, -10, 4, 168 - BRIDGE_LOW), Color("#a88a92"))
		for y in range(0, int(150 - BRIDGE_LOW), 9):
			draw_rect(Rect2(x - 12, y, 24, 1), Color("#2e2436"))
		for i in 6:
			draw_rect(Rect2(x - 12 + i * 4, 150 - BRIDGE_LOW, 4, 8), Color("#ffc23a") if i % 2 else Color("#15121c"))
