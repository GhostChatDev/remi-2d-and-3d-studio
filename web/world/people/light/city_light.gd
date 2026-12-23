class_name CityLight
extends RefCounted
## The light versions of the city people: middle, low and far body, one picture, few bones.
##   CityLight.dress(person)          gives a CityPerson the lighter bodies and switches by distance
##   CityLight.body("nadia", "low")   one light person alone, with bones and moves, for a game of your own
## How strong the machine is: CityLight.machine = "light", "middle" or "high" (before people are made).

## Metres up to which each size is shown. The picture of a 1080 dots high screen changes by less than about one and a half dots there.
const REACH: Dictionary = {
	"light": {"near": 2.5, "middle": 6.0, "low": 20.0, "far": 60.0},
	"middle": {"near": 6.0, "middle": 12.0, "low": 28.0, "far": 90.0},
	"high": {"near": 11.0, "middle": 22.0, "low": 45.0, "far": 140.0}}
const SIZES: PackedStringArray = ["middle", "low", "far"]
const OVERLAP: float = 0.08        ## share of the distance that has to be passed again before the size changes back

static var machine: String = "middle"
static var folder: String = ""     ## where the _light.glb files are; empty = as for CityPerson
static var _kept: Dictionary = {}
static var _facts: Dictionary = {}
static var _read: String = "?"


static func home() -> String:
	if folder != "":
		return folder
	return CityPerson.folder if CityPerson.folder != "" else (CityPerson as Script).resource_path.get_base_dir() + "/made"


static func book() -> Dictionary:
	var path := home() + "/light.json"
	if _read != path:                      # once for every folder; without the file nobody has light bodies
		_read = path
		_facts = {}
		if FileAccess.file_exists(path):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				_facts = d
	return _facts


static func has(who: String) -> bool:
	return book().has(who)


## The file as it is: a scene with Skeleton3D, AnimationPlayer and the three bodies.
static func scene(who: String) -> PackedScene:
	if not _kept.has(who):
		var path := home() + "/" + who + "_light.glb"
		if ResourceLoader.exists(path):
			_kept[who] = load(path)
		else:
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(path, st) != OK:
				push_error("No light person " + path)
				return null
			var n: Node = doc.generate_scene(st)
			for c in n.find_children("*", "", true, false):
				c.owner = n
			var ps := PackedScene.new()
			ps.pack(n)
			n.free()
			_kept[who] = ps
	return _kept[who]


## {"middle": Mesh, "low": Mesh, "far": Mesh, "skin": Skin with names, "paint": {size: material of the file}}
static func parts(who: String) -> Dictionary:
	var key := who + "/parts"
	if _kept.has(key):
		return _kept[key]
	var s := scene(who)
	if s == null:
		return {}
	var n := s.instantiate()
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var out := {"paint": {}}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var size := String(m.name).to_lower()
		out[size] = m.mesh
		out["paint"][size] = m.mesh.surface_get_material(0)
		if not out.has("skin"):
			var by_name := Skin.new()           # by name, so that the bodies also fit on the many bones of the near person
			for i in m.skin.get_bind_count():
				var b := String(m.skin.get_bind_name(i))
				by_name.add_named_bind(b if b != "" else sk.get_bone_name(m.skin.get_bind_bone(i)), m.skin.get_bind_pose(i))
			out["skin"] = by_name
	n.free()
	_kept[key] = out
	return out


## Material of one size with our shader. shader: light.gdshader for bodies on bones, crowd.gdshader for a crowd.
static func paint(who: String, size: String, shader: String = "light") -> ShaderMaterial:
	var key := "%s/%s/%s" % [who, size, shader]
	if not _kept.has(key):
		var old: BaseMaterial3D = parts(who)["paint"][size]
		var f: Dictionary = book().get(who, {})
		var m := ShaderMaterial.new()
		m.shader = load((CityLight as Script).resource_path.get_base_dir() + "/" + shader + ".gdshader")
		m.set_shader_parameter("cloth", old.albedo_texture)
		m.set_shader_parameter("mixed", old.roughness_texture)
		m.set_shader_parameter("bumps", old.normal_texture)
		# low has bumps of its own, in a picture of half the size on large triangles: at full strength they gave pale crescents over the eyes
		m.set_shader_parameter("bumpy", 0.0 if old.normal_texture == null else {"middle": 1.0, "low": 0.6}.get(size, 1.0))
		m.set_shader_parameter("coat_grey", float(f.get("coat_grey", 0.2)))
		m.set_shader_parameter("legs_grey", float(f.get("legs_grey", 0.2)))
		_kept[key] = m
	return _kept[key]


## Puts the lighter bodies on the bones of a CityPerson and lets the distance choose. only: one size for all distances.
static func dress(p: CityPerson, only: String = "") -> void:
	if p.bones == null or not has(p.id):
		return
	var q := parts(p.id)
	for old in p.get_children():
		if old is Switch:
			old.free()
	for old in p.bones.get_children():
		if String(old.name).begins_with("Light"):
			old.free()
	if p.far != null:
		p.far.visible = false
	var bodies: Array = [[p.head, p.body]]
	for m: MeshInstance3D in bodies[0]:
		m.visibility_range_end = 0.0
		m.visibility_range_end_margin = 0.0
	for size in SIZES:
		var m := MeshInstance3D.new()
		m.name = "Light" + size.capitalize()
		m.mesh = q[size]
		m.skin = q["skin"]
		m.material_override = paint(p.id, size)
		p.bones.add_child(m)
		m.skeleton = NodePath("..")
		bodies.append([m])
	var reach: Dictionary = REACH[machine]
	var s := Switch.new()
	s.bodies = bodies
	s.ends = [reach["near"], reach["middle"], reach["low"], reach["far"]]
	s.show_only(0 if only == "" or only == "near" else SIZES.find(only) + 1)
	s.always = only != ""
	p.add_child(s)
	if only == "":
		p.reach(reach["near"], reach["far"])
	else:
		p.reach(CityPerson.NEAR_TO if only == "near" else 0.0, INF)


## The size for a distance. now: the size shown at this moment; it stays until the border is passed by a little, so that nothing flickers.
static func pick(now: int, away: float, ends: Array[float]) -> int:
	var i := 0
	while i < ends.size() and away > ends[i] * (1.0 + OVERLAP if i >= now else 1.0 - OVERLAP):
		i += 1
	return i


## Shows one of several bodies of a person, the one that fits the distance. (The engine can do that too, but it
## measures to every part by itself, and then a head is there without its coat, or nobody at all for a moment.)
class Switch extends Node:
	var bodies: Array = []                 ## near, middle, low, far; each a list of what is shown together
	var ends: Array[float] = []
	var now: int = -1
	var always: bool = false               ## one size for all distances

	func _ready() -> void:
		_process(0.0)                      # the right one from the first picture on

	func show_only(k: int) -> void:
		now = k
		for i in bodies.size():
			for m: Node3D in bodies[i]:
				m.visible = i == k

	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if always or cam == null:
			return
		var zoom := tan(deg_to_rad(cam.fov) / 2.0) / 0.57735
		var k := CityLight.pick(now, cam.global_position.distance_to((get_parent() as Node3D).global_position) * zoom, ends)
		if k != now:
			show_only(k)


## One light person alone. Faces -Z. Its AnimationPlayer is called "AnimationPlayer" and knows the same moves.
static func body(who: String, size: String = "low") -> Node3D:
	var n: Node3D = scene(who).instantiate()
	n.rotation.y = PI
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var s := String(m.name).to_lower()
		m.visible = s == size
		m.material_override = paint(who, s)
	var a: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	for k in a.get_animation_list():
		a.get_animation(k).loop_mode = Animation.LOOP_LINEAR
	var out := Node3D.new()
	out.name = who.capitalize()
	out.add_child(n)
	return out
