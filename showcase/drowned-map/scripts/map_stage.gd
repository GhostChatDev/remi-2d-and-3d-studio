class_name MapStage
extends RefCounted
## One room as it is seen and played: the painted place, Remi in it with everything he wears, the crowd, the signs over the fight. MapGame makes one for each room and frees it.
##   var stage := MapStage.make(view.world, "field", {"hour": 19.0, "list": CmbList})        stage.scene, stage.place, stage.remi, stage.skin
## The line that says which foes there are is FOES: "" takes those of the kit, painted plum.

const HOME: String = "res://game/"
const FOES: String = "scripts/map_foe_crowd.gd"
const ROOF: float = 250.0               # px over the way: from there on it is a roof or a bough
const TALL: float = 240.0
const FOES_MB: float = 14.0              # of picture memory for all bodies of a crowd: the largest get the finest edges, as far as it goes
const FAR_OUT: float = 60.0                # px from the end of a room where the next one begins

static var _book: Dictionary = {}

var room: String
var row: Dictionary
var place: WldPlace
var scene: CmbScene
var remi: RemiHero
var skin: PntFrogSkin
var feel: RemiFeel
var things: RemiThings
var signs: WldSigns
var mote_skin: PntSkin
var _splashes: Array[Rect2] = []


## The table of all rooms.
static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(HOME + "data/rooms.json"))
	return _book


static func rooms() -> Array:
	return book().keys().filter(func(k: String) -> bool: return k != "say")


## His list of blows, with the numbers of what he wears and learned.
static func list(armed: Dictionary = {}, file: String = "data/hero.json") -> CmbList:
	var l := CmbList.open(HOME + file)
	if not armed.is_empty():
		TalLevels.arm(l.data, armed)
	return l


static func make(world: Node, which: String, how: Dictionary = {}) -> MapStage:
	var s := MapStage.new()
	s.room = which
	s.row = book()[which]
	s.place = WldPlace.open(world, HOME + s.row.place, {"hour": how.get("hour", s.row.hour), "smaller": how.get("smaller", 1), "lamps": how.get("lamps", s.row.get("lamps", true)), "calm": how.get("calm", false)})
	if s.row.has("weather"):                      # a room may have another one than its place; snow that fell stays
		s.place.weather = s.row.weather
		s.place.snow = float(s.row.get("snow", 0.0))
	s._spots()
	s.scene = CmbScene.make(world, s.place.ground, {"feel": false, "hero": RemiHero.new(), "list": how.get("list", list()), "tall": TALL, "seed": how.get("seed", 7)})
	s.remi = s.scene.hero as RemiHero
	s.remi.skips = false
	s.skin = PntSkin.wear(s.remi, HOME + "art/remi") as PntFrogSkin
	s.feel = RemiFeel.wear(s.remi, s.skin)
	s.things = RemiThings.wear(s.remi, s.skin)
	RemiClash.wear(s.remi, s.skin)                 # sparks and sounds where wood meets teeth
	RemiDuelSounds.listen(s.remi)
	s.scene.show.visible = false
	s.crowd()
	s.signs = WldSigns.over(s.place, {"health": true, "counter": true})
	s.mote_skin = MapMote.wear(s.scene.mote, HOME + "art/mote")
	plain(s.mote_skin)
	plain(s.skin)
	s._waters()
	MapWarm.up(s)
	return s


## The crowd that leads them. It is asked for by its file, so the frame of the game runs without it too.
func crowd() -> void:
	if FOES != "" and OS.get_environment("KIT_FOES") == "" and ResourceLoader.exists(HOME + FOES):
		var its: GDScript = load(HOME + FOES)
		if its != null and its.can_instantiate():
			its.call("lead", scene)
			return
	push_warning("MapStage: the foes of the kit are taken")


## So many foes come in from these places. names: of data/foes.json.
func call_foes(names: Array, places: Array, over: Dictionary = {}) -> Array:
	if scene.crowd.has_method("come"):
		var came: Array = scene.crowd.call("come", names, places, over)
		edges()
		return came
	var out := scene.crowd.call_wave(names.map(func(n: String) -> String: return "flitter" if n.begins_with("flitter") else "grunt"), scene.world, TALL, places, {"health": 52, "damage": 6})
	for f: CmbFoe in out:
		RemiFoes.dress(f, "res://kit/paint/cast/" + ("flitter" if f.flies() else "nibbler"))
	edges()
	return out


## Painted in the size he has on the screen, not half as large again: that is less than half the memory, and one doesn't see it.
static func plain(s: PntSkin) -> void:
	s.body.fine = false
	s.body.fit()


## Smooth edges cost three times the memory of a body. In a crowd only the largest ones get them, nobody sees the difference on the small.
func edges() -> float:
	var bodies: Array = []
	for f in scene.crowd.alive():
		for n in f.get_children():
			if n is PntSkin and n.body != null:
				bodies.append(n.body)
	bodies.sort_custom(func(a: PntBody, b: PntBody) -> bool: return a.view.size.x * a.view.size.y > b.view.size.x * b.view.size.y)
	var sum := 0.0
	for b: PntBody in bodies:
		sum += b.view.size.x * b.view.size.y * 8 / 1e6
	for b: PntBody in bodies:
		var more := b.view.size.x * b.view.size.y * 16 / 1e6
		var fine := sum + more <= FOES_MB
		b.view.msaa_3d = Viewport.MSAA_2X if fine else Viewport.MSAA_DISABLED
		sum += more if fine else 0.0
	return sum


func _spots() -> void:
	var g := place.ground
	for word: String in row.get("spots", {}):
		var at: Array = row.spots[word]              # [x], or [x, height over the base line] for a ledge
		g.spawns[word] = [stands(float(at[0])) if at.size() == 1 else Vector2(float(at[0]), stands_from(float(at[0]), up(float(at[1]) + 40.0)))]
	g.spawns["L"] = [stands(190.0)]
	g.spawns["R"] = [stands(place.level.wide - 190.0)]
	g.spawns["P"] = [stands(float(row.begins))]
	g.spawns["X"] = [Vector2(-9000, 0)]


## Where people stand there: on a deck or a low ledge, never on a roof.
func stands(x: float) -> Vector2:
	return Vector2(x, place.ground.stands(x, float(place.ground.way(x)) - ROOF))


## The ground under a point, not above it.
func stands_from(x: float, y: float) -> float:
	return place.ground.stands(x, y)


## A height over the base line of level.txt -> y of the world.
func up(high: float) -> float:
	return place.level.base - high


func is_wet(x: float) -> bool:
	return _splashes.any(func(r: Rect2) -> bool: return x > r.position.x - 40.0 and x < r.end.x + 40.0 and float(place.ground.way(x)) > r.position.y - 2.0)      # a deck over it is dry


## The colour of the light there, for what is drawn by hand.
func tone_at(at: Vector2) -> Color:
	var l := place.light_at(at)
	var c: Color = (l.key as Color).lerp(l.shade, 0.25)
	c.a = 1.0
	return c


## On the ground there, under every roof and bough.
func floor_at(x: float) -> Vector2:
	return Vector2(x, place.ground.way(x))


func _waters() -> void:
	RemiAir.waters.clear()
	for w: Dictionary in place.level.waters:
		RemiAir.waters.append(Rect2(w.from, w.y, w.to - w.from, 1400.0))
		_splashes.append(Rect2(w.from, w.y, w.to - w.from, 1400.0))


## So deep in the water that he can't stand there.
func is_under(at: Vector2) -> bool:
	return at.y > place.level.deep + 40.0 or _splashes.any(func(r: Rect2) -> bool: return r.has_point(at) and at.y - r.position.y > TALL * 0.5 and place.ground.top(at.x) > at.y + 8.0)


func water_at(x: float) -> float:
	for r in _splashes:
		if x >= r.position.x and x <= r.end.x:
			return r.position.y
	return float(place.level.deep)


## A blow that is not his own: an apple, a falling thing. It counts for his chain.
func strike(foe: CmbFoe, how: Dictionary, at: Vector2, dir: float) -> void:
	var hit := {"name": "thing", "damage": int(how.damage), "weight": int(how.weight), "freeze": 0, "stun": int(how.stun), "knock": float(how.knock), "launch": 0.0, "pop": 0.0, "lifts": 0.0, "cost": 0.0, "from": remi, "dir": int(dir) if dir != 0.0 else 1, "kind": "blow", "at": at}
	remi.connected_hit.emit("thing", foe.take(hit))


func wide() -> float:
	return place.level.wide


## The end of the room that he goes over: "left", "right" or "".
func leaves(at: Vector2) -> String:
	if at.x < FAR_OUT:
		return "left"
	return "right" if at.x > wide() - FAR_OUT else ""


func clear() -> void:
	RemiAir.waters.clear()
	if is_instance_valid(signs):
		if is_instance_valid(signs.tally):
			signs.tally.free()                  # it hangs on the picture and asks the signs for its colours
		signs.free()
	scene.map = null                         # it belongs to the place
	scene.clear()
	if is_instance_valid(place):
		place.free()
