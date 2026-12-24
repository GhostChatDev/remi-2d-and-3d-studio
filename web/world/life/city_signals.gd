class_name CitySignals
extends Node3D
## Traffic lights for cars and people. Cars and people never go at the same time, and neither do two streets that cross.
##   var s := CitySignals.new(); add_child(s)
##   s.add_phase(["main"], 14.0); s.add_phase(["side"], 10.0); s.add_walk_phase(["walk"], 16.0)     # one after the other, for ever
##   s.add_post(Vector3(7, 0.15, 4), 0.0, "main", "walk")      # a whole post; or, on posts of your own: s.add_lamp("main", place, turn)
##   s.state("main")                                           # STOP, READY (yellow), GO, HURRY (people: finish, but do not start)
##   traffic.signals = s; walkers.signals = s                  # both obey

enum { STOP, READY, GO, HURRY }

const YELLOW: float = 3.0              ## seconds of yellow after the green of cars
const ALL_STOP: float = 2.2            ## seconds in which nobody may go, after every phase
const LENS_APART: float = 0.31         ## metres between the middles of two lenses
const BLINKS: float = 1.4              ## blinks a second while people should hurry
const RED := Color(1.0, 0.13, 0.05)
const AMBER := Color(1.0, 0.56, 0.08)
const GREEN := Color(0.10, 1.0, 0.48)
const WHITE := Color(0.92, 1.0, 0.96)

var clock: float = 0.0                 ## seconds since the start; set it to begin elsewhere in the round
var bright: float = 2.2                ## how strongly the lenses shine: about 2 by day, 9 by night
var halos: float = 0.0                 ## the shine in the air round a lens: 0 by day, about 0.5 at night
var layers: int = 1:                   ## picture layers of the lenses
	set(v):
		layers = v
		for n in [_cards, _shine, _posts]:
			if n != null:
				n.layers = v

var _phases: Array[Dictionary] = []    ## groups, walk, green, hurry, long
var _round: float = 0.0
var _lenses: Array[Dictionary] = []    ## at, group, kind (0 red, 1 amber, 2 green, 3 standing man, 4 walking man)
var _cards: MultiMeshInstance3D
var _shine: MultiMeshInstance3D
var _posts: MeshInstance3D
var _tool: SurfaceTool
var _shown: PackedByteArray = []


## Cars of these groups go together for so many seconds.
func add_phase(groups: PackedStringArray, green: float) -> void:
	_phases.append({"groups": groups, "walk": false, "green": green, "hurry": 0.0, "long": green + YELLOW + ALL_STOP})
	_round += float(_phases[-1]["long"])


## People of these groups go. hurry: the last seconds, in which the sign blinks and nobody starts any more. It must be long enough for the way.
func add_walk_phase(groups: PackedStringArray, green: float, hurry: float = 9.0) -> void:
	_phases.append({"groups": groups, "walk": true, "green": maxf(1.0, green - hurry), "hurry": hurry, "long": maxf(1.0, green - hurry) + hurry + ALL_STOP})
	_round += float(_phases[-1]["long"])


## What a group sees now. A group nobody has named never stops anyone.
func state(group: String) -> int:
	return state_at(group, clock)


func state_at(group: String, at: float) -> int:
	if _round <= 0.0 or not knows(group):
		return GO
	var t := fposmod(at, _round)
	for i in _phases.size():
		var p := _phases[i]
		if t >= float(p["long"]):
			t -= float(p["long"])
			continue
		if not (p["groups"] as PackedStringArray).has(group):
			return STOP
		if t < float(p["green"]):
			return GO
		if (_phases[(i + 1) % _phases.size()]["groups"] as PackedStringArray).has(group):
			return GO                                  # it goes on in the next phase, so there is nothing to clear
		if p["walk"]:
			return HURRY if t < float(p["green"]) + float(p["hurry"]) else STOP
		return READY if t < float(p["green"]) + YELLOW else STOP
	return STOP


func knows(group: String) -> bool:
	for p in _phases:
		if (p["groups"] as PackedStringArray).has(group):
			return true
	return false


## Seconds until this group has to be off the road (0 when it may not be there).
func seconds_left(group: String) -> float:
	if _round <= 0.0 or not knows(group):
		return INF
	var t := fposmod(clock, _round)
	var i := 0
	while t >= float(_phases[i]["long"]):
		t -= float(_phases[i]["long"])
		i += 1
	var left := 0.0
	for k in _phases.size():                               # this phase, and the next ones if the group goes on in them
		var p := _phases[(i + k) % _phases.size()]
		if not (p["groups"] as PackedStringArray).has(group):
			break
		left += float(p["long"]) - (t if k == 0 else 0.0)
	return maxf(0.0, left - ALL_STOP)


## Seconds in one whole round.
func round_seconds() -> float:
	return _round


## Jumps to the first moment in which a group may go. For pictures and tests.
func go_to(group: String, seconds_later: float = 0.0) -> void:
	for i in int(_round * 10.0):
		if state_at(group, i * 0.1) == GO and state_at(group, i * 0.1 - 0.1) != GO:
			clock = i * 0.1 + seconds_later
			return


func _process(dt: float) -> void:
	run(dt)


## One moment. Can be called by hand, for tests.
func run(dt: float) -> void:
	clock += dt
	_show()


# --- lamps -----------------------------------------------------------------------------------------------------------

## Three lenses, red above. at: the middle one. turn: which way they look, in radians, 0 = towards +Z.
func add_lamp(group: String, at: Vector3, turn: float) -> void:
	for k in 3:
		_lenses.append({"at": Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.232), at + Vector3.UP * LENS_APART * (1 - k)), "group": group, "kind": k})
	_shown.clear()


## One square sign for people: a red man who stands, a white one who walks.
func add_walk_lamp(group: String, at: Vector3, turn: float) -> void:
	_lenses.append({"at": Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.29), at), "group": group, "kind": 3})
	_shown.clear()


## A whole post with a lamp for cars and, if a group is given, a sign for people who come from the side.
func add_post(foot: Vector3, turn: float, cars: String, people: String = "", people_turn: float = NAN) -> void:
	if _tool == null:
		_tool = SurfaceTool.new()
		_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := Basis(Vector3.UP, turn)
	_tube(foot, 0.07, 3.6)
	_tube(foot, 0.13, 0.55)
	var head := foot + Vector3.UP * 3.0
	_box(Transform3D(b, head), Vector3(0.34, 1.04, 0.22))
	add_lamp(cars, head + b.z * 0.115, turn)
	if people != "":
		var q := Basis(Vector3.UP, turn + PI / 2.0 if is_nan(people_turn) else people_turn)
		var sign_at := foot + Vector3.UP * 2.2 + q.z * 0.12
		_box(Transform3D(q, sign_at), Vector3(0.36, 0.38, 0.18))
		add_walk_lamp(people, sign_at + q.z * 0.095, atan2(q.z.x, q.z.z))
	if _posts == null:
		_posts = MeshInstance3D.new()
		_posts.layers = layers
		add_child(_posts)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("22261f")
		paint.roughness = 0.6
		_posts.material_override = paint
	_posts.mesh = _tool.commit()


func _box(at: Transform3D, size: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	_tool.append_from(m, 0, at)


func _tube(foot: Vector3, thick: float, high: float) -> void:
	var m := CylinderMesh.new()
	m.top_radius = thick
	m.bottom_radius = thick
	m.height = high
	m.radial_segments = 8
	m.rings = 1
	_tool.append_from(m, 0, Transform3D(Basis.IDENTITY, foot + Vector3.UP * high / 2.0))


## Lights the right lenses. All of them are one thing to draw, their shine another one.
func _show() -> void:
	if _lenses.is_empty() or not is_inside_tree():
		return
	var blink := fposmod(clock * BLINKS, 1.0) < 0.55
	var now := PackedByteArray()
	for l in _lenses:
		var s := state(l["group"])
		var k: int = l["kind"]
		if k == 3:
			now.append(2 if s == GO else (1 if s == STOP or blink else 0))
		else:
			now.append(1 if s == [STOP, READY, GO][k] else 0)
	if now == _shown:
		return
	if _shown.size() != now.size():
		_make()
	_shown = now
	var lit := 0
	for i in _lenses.size():
		var k: int = _lenses[i]["kind"]
		var c: Color = [RED, AMBER, GREEN, RED][k]
		if k == 3 and now[i] == 2:
			c = WHITE
		_cards.multimesh.set_instance_color(i, Color(c.r, c.g, c.b, 1.0 if now[i] > 0 else 0.0))
		_cards.multimesh.set_instance_custom_data(i, Color(0.0 if k < 3 else float(now[i]) + 1.0, 0, 0, 0))
		if now[i] > 0 and halos > 0.0:
			var at: Transform3D = _lenses[i]["at"]
			_shine.multimesh.set_instance_transform(lit, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.3 if k < 3 else 0.7)), at.origin + at.basis.z.normalized() * 0.2))
			_shine.multimesh.set_instance_color(lit, c * halos * (1.0 if k < 3 else 0.35))
			var z := at.basis.z.normalized()
			_shine.multimesh.set_instance_custom_data(lit, Color(z.x, z.y, z.z, 0))
			lit += 1
	_shine.multimesh.visible_instance_count = lit
	_shine.visible = lit > 0


func _make() -> void:
	for n in [_cards, _shine]:
		if n != null:
			n.free()
	var home := (get_script() as Script).resource_path.get_base_dir()
	_cards = _many(home + "/signal.gdshader", _lenses.size())
	_shine = _many(home + "/shine.gdshader", _lenses.size())
	(_cards.material_override as ShaderMaterial).set_shader_parameter("bright", bright)
	for i in _lenses.size():
		_cards.multimesh.set_instance_transform(i, _lenses[i]["at"])


func _many(shader: String, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = count
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.layers = layers
	add_child(o)
	return o
