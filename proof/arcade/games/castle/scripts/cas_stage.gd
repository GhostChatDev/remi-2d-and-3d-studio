class_name CasStage
extends Node2D
## One room of the castle as it is played: built from its text, with foes, candles, things to take and places to use.
## It knows no rules of the two modes; it asks through the callables and tells through the signals.

signal exit(side: int, k: int)               # the hero walks out through a door
signal beaten(foe: ActFoe)
signal candle_out(at: Vector2)
signal took(thing: Dictionary)
signal picked(drop: Dictionary)
signal wall_broke(cell: Vector2i)
signal lord_met(boss: ActBoss)

const NIGHTS: Dictionary = {"hall": Color(0.56, 0.56, 0.78), "cellar": Color(0.64, 0.53, 0.56), "library": Color(0.54, 0.62, 0.66), "attic": Color(0.54, 0.60, 0.82)}
const MISTS: Dictionary = {"hall": Color("#7088c0"), "cellar": Color("#a8785a"), "library": Color("#5a988c"), "attic": Color("#7c94d0")}
const WARM := Color(1.0, 0.72, 0.42)
const WARM_WALL := Color(1.08, 0.90, 0.76)
const USE_FAR: float = 16.0                  # px to a place that can be used
const MEET: float = 60.0                     # px from the doors, so nobody stands in a gate
const MEET_FAR: float = 196.0                # px between the hero and the lord when they see each other

var room: CasRooms.Room
var zone: String = "hall"
var hero: CasHero
var map: ActMap
var shots: ActShots
var camera: ActCamera
var _cam_x: float = 0.0
var actors: Node2D
var hand: CasThrow
var boss: ActBoss = null
var harm_out: Callable                       # func(foe: ActFoe, hit: Dictionary) -> void: writes hit.damage
var harm_in: Callable                        # func(damage: int) -> int
var things: Array[Dictionary] = []           # {"key", "id", "cell", "sort"}
var drops: Array[Dictionary] = []            # {"sort", "at", "v", "worth", "age"}
var spots: Array[Dictionary] = []            # {"sign", "at", "i"}, and what the mode adds
var pains: Dictionary = {}                   # foe -> CasPains
var gates: Array[ActSolid] = []
var candles: int = 0
var decor: Array[Dictionary] = []            # see CasDecor
var lamps: Array[Vector2] = []
var clock: int = 0
var over: bool = false                       # the hero has left; wait for the next room
var _dark: CasDark
var _fog: CasDark
var _front: Node2D
var _rear: Node2D
var _tiles: Texture2D
var _dice := RandomNumberGenerator.new()


## `broken`: weak walls that are open already. `foes`: [[kind, cell]].
func build(r: CasRooms.Room, zone_: String, by: CasHero, broken: Array, foes: Array, power: Vector2) -> void:
	room = r
	zone = zone_
	hero = by
	_dice.seed = hash(r.id)
	_tiles = load("res://games/castle/art/%s_tiles.png" % zone)
	map = ActMap.make(r.lines)
	for cell: Vector2i in broken:
		map.cells[cell.y * map.cols + cell.x] = ActMap.AIR
	map.painter = _paint
	map.colours.weak = CasPlaces.palette(zone)[4]
	map.weak_hp = 6
	map.broke.connect(func(cell: Vector2i) -> void:
		SndBox.play("hit_heavy")
		ActJuice.shake(0.4)
		wall_broke.emit(cell))
	shots = ActShots.new()
	shots.painter = CasFoeView.shot
	actors = Node2D.new()
	actors.child_entered_tree.connect(_wire)
	hand = CasThrow.new(hero)
	camera = ActCamera.new()
	_front = Node2D.new()
	_front.z_index = 30
	_front.draw.connect(_draw_front)
	_rear = Node2D.new()
	_rear.draw.connect(func() -> void: CasSpots.furniture(self, _rear))
	decor = CasDecor.plan(r, zone)
	var old := Node2D.new()
	old.draw.connect(func() -> void: CasDecor.draw(old, zone, decor))
	var good := "safe" in r.words or r.zone in ["shop", "treasure"]      # these are warm and lighter: one feels it before one reads it
	_dark = CasDark.make(false, NIGHTS[zone].lerp(Color(1.0, 0.86, 0.72), 0.45) if good else NIGHTS[zone])
	_fog = CasDark.make(true, Color.BLACK, MISTS[zone], 1.0)
	var scene := CasScene.make(zone, r.size.y, "moon" in r.words or zone == "cellar", r.id + r.name)
	if good:
		scene.tint = WARM_WALL
	for n: Node in [scene, map]:
		add_child(n)
	_furnish()
	for n: Node in [old, _rear, actors, shots, _front, _fog, _dark, ActJuice.new(), camera]:
		add_child(n)
	_grates()
	hero.hurt.taker = _hero_hit
	actors.add_child(hero)
	for f: Array in foes:
		var foe := CasFoes.make(f[0], power.x, power.y)
		actors.add_child(foe)
		foe.place(feet(f[1]) - Vector2(0, 14 if foe.flies() else 0))
	hero.z_index = 5


static func feet(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, (cell.y + 1) * 16)


func _furnish() -> void:
	for sign: String in ["c", "C"]:
		for cell in room.find(sign):
			var c := CasProps.Candle.make(feet(cell), sign == "C")
			c.broke.connect(func(x: CasProps.Candle) -> void:
				candles -= 1
				candle_out.emit(x.middle()))
			add_child(c)
			candles += 1
	for cell in room.find("L"):
		lamps.append(feet(cell) - Vector2(0, 6))
	for sign: String in ["s", "w", "l", "T", "S", "A", "H"]:
		var cells := room.find(sign)
		for i in cells.size():
			spots.append({"sign": sign, "at": feet(cells[i]), "i": i})


func _grates() -> void:
	hero.grates.clear()
	var cells := room.find("+")
	if not cells.is_empty():
		var g := ActSolid.make(Rect2i(cells[0].x * 16 + 4, cells[0].y * 16, 8, cells.size() * 16))
		add_child(g)
		hero.grates.append(g)
		g.set_meta("grate", true)
		g.draw.connect(func() -> void: pass)


## Puts the hero into a door (or on a cell) and lets the picture follow.
func start_at(at: Vector2, face: int) -> void:
	hero.place(at)
	hero.vel = Vector2.ZERO
	hero.facing = face
	hero.on_floor = true
	if hero.st != "dead":
		hero.go("stand")
	camera.follow(hero)


## A gate in a door: 3 tiles high.
func shut(side: int, k: int) -> ActSolid:
	var g := ActSolid.make(Rect2i(0 if side < 0 else room.size.x * 320 - 16, (k * 12 + 8) * 16, 16, 48))
	add_child(g)
	gates.append(g)
	return g


func open_gates() -> void:
	for g in gates:
		if is_instance_valid(g):
			ActJuice.burst(Vector2(g.rect().get_center()), 10, Color("#d8a848"))
			g.queue_free()
	gates.clear()


func add_lord(kind: String, power: Vector2) -> void:
	boss = CasFoes.lord(kind, power.x, power.y)
	actors.add_child(boss)
	boss.place(feet(room.find("B")[0]) - Vector2(0, 26 if boss.flies() else 0))


## Every foe that comes in, also one that a lord calls, is wired to the rules.
func _wire(n: Node) -> void:
	var foe := n as ActFoe
	if foe == null:
		return
	pains[foe] = CasPains.new(foe)
	foe.hurt.taker = func(hit: Dictionary) -> String:
		if not hit.has("base"):
			hit.base = hit.get("damage", 1)
		if harm_out.is_valid() and foe.st != "dead" and hit.base < 900:
			hit.damage = hit.base
			harm_out.call(foe, hit)
		var answer := foe.take(hit)
		if answer == "block":
			SndBox.play("block", foe.position)
		elif answer == "hit":
			SndBox.play("hit_heavy" if hit.damage >= 14 else ("hit_mid" if hit.damage >= 6 else "hit_light"), foe.position)
		return answer
	foe.warned.connect(func(_t: String) -> void: SndBox.play("warn", foe.position))
	foe.attacked.connect(func(t: String) -> void: SndBox.play("throw" if t in ["lob", "fan", "aimed", "rain"] else "whoosh", foe.position))
	foe.died.connect(func(f: ActFoe) -> void:
		pains.erase(f)
		SndBox.play("blast" if f is ActBoss else "ko", f.position)
		beaten.emit(f))


func _hero_hit(hit: Dictionary) -> String:
	if hit.get("kind", "") != "spikes" and harm_in.is_valid():
		hit = hit.duplicate()
		hit.damage = harm_in.call(int(hit.get("damage", 1)))
	return hero.take(hit)


func living() -> int:
	return actors.get_children().filter(func(n: Node) -> bool: return n is ActFoe and n.st != "dead" and not n.is_queued_for_deletion()).size()


func spill(sort: String, at: Vector2, n: int, worth: int = 1) -> void:
	for i in n:
		drops.append({"sort": sort, "at": at, "v": Vector2(_dice.randf_range(-1.1, 1.1), _dice.randf_range(-2.6, -1.4)), "age": 0, "worth": worth})


## The place the hero stands at, or {}.
func near_spot() -> Dictionary:
	if hero.on_floor:
		for s in spots:
			if not s.get("done", false) and absf(s.at.x - hero.position.x) < USE_FAR and absf(s.at.y - hero.position.y) < 6.0:
				return s
	return {}


func _physics_process(_delta: float) -> void:
	if not over and ActStep.running():
		clock += 1
		hand.step()
		for foe: Variant in pains.keys():
			if not is_instance_valid(foe) or (foe as Node).is_queued_for_deletion():
				pains.erase(foe)
			elif (pains[foe] as CasPains).step():
				pains.erase(foe)
		_step_drops()
		_touch_things()
		_wake()
		_leave()
		_both_in_sight()
	_light()
	_front.queue_redraw()
	_rear.queue_redraw()


func _step_drops() -> void:
	for d in drops:
		d.age += 1
		var foot := CasThrow._floor(d.at, 6)
		if foot >= 0.0 and d.v.y >= 0.0:
			d.v = Vector2(d.v.x * 0.8, 0.0)
			d.at.y = foot - 1.0
		else:
			d.v.y = minf(d.v.y + 0.14, 3.0)
		var way: Vector2 = hero.middle() - d.at
		if d.age > 24 and way.length() < 46.0:
			d.at += way.normalized() * 3.4
		elif not ActWorld.solid(Rect2i(int(d.at.x + d.v.x) - 1, int(d.at.y + d.v.y) - 3, 2, 3)):
			d.at += d.v
		else:
			d.v.x = 0.0
			d.at.y += maxf(d.v.y, 0.0) if not ActWorld.solid(Rect2i(int(d.at.x) - 1, int(d.at.y + d.v.y) - 1, 2, 1)) else 0.0
	for d in drops.duplicate():
		if d.age > 14 and hero.st != "dead" and Rect2(hero.box()).grow(4).has_point(d.at):
			drops.erase(d)
			picked.emit(d)
		elif d.age > 1200:
			drops.erase(d)


func _touch_things() -> void:
	for t in things.duplicate():
		if hero.st != "dead" and Rect2i(hero.box()).intersects(Rect2i(Vector2i(feet(t.cell)) - Vector2i(7, 16), Vector2i(14, 16))):
			things.erase(t)
			ActJuice.burst(feet(t.cell) - Vector2(0, 8), 14, Color("#ffe8a0"))
			took.emit(t)


func _wake() -> void:
	if is_instance_valid(boss) and boss.st == "sleep" and absf(boss.position.x - hero.position.x) < MEET_FAR and hero.position.x > MEET and hero.position.x < room.size.x * 320 - MEET and hero.on_floor:
		for side: int in [-1, 1]:
			for k: int in (room.left if side < 0 else room.right):
				if gates.filter(func(g: ActSolid) -> bool: return is_instance_valid(g) and (g.position.x < 100) == (side < 0)).is_empty():
					shut(side, k)
		lord_met.emit(boss)
		boss.start()


func _leave() -> void:
	if hero.st in ["dead", "hurt"]:
		return
	var b := hero.box()
	var side := -1 if b.position.x <= 1 else (1 if b.end.x >= room.size.x * 320 - 1 else 0)
	if side == 0 or signf(hero.vel.x) == -side:
		return
	if hero.stick.x != side and hero.st in ["stand", "crouch", "air", "attack", "backdash"]:      # neither a blow nor a step back takes anybody out of the room
		hero.vel.x = 0.0
		return
	over = true
	exit.emit(side, clampi(int(hero.position.y - 1) / 192, 0, room.size.y - 1))


## While a lord is awake the picture keeps him and the hero both inside, as far as that goes.
func _both_in_sight() -> void:
	var awake := is_instance_valid(boss) and boss.st not in ["sleep", "dead"]
	if not awake and not camera.lock.has_area():
		return
	if not camera.lock.has_area():
		_cam_x = camera.corner.x
	var goal := hero.position.x - 160.0
	if awake:
		goal = clampf((hero.position.x + boss.position.x) * 0.5 - 160.0, hero.position.x - 256.0, hero.position.x - 64.0)
	goal = clampf(goal, 0.0, room.size.x * 320.0 - 320.0)
	_cam_x = move_toward(_cam_x, goal, 3.0)
	camera.lock = Rect2i(roundi(_cam_x), 0, 320, room.size.y * 192)
	if not awake and is_equal_approx(_cam_x, goal):
		camera.lock = Rect2i()


func _light() -> void:
	var list: Array[Dictionary] = [{"at": hero.middle(), "r": 74.0, "c": Color(0.62, 0.62, 0.72), "w": 0.75}]
	var beat := 1.0 + 0.05 * sin(clock * 0.21) + 0.03 * sin(clock * 0.37)
	if hero.st == "attack" and hero.attack.is_active(hero.t):
		list.append({"at": hero.middle() + Vector2(hero.facing * 24, 0), "r": 56.0, "c": CasArms.colour(hero.arms[hero.hand]), "w": 0.5})
	for l in lamps:
		list.append({"at": l, "r": 98.0 * beat, "c": WARM})
	for n in get_children():
		var c := n as CasProps.Candle
		if c != null and not c.is_queued_for_deletion():
			list.append({"at": c.position - Vector2(0, 15), "r": 66.0 * beat, "c": WARM, "w": 0.9})
	for s in spots:
		if s.sign in ["s", "w", "l", "A", "H", "T"]:
			list.append({"at": s.at - Vector2(0, 26), "r": 70.0, "c": Color(0.5, 0.75, 1.0) if s.sign in ["s", "w"] else WARM, "w": 0.8})
	for t in things:
		list.append({"at": feet(t.cell) - Vector2(0, 9), "r": 40.0, "c": Color(0.9, 0.85, 0.6), "w": 0.8})
	for n in actors.get_children():
		var f := n as ActFoe
		if f != null and (f is ActBoss or f.kind == "wickling" or f.st == "warn"):
			list.append({"at": f.middle(), "r": 90.0 if f is ActBoss else 48.0, "c": WARM if f.st != "warn" else Color(1.0, 0.45, 0.4), "w": 0.7})
		elif f != null and f.st != "dead":
			list.append({"at": f.middle(), "r": 40.0, "c": Color(0.6, 0.6, 0.65), "w": 0.55})
	for s in shots.list.slice(0, 8):
		list.append({"at": s.at, "r": 34.0 + s.size, "c": s.colour, "w": 0.6})
	var at := camera.position
	_dark.show_lights(list, at, clock)
	_fog.show_lights(list, at, clock)


func solid_at(x: int, y: int) -> bool:
	if x < 0 or x >= map.cols or y < 0 or y >= map.rows:
		return true
	return map.cells[y * map.cols + x] in [ActMap.SOLID, ActMap.WEAK]


func _paint(on: Node2D, _m: ActMap, cell: Vector2i, kind: int, at: Vector2) -> bool:
	var tile := Vector2i(-1, -1)
	var n := SprTiles.NAMES
	match kind:
		ActMap.SOLID, ActMap.WEAK:
			tile = SprTiles.ground(SprPaint.mask(solid_at, cell.x, cell.y))
		ActMap.ONE_WAY:
			var l := cell.x > 0 and room.lines[cell.y][cell.x - 1] == "-"
			var r := cell.x + 1 < map.cols and room.lines[cell.y][cell.x + 1] == "-"
			tile = n.plank if l and r else (n.plank_right if l else (n.plank_left if r else n.plank_single))
		ActMap.LADDER:
			tile = n.ladder_top if map.kind(cell.x, cell.y - 1) != ActMap.LADDER else n.ladder
		ActMap.SPIKES:
			tile = n.spikes
	if tile.x < 0:
		return false
	on.draw_texture_rect_region(_tiles, Rect2(at, Vector2(16, 16)), SprTiles.region(tile))
	if kind == ActMap.WEAK:           # a crack one can see when one looks
		var c := Color(CasPlaces.palette(zone)[0], 0.85)
		on.draw_polyline([at + Vector2(9, 0), at + Vector2(6, 5), at + Vector2(10, 9), at + Vector2(7, 16)], c, 1.0)
		on.draw_polyline([at + Vector2(6, 5), at + Vector2(2, 7)], c, 1.0)
	return true


func _draw_front() -> void:
	CasSpots.draw(self, _front)
