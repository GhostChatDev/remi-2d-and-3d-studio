class_name WarShots
extends Node3D
## What flies and spreads: bolts of the lamp callers (a blade or a parry sends them back), waves along the ground, rings to jump over,
## marks on the ground where the sky will strike. Counted in steps by the game, like everything in the fight.

signal did(what: String, at: Vector3, more: Dictionary)

const BOLT_SPEED: float = 9.0
const BOLT_STEPS: int = 170
const WAVE_SPEED: float = 11.5
const WAVE_STEPS: int = 84
const RING_STEPS: int = 20
const SKY_WARN: int = 48
const SKY_RADIUS: float = 1.7

class Shot:
	var kind: String
	var node: Node3D
	var at := Vector3.ZERO
	var way := Vector3.ZERO
	var t: int = 0
	var blow: Dictionary
	var size: float = 0.0
	var mark: WarActor               ## a bolt bends towards it
	var back: bool = false           ## sent back
	var done: bool = false


var game: WarFight
var shots: Array[Shot] = []
var land: Callable = WarShots.floor_at
static var _mats: Dictionary[Color, StandardMaterial3D] = {}


static func floor_at(at: Vector3) -> float:
	return WarIsle.ground(at.x, at.z) if at.y > 14.0 or at.z > WarIsle.CLIFF else WarIsle.cave_floor(at.x, at.z)


static func light_mat(color: Color) -> StandardMaterial3D:
	if not _mats.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = color
		_mats[color] = m
	return _mats[color]


func _add(kind: String, mesh: Mesh, color: Color, at: Vector3, blow: Dictionary) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.at = at
	s.blow = blow
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = light_mat(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	s.node = m
	shots.append(s)
	return s


static func _ball(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 8
	b.rings = 4
	return b


static func _hoop(inner: float) -> TorusMesh:
	var h := TorusMesh.new()
	h.inner_radius = inner
	h.outer_radius = 1.0
	h.rings = 40
	h.ring_segments = 4
	return h


func bolt(at: Vector3, way: Vector3, mark: WarActor, blow: Dictionary) -> void:
	var s: Shot = _add("bolt", _ball(0.24), Color(1.0, 0.72, 0.30, 0.95), at, blow.merged({"bolt": true}, true))
	var core := MeshInstance3D.new()
	core.mesh = _ball(0.42)
	core.material_override = light_mat(Color(1.0, 0.45, 0.12, 0.4))
	s.node.add_child(core)
	s.way = way.normalized()
	s.mark = mark
	did.emit("bolt", at, {})


func wave(at: Vector3, way: Vector3, blow: Dictionary) -> void:
	var s: Shot = _add("wave", null, Color.WHITE, at, blow)
	s.node.add_child(_crest())
	s.way = way.normalized()
	s.node.rotation.y = WarActor.yaw_to(way)
	did.emit("wave", at, {})


## A crest of flames, bent forward, highest in the middle.
static func _crest() -> Node3D:
	var b := WarBuild.new(null, 4)
	for i in 9:
		var x: float = (i - 4) / 4.0
		b.glow = 2.4 if i % 2 == 0 else 1.6
		var high: float = (1.5 - 0.8 * x * x) * (1.0 if i % 2 == 0 else 0.72)
		b.turned(Vector3(x * 0.95, -0.5, 0.25 * absf(x)), [[0, 0.20], [high * 0.35, 0.17], [high, 0.0]], 5, Color(1.0, 0.62 - 0.2 * absf(x), 0.16, 0.0), false, Vector3(x * 0.2, 0, -0.35 * high))
	return WarArms._node(b)


func ring(at: Vector3, size: float, blow: Dictionary) -> void:
	at.y = land.call(at) + 0.12 if absf(land.call(at) - at.y) < 1.5 else at.y + 0.12
	var s: Shot = _add("ring", _hoop(0.90), Color(1.0, 0.66, 0.34, 0.7), at, blow)
	s.size = size
	did.emit("slam", at, {"size": size})


func sky(at: Vector3, blow: Dictionary) -> void:
	at.y = land.call(at) + 0.14
	if at.distance_to(WarIsle.ARENA) < 17.0:
		at.y = WarIsle.ARENA.y + 0.24
	var s: Shot = _add("sky", _hoop(0.88), Color(0.55, 0.80, 1.0, 0.85), at, blow)
	s.size = SKY_RADIUS
	did.emit("mark", at, {})


func clear() -> void:
	for s: Shot in shots:
		s.node.queue_free()
	shots.clear()


func step() -> void:
	for s: Shot in shots:
		s.t += 1
		match s.kind:
			"bolt": _bolt(s)
			"wave": _wave(s)
			"ring": _ring(s)
			"sky": _sky(s)
	for i in range(shots.size() - 1, -1, -1):
		if shots[i].done:
			shots[i].node.queue_free()
			shots.remove_at(i)


func _give(s: Shot, who: WarActor, way: Vector3) -> String:
	var how: String = who.take(s.blow.merged({"way": Vector3(way.x, 0, way.z).normalized()}, true))
	if how == "hit":
		ActStep.freeze(s.blow.get("freeze", 4))
	return how


func _bolt(s: Shot) -> void:
	if s.mark != null and is_instance_valid(s.mark) and not s.mark.dead() and s.t < 90:
		var to: Vector3 = (s.mark.global_position + Vector3(0, 1.1, 0) - s.at).normalized()
		s.way = s.way.slerp(to, 0.026 if not s.back else 0.2).normalized()
	var next: Vector3 = s.at + s.way * (BOLT_SPEED * (1.9 if s.back else 1.0) / 60.0)
	if not game.sees(s.at, next) or s.t > BOLT_STEPS:
		s.done = true
		did.emit("burst", s.at, {})
		return
	s.at = next
	s.node.global_position = next
	s.node.scale = Vector3.ONE * (1.0 + 0.15 * sin(s.t * 0.7))
	var hero: WarActor = game.hero
	if not s.back:
		var d: float = s.at.distance_to(hero.global_position + Vector3(0, 1.1, 0))
		# her blade in its way sends it home
		if hero.st == "attack" and WarActor.phase_of(hero.attack, hero.t)[0] == "active" and d < 2.0 and hero.ahead().dot((s.at - hero.global_position).normalized()) > 0.1:
			_turn_back(s)
		elif d < 0.75:
			var how: String = _give(s, hero, s.way)
			if how == "parry":
				_turn_back(s)
			elif how == "hit":
				s.done = true
				did.emit("burst", s.at, {})
		return
	for f: WarActor in game.foes:
		if not f.dead() and s.at.distance_to(f.global_position + Vector3(0, 1.1 * f.size, 0)) < 0.7 + f.radius:
			s.blow["poise"] = 60
			s.blow["damage"] = 30
			_give(s, f, s.way)
			s.done = true
			did.emit("burst", s.at, {})
			return


func _turn_back(s: Shot) -> void:
	s.back = true
	s.t = 0
	s.mark = s.blow.get("by")
	s.way = -s.way
	did.emit("send_back", s.at, {})


func _wave(s: Shot) -> void:
	s.at += s.way * (WAVE_SPEED / 60.0)
	var y: float = s.at.y
	var off := Vector3(s.at.x - WarIsle.ARENA.x, 0, s.at.z - WarIsle.ARENA.z)
	if s.t > WAVE_STEPS or off.length() > WarIsle.ARENA_R:
		s.done = true
		return
	s.node.global_position = Vector3(s.at.x, y + 0.5, s.at.z)
	s.node.scale = Vector3(1.0 + 0.1 * sin(s.t * 0.9), 0.8 + 0.3 * absf(sin(s.t * 0.6)), 1.0)
	var hero: WarActor = game.hero
	var to: Vector3 = hero.global_position - s.at
	if absf(to.dot(s.way)) < 0.55 and absf(to.dot(Vector3(-s.way.z, 0, s.way.x))) < 1.15 and to.y < 0.8:
		if _give(s, hero, s.way) != "missed":
			s.done = true


func _ring(s: Shot) -> void:
	var x: float = float(s.t) / RING_STEPS
	var r: float = s.size * (1.0 - (1.0 - x) * (1.0 - x))
	s.node.scale = Vector3(r, 0.35 + 0.9 * (1.0 - x), r)
	var to: Vector3 = game.hero.global_position - s.at
	var d: float = Vector2(to.x, to.z).length()
	if s.size > 0.0 and absf(d - r) < 0.55 and to.y < 0.55 and to.y > -1.0:
		if _give(s, game.hero, to) != "missed":
			s.size = maxf(s.size, 0.01)
			s.blow["damage"] = 0
			s.done = true
	if s.t >= RING_STEPS:
		s.done = true


func _sky(s: Shot) -> void:
	var x: float = minf(float(s.t) / SKY_WARN, 1.0)
	s.node.scale = Vector3(s.size * (1.6 - 0.6 * x), 0.3, s.size * (1.6 - 0.6 * x))
	if s.t == SKY_WARN:
		var beam := CylinderMesh.new()
		beam.top_radius = 0.5
		beam.bottom_radius = 0.22
		beam.height = 26.0
		beam.radial_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = beam
		m.material_override = light_mat(Color(0.75, 0.90, 1.0, 1.0))
		m.top_level = true
		s.node.add_child(m)
		m.global_position = s.at + Vector3(0, 13.0, 0)
		did.emit("bolt_down", s.at, {})
		var to: Vector3 = game.hero.global_position - s.at
		if Vector2(to.x, to.z).length() < s.size and absf(to.y) < 3.0:
			_give(s, game.hero, to)
	elif s.t > SKY_WARN + 9:
		s.done = true
