class_name LgtPlace
extends Node3D
## The light of a 3D place: one sun with a shadow, sky, floor light, haze and up to 8 lamps near the camera, all in one sum, so colours stay true.
##   var l := LgtPlace.make(self, {"sun": ["fff0b8", 1.1, [-38, 52]], "sky": "8fa6d8", "floor": "a8653f", "haze": ["c9d6ee", 14, 60]})
##   l.lamp(Vector3(2, 2, 0), "ffb35c", 1.6, 5.0)
##   l.end({"curve": "agx", "white": 6.0, "glow": 0.4})                 the end of the picture, see LgtEnd
##   l.wear(node)               StandardMaterial3D becomes our shader; a RigBody3 and every shader with lgt_sum in it gets the light of this place
##   l.follow(self)             the same for all that is there and all that comes later, and OmniLight3D of the game are counted too
## "sun": colour, power, [height, turn] in degrees or a Vector3 to the sun. "sky", "floor": a colour or [colour, power].
## "haze": colour, from, to, how thick (0.9), how much the sun shines in it (0); or colour, thick for each metre.
## Colours are screen colours, as a picker shows them. Without a sun (or with power 0) the place is lit by sky and lamps.
## A second DirectionalLight3D would write everything twice: it is switched off with a word. A fill light is "sky" or "floor".

const LAMPS: int = 8
const EDGE: float = 2.0              ## metres over which a lamp comes in and goes out when there are more than 8
const BODY: String = "/kit/rig/rig_body.gdshader"
const NAMES: Array[StringName] = [&"lgt_sky", &"lgt_floor", &"lgt_haze", &"lgt_haze_way", &"lgt_alone", &"lgt_lamps", &"lgt_lamp_at", &"lgt_lamp_light"]
const OFF: StringName = &"lgt_off"   ## group: what is in it is left alone

var sun: DirectionalLight3D
var sky := Color("8fa6d8")
var ground := Color("6b5a48")
var sky_power: float = 1.0
var ground_power: float = 1.0
var haze := Color("c9d6ee")
var haze_way := Vector4.ZERO
var dim: float = 0.0           ## 1 = everything but the bodies goes dark, for a great moment
var env: Environment                 ## after end()
var lamps: Array[LgtLamp] = []
var refused: Array[String] = []      ## what the place did not take, and why

var _worn: Array[WeakRef] = []
var _known: Dictionary = {}          ## id of a material -> true
var _turned: Dictionary = {}         ## StandardMaterial3D -> ours, so that what shared one still shares one
var _roots: Array[Node] = []
var _was: Array = []
var _world: WorldEnvironment


static func make(parent: Node, settings: Dictionary) -> LgtPlace:
	var p := LgtPlace.new()
	p.name = "Light"
	p.sun = DirectionalLight3D.new()
	p.sun.light_energy = 0.0
	p.sun.shadow_enabled = true
	p.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	p.sun.directional_shadow_max_distance = 30.0
	p.add_child(p.sun)
	p.settle(settings)
	parent.add_child(p)
	return p


## Takes new words of the same kind as make(); what is not named stays as it is.
func settle(s: Dictionary) -> void:
	if s.has("sun"):
		var a: Array = s.sun if s.sun is Array else [s.sun]
		sun.light_color = Color(a[0])
		sun.light_energy = a[1] if a.size() > 1 else 1.0
		if a.size() > 2:
			if a[2] is Vector3:
				sun.basis = Basis.looking_at(-(a[2] as Vector3).normalized(), Vector3.UP if absf((a[2] as Vector3).normalized().y) < 0.99 else Vector3.RIGHT)
			else:
				sun.rotation_degrees = Vector3(a[2][0], a[2][1], 0.0)
	for key: String in ["sky", "floor"]:
		if s.has(key):
			var a: Array = s[key] if s[key] is Array else [s[key], 1.0]
			if key == "sky":
				sky = Color(a[0])
				sky_power = a[1]
			else:
				ground = Color(a[0])
				ground_power = a[1]
	if s.has("haze"):
		var h: Array = s.haze
		haze = Color(h[0])
		haze_way = Vector4(0, 0, h[1], 0) if h.size() == 2 else Vector4(h[1], h[2], h[3] if h.size() > 3 else 0.9, h[4] if h.size() > 4 else 0.0)


## The end of the picture (words of LgtEnd.make) in the scene, with sky light and haze of this place for what does not wear it.
func end(settings: Dictionary) -> Environment:
	if not settings.has("back"):
		settings = settings.merged({"back": [haze.lerp(sky, 0.35), sky.darkened(0.15)]})
	env = LgtEnd.make(settings)
	if _world == null:
		_world = WorldEnvironment.new()
		add_child(_world)
	_world.environment = env
	_was = []
	return env


func lamp(at: Vector3, colour: Variant, power: float = 1.0, reach: float = 5.0) -> LgtLamp:
	var l := LgtLamp.new()
	l.at = at
	l.colour = Color(colour)
	l.power = power
	l.reach = reach
	lamps.append(l)
	return l


## Counts a lamp of the engine. What does not wear our light is still lit by it as before.
func take(node: OmniLight3D) -> LgtLamp:
	for l in lamps:
		if l.node == node:
			return l
	var l := LgtLamp.new()
	l.node = node
	lamps.append(l)
	return l


func _ready() -> void:
	get_tree().node_added.connect(_came)
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		_check_sun(n)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_came):
		get_tree().node_added.disconnect(_came)


func _came(n: Node) -> void:
	if n is DirectionalLight3D:
		_check_sun.call_deferred(n)
	elif n is GeometryInstance3D or n is OmniLight3D:
		for r in _roots:
			if is_instance_valid(r) and r.is_ancestor_of(n):
				_one.call_deferred(n)
				return


func _check_sun(n: DirectionalLight3D) -> void:
	if not is_instance_valid(n) or n == sun or not n.visible or not n.is_inside_tree() or n.get_world_3d() != get_world_3d():
		return
	n.visible = false
	refused.append("%s is a second sun: with it everything is written twice and the picture burns out. It is switched off. For a fill light set \"sky\" or \"floor\" of LgtPlace, for a beam take a lamp()." % n.name)
	push_warning("LgtPlace: " + refused[-1])


func follow(root: Node) -> void:
	_roots.append(root)
	wear(root)


## Everything under this node gets the light of the place.
func wear(node: Node) -> void:
	_one(node)
	for n in node.find_children("*", "", true, false):
		_one(n)


func _one(n: Node) -> void:
	if not is_instance_valid(n) or n.is_in_group(OFF):
		return
	if n is OmniLight3D and n.light_cull_mask != 0:
		take(n)
	elif n is GeometryInstance3D:
		if n.material_override != null:
			n.material_override = turned(n.material_override)
		elif n is MeshInstance3D and n.mesh != null:
			for i in n.mesh.get_surface_count():
				var m: Material = n.get_active_material(i)
				var ours := turned(m)
				if ours != m:
					n.set_surface_override_material(i, ours)
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null and n.multimesh.mesh.get_surface_count() > 0:
			var m: Material = n.multimesh.mesh.surface_get_material(0)
			if turned(m) != m:
				n.material_override = turned(m)


## The material in the light of this place, or the same one when there is nothing to do: glass, drawn effects, shaders with a light of their own.
func turned(m: Material) -> Material:
	if m is ShaderMaterial:
		if m.shader != null and m.shader.resource_path.ends_with(BODY):
			m.shader = load("res://kit/light/lgt_body.gdshader")
		if m.shader != null and not _known.has(m.get_instance_id()) and LgtThing.is_ours(m.shader):
			_known[m.get_instance_id()] = true
			_worn.append(weakref(m))
			_tell(m, _words())
		return m
	if m is BaseMaterial3D:
		if not _turned.has(m):
			var ours := LgtThing.from(m)
			if ours == null:
				_turned[m] = m
			else:
				_turned[m] = turned(ours)
		return _turned[m]
	return m


func _process(_delta: float) -> void:
	tell()


## Hands the light over; by itself once a picture. Call it when a picture is taken in the same step in which something was changed.
func tell() -> void:
	var words := _words()
	if words == _was:
		return
	_was = words
	if env != null:
		_engine_too()
	for i in range(_worn.size() - 1, -1, -1):
		var m: ShaderMaterial = _worn[i].get_ref()
		if m == null:
			_worn.remove_at(i)
		else:
			_tell(m, words)


## The nearest the engine can do for things without our sum: smoke, water, what the game draws itself.
func _engine_too() -> void:
	env.ambient_light_color = sky.lerp(ground, 0.3)
	env.ambient_light_energy = lerpf(sky_power, ground_power, 0.3) * (1.0 - dim * 0.85)
	env.fog_enabled = haze_way.z > 0.0
	env.fog_light_color = haze.darkened(dim * 0.6)
	env.fog_mode = Environment.FOG_MODE_DEPTH if haze_way.y > 0.0 else Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = haze_way.z
	env.fog_depth_begin = haze_way.x
	env.fog_depth_end = haze_way.y
	env.fog_sun_scatter = haze_way.w
	env.fog_sky_affect = 0.0


func _tell(m: ShaderMaterial, words: Array) -> void:
	for i in words.size():
		m.set_shader_parameter(NAMES[i], words[i])


func _words() -> Array:
	var alone: bool = sun.light_energy <= 0.001
	sun.visible = not alone                            # a hidden sun draws no shadow picture: a cave costs less
	var near := _near(alone)
	var at := PackedVector4Array()
	var light := PackedVector4Array()
	at.resize(LAMPS)
	light.resize(LAMPS)
	for i in near.size():
		at[i] = near[i]._place()
		var l: Vector4 = near[i]._light()
		var part: float = near[i].part * (1.0 - dim)
		light[i] = Vector4(l.x * part, l.y * part, l.z * part, l.w)
	return [_line(sky, sky_power), _line(ground, ground_power), _line(haze, 1.0), haze_way, alone, near.size(), at, light]


## The 8 lamps that matter most: near the camera and with a wide reach.
func _near(alone: bool) -> Array[LgtLamp]:
	var out: Array[LgtLamp] = []
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := camera.global_position if camera != null else Vector3.ZERO
	for i in range(lamps.size() - 1, -1, -1):
		var l := lamps[i]
		if l.gone or (l.node != null and not is_instance_valid(l.node)):
			lamps.remove_at(i)
		elif l._on() and not (alone and l.node != null):      # without a sun the engine counts its own lamps, and rightly
			out.append(l)
	for l in out:
		l.part = 1.0
	if out.size() <= LAMPS:
		return out
	var far := {}
	for l in out:
		var p := l._place()
		far[l] = eye.distance_to(Vector3(p.x, p.y, p.z)) - p.w
	out.sort_custom(func(a: LgtLamp, b: LgtLamp) -> bool: return far[a] < far[b])
	for l in out:
		l.part = clampf((far[out[LAMPS]] - far[l]) / EDGE, 0.0, 1.0)
	return out.slice(0, LAMPS)


func _line(c: Color, power: float) -> Vector3:
	var l := c.srgb_to_linear() * power * (1.0 - dim * 0.85)
	return Vector3(l.r, l.g, l.b)
