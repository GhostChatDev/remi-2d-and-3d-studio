class_name BlaStage
extends Node2D
## One stage as a running world: ground, things, foes, fights behind gates, lamp posts, the warden. Rules only talk through signals.
##   var s := BlaStage.make("foundry", skills, lamps); world.add_child(s); s.begin()

signal said(what: String)                       # a short word on the screen
signal talk(id: String)
signal boss_came(boss: BlaBoss)
signal boss_fell(boss: BlaBoss)
signal foe_fell(foe: BlaFoe)
signal lamp_found
signal hit_landed(blow: String, foe: ActFoe)    # any blow or shot of hers that did harm
signal fell                                     # the hero has no health left

## The pool of shots, which also counts those she cut in two.
class Shots extends ActShots:
	var cuts: int = 0

	func cut(team: int, r: Rect2i) -> int:
		var n := super(team, r)
		if n > 0:
			cuts += n
			SndBox.play("block", ActWorld.hero.position)
		return n


const GUST_ON: int = 110                        # steps the wind along the ground blows
const GUST_OFF: int = 80
const GUST: float = 1.25                        # px a step
const LIFT: float = 3.3
const ARENA: Vector2i = Vector2i(320, 176)

var id: String = "foundry"
var data: Dictionary = {}
var map: ActMap
var hero: BlaHero
var camera: ActCamera
var shots: Shots
var fx: BlaFx
var back: BlaPlace
var boss: BlaBoss = null
var foes_all: int = 0
var foes_down: int = 0
var clock: int = 0                              # steps since the start, without frozen ones
var post: Vector2 = Vector2.ZERO                # where she starts again
var posts: Array[Dictionary] = []
var things: Array[Dictionary] = []              # hearts, hidden lamp, talks, flowers
var bridge: String = "A"
var bridges: Array[BlaThings.Bridge] = []
var fights: Array[Dictionary] = []              # {area, waves, wave, on, done, foes, gates}
var hall: Rect2i = Rect2i()                     # the warden's hall
var hall_door: BlaThings.Gate = null
var hall_on: bool = false
var gust: int = 0                               # steps in the round of the wind
var wind_cells: Dictionary = {}                      # cell -> "U", "E", "W"
var airs: Array[Rect2] = []
var _talks: int = 0


static func make(stage: String, skills: Array, lamps: int) -> BlaStage:
	return from(stage, Array(BlaStages.lines(stage)), BlaStages.ALL[stage], skills, lamps)


## A world from any lines in the look of a stage (the trial rooms use this).
static func from(stage: String, lines: Array, with: Dictionary, skills: Array, lamps: int) -> BlaStage:
	var s := BlaStage.new()
	s.id = stage
	s.data = with
	s.map = ActMap.make(lines, 16, with.get("ways", []))
	s.hero = BlaHero.new()
	s.hero.feel = BlaFeel.make(skills, lamps)
	return s


func _ready() -> void:
	ActStep.reset()
	back = BlaPlace.build(id)
	back.modulate = Color(0.92, 0.95, 1.0) if id == "spires" else Color(0.74, 0.74, 0.82)      # the place steps back, the figures come forward
	add_child(back)
	fx = BlaFx.new()
	hero.fx = fx
	map.painter = BlaView.tile.bind(id)
	for m in map.movers:
		m.colour = Color("#c8a050")
	shots = Shots.new()
	shots.painter = BlaPaint.shot
	camera = ActCamera.new()
	var low := Node2D.new()                      # things and decoration behind everyone
	low.draw.connect(func() -> void: BlaView.draw(self, low))
	low.name = "Low"
	for n: Node in [map, low, shots, fx, ActJuice.new()]:
		add_child(n)
	_place_things()
	add_child(hero)
	add_child(camera)
	back.ride(camera, map.rows * 16)
	post = map.spawn("P")
	hero.place(post)
	camera.follow(hero)
	hero.died.connect(func() -> void: fell.emit())


func _cells(letter: String) -> Array:
	return map.spawns.get(letter, [])


## Runs of the same letter in a row as rectangles in px.
func _runs(letter: String) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for at: Vector2 in _cells(letter):
		var r := Rect2i(int(at.x) - 8, int(at.y) - 16, 16, 16)
		if not out.is_empty() and out[-1].position.y == r.position.y and out[-1].end.x == r.position.x:
			out[-1].size.x += 16
		else:
			out.append(r)
	return out


func _place_things() -> void:
	for letter: String in BlaStages.FOES:
		for at: Vector2 in _cells(letter):
			foes_all += 1
			add_foe(BlaStages.FOES[letter], at)
	for i in _cells("p").size():
		var at: Vector2 = _cells("p")[i]
		var p := BlaThings.Press.new()
		p.position = at - Vector2(8, 16)
		p.top = int(p.position.y)
		p.by = Vector2i(0, 160)
		p.t = (i % 3) * 30
		p.stage = id
		add_child(p)
	for way: String in ["R", "L"]:
		for r in _runs(way):
			var b := BlaThings.Belt.new()
			b.position = r.position
			b.size = r.size
			b.way = 1 if way == "R" else -1
			b.stage = id
			add_child(b)
	for kind: String in ["A", "B"]:
		for r in _runs(kind):
			var b := BlaThings.Bridge.new()
			b.position = r.position
			b.size = r.size
			b.kind = kind
			b.on = kind == bridge
			b.glow = 0
			add_child(b)
			bridges.append(b)
	for air: String in ["U", "E", "W"]:
		for r in _runs(air):
			airs.append(Rect2(r))
			for x in range(r.position.x / 16, r.end.x / 16):
				wind_cells[Vector2i(x, r.position.y / 16)] = air
	for at: Vector2 in _cells("c"):
		posts.append({"at": at, "lit": false, "t": 0})
	for kind: String in ["h", "H", "T", "o"]:
		for at: Vector2 in _cells(kind):
			things.append({"kind": kind, "at": at, "on": true, "t": 0, "i": things.size()})
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x < b.at.x)
	var middles: Array = _cells("K").duplicate()
	middles.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i in middles.size():
		var waves: Array = data.fights[i]
		for wave: Array in waves:
			foes_all += wave.size()
		fights.append({"area": Rect2i(int(middles[i].x) - 160, int(middles[i].y) - 164, 320, 180), "waves": waves, "wave": 0, "on": false, "done": false, "foes": [], "gates": [], "wait": 0})
	if not _cells("D").is_empty():
		var at: Vector2 = _cells("D")[0]
		hall = Rect2i(int(at.x) - 8, int(at.y) - ARENA.y, ARENA.x, ARENA.y)


func add_foe(kind: String, at: Vector2) -> BlaFoe:
	var f := BlaFoe.create(kind)
	f.fx = fx
	f.warned.connect(func(_type: String) -> void: SndBox.play("warn", f.position))
	f.fired.connect(func(_type: String) -> void: SndBox.play("shot", f.position))
	f.attacked.connect(func(type: String) -> void:
		if type == "strike":
			SndBox.play("whoosh", f.position))
	f.died.connect(_foe_down)
	f.was_hit.connect(_was_hit.bind(f))
	add_child(f)
	f.place(at)
	return f


func _was_hit(damage: int, result: String, f: ActFoe) -> void:
	if result == "block":
		SndBox.play("block", f.position)
	elif damage > 0 and f.get("last_hit") != "":
		SndBox.play("hit_heavy" if damage >= 5 else ("hit_mid" if damage >= 3 else "hit_light"), f.position)
		hit_landed.emit(f.get("last_hit"), f)


func _foe_down(f: ActFoe) -> void:
	if f.kind in ["copy", "dummy"]:
		return
	foes_down += 1
	foe_fell.emit(f as BlaFoe)


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		clock += int(boss == null or boss.hp > 0)
		_step_wind()
		_step_things()
		for f in fights:
			_step_fight(f)
		_step_hall()
	(get_node("Low") as Node2D).queue_redraw()


func gust_on() -> bool:
	return gust < GUST_ON


func _step_wind() -> void:
	gust = (gust + 1) % (GUST_ON + GUST_OFF)
	hero.wind = Vector2.ZERO
	hero.lift = 0.0
	if wind_cells.is_empty():
		return
	var cell := map.cell_at(hero.middle())
	match wind_cells.get(cell, ""):
		"U": hero.lift = LIFT
		"E": hero.wind.x = GUST if gust_on() else 0.0
		"W": hero.wind.x = -GUST if gust_on() else 0.0


func swap_bridges() -> void:
	bridge = "B" if bridge == "A" else "A"
	for b in bridges:
		b.light(b.kind == bridge)
	SndBox.play("catch", hero.position)


func _step_things() -> void:
	var box := hero.box()
	for p in posts:
		p.t += 1
		if not p.lit and absf(p.at.x - hero.position.x) < 14.0 and absf(p.at.y - hero.position.y) < 40.0 and hero.st != "dead":
			p.lit = true
			p.t = 0
			post = p.at
			hero.heal(6)
			fx.ring(p.at - Vector2(0, 26), 34.0, BlaFx.GOLD, 20)
			said.emit("LAMP LIT")
			SndBox.play("select", p.at)
	for d in things:
		d.t += 1
		if not d.on:
			continue
		var r := Rect2i(int(d.at.x) - 8, int(d.at.y) - 16, 16, 16)
		match d.kind:
			"h":
				if box.intersects(r) and hero.hp < hero.feel.max_hp:
					d.on = false
					hero.heal(5)
					SndBox.play("heal", d.at)
			"H":
				if box.intersects(r):
					d.on = false
					fx.ring(d.at - Vector2(0, 8), 60.0, BlaFx.GOLD, 26)
					lamp_found.emit()
			"T":
				if hero.position.x > d.at.x and hero.on_floor:
					d.on = false
					talk.emit("%s_%d" % [id, _talks])
					_talks += 1
			"o":
				if d.t > 14 and hero.st == "attack" and hero.attack.box_at(hero.t, hero.position, hero.facing).intersects(r.grow(3)):
					d.t = 0
					fx.ring(d.at - Vector2(0, 8), 30.0, Color("#ff70c8") if bridge == "A" else Color("#6cc8ff"), 14)
					ActStep.freeze(3)
					swap_bridges()


func _slide_camera(to: Rect2i) -> void:
	camera.lock = to
	camera._from = camera.corner
	camera._slide = ActCamera.ROOM_STEPS


func _gate(x: int, area: Rect2i) -> BlaThings.Gate:
	var g := BlaThings.Gate.new()
	g.position = Vector2(x, area.position.y)
	g.size = Vector2i(16, area.size.y)
	add_child.call_deferred(g)
	return g


func _step_fight(f: Dictionary) -> void:
	if f.done:
		return
	var area: Rect2i = f.area
	if not f.on:
		if absf(hero.position.x - area.get_center().x) < 100.0 and area.has_point(Vector2i(hero.middle())) and hero.on_floor:
			f.on = true
			f.wait = 30
			_slide_camera(area)
			f.gates = [_gate(area.position.x, area), _gate(area.end.x - 16, area)]
			SndBox.play("door", hero.position)
			said.emit("SURROUNDED")
		return
	f.foes = f.foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.st != "dead")
	if not f.foes.is_empty():
		return
	f.wait -= 1
	if f.wait > 0:
		return
	if f.wave >= f.waves.size():
		f.done = true
		for g: BlaThings.Gate in f.gates:
			g.queue_free()
		camera.lock = Rect2i()
		_slide_camera(Rect2i())
		said.emit("CLEAR")
		things.append({"kind": "h", "at": Vector2(area.get_center().x, area.end.y - 16), "on": true, "t": 0, "i": things.size()})
		SndBox.play("level_up", hero.position)
		return
	var wave: Array = f.waves[f.wave]
	for i in wave.size():
		var side := -1 if (hero.position.x > area.get_center().x) == (i % 2 == 0) else 1
		var x := area.get_center().x + side * (118 - (i / 2) * 34)
		var foe := add_foe(wave[i], Vector2(x, area.end.y - 16 - (56 if wave[i] == "moth" else 0)))
		foe.facing = -side
		foe.rest_left = 26 + i * 16
		fx.ring(foe.middle(), 24.0, foe.data.colour, 14)
		ActJuice.burst(foe.middle(), 8, foe.data.colour)
		f.foes.append(foe)
	f.wave += 1
	f.wait = 24


## Starts a fight or the warden again after the hero has fallen.
func again() -> void:
	shots.clear()
	for f in fights:
		if f.on and not f.done:
			for e: Variant in f.foes:
				if is_instance_valid(e):
					e.queue_free()
			for g: BlaThings.Gate in f.gates:
				g.queue_free()
			var beaten := 0
			for i in f.wave:
				beaten += f.waves[i].size()
			foes_down -= beaten - f.foes.size()
			f.merge({"on": false, "wave": 0, "foes": [], "gates": []}, true)
	if hall_on:
		hall_on = false
		if is_instance_valid(boss):
			for c: Variant in boss.children:
				if is_instance_valid(c):
					c.queue_free()
			boss.queue_free()
		boss = null
		hall_door.queue_free()
	camera.lock = Rect2i()
	hero.revive(post)
	camera.follow(hero)


func _step_hall() -> void:
	if hall_on or not hall.has_area() or not hero.on_floor or not hall.grow_individual(-26, 0, 0, 8).has_point(Vector2i(hero.middle())):
		return
	hall_on = true
	_slide_camera(Rect2i(hall.position - Vector2i(0, 4 - 16), Vector2i(320, 180)))
	hall_door = _gate(hall.position.x, hall)
	SndBox.play("door", hero.position)
	boss = BlaBoss.create(data.boss)
	boss.fx = fx
	boss.arena = hall.grow_individual(-16, 0, -16, 0)
	add_child(boss)
	boss.place(map.spawn("Q") - Vector2(0, 40 if boss.flies() else 0))
	boss.warned.connect(func(_type: String) -> void: SndBox.play("warn", boss.position))
	boss.fired.connect(func(_type: String) -> void: SndBox.play("shot", boss.position))
	boss.was_hit.connect(_was_hit.bind(boss))
	boss.died.connect(func(_b: ActFoe) -> void:
		hero.hurt.safe = 100000
		boss_fell.emit(boss))
	boss.phase_changed.connect(func(_i: int) -> void:          # a spark for the next round
		things.append({"kind": "h", "at": Vector2(hall.get_center().x, hall.end.y), "on": true, "t": 0, "i": things.size()}))
	boss.face_target()
	boss_came.emit(boss)
