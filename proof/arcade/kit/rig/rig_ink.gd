class_name RigInk
extends Node3D
## A person as a drawing that turns, on a RigBody3: hard tones, ink lines, shadows as shapes. Made by tools/people/ink/ink_make.py.
##   var body := RigBody3.build(RigInk.look(path)); add_child(body); var ink := RigInk.wear(body, path)
##   ink.key = Vector3(...)          the way to the light, for this person, this moment
##   RigInk.together([ink_a, ink_b]) each throws a shadow on the other; call it after the bodies are posed
## Bodies are posed only when a new drawing is due: see RigInk.Hand.

const DIR := "res://kit/rig/ink/"
const HANDS: Array[String] = ["fist", "grip", "point", "open"]
const HELP: Dictionary = {"elbow_l": [RigBones.UARM_L, RigBones.FARM_L, 0.016], "elbow_r": [RigBones.UARM_R, RigBones.FARM_R, 0.016],
	"knee_l": [RigBones.THIGH_L, RigBones.SHIN_L, 0.012], "knee_r": [RigBones.THIGH_R, RigBones.SHIN_R, 0.012]}
const INK := Color("0e0913")

var body: RigBody3
var info: Dictionary = {}
var meshes: Dictionary[String, MeshInstance3D] = {}
var materials: Dictionary[String, ShaderMaterial] = {}
var lines: Array[ShaderMaterial] = []
var grounds: Array[ShaderMaterial] = []
var key := Vector3(-0.45, 0.72, 0.52):
	set(v):
		key = v.normalized()
		_all("key", key)
var gaze := Vector2.ZERO
var drawing: float = 0.0
var _asked: Array[String] = ["", ""]
var _faces: Dictionary = {}
static var _files: Dictionary[String, Dictionary] = {}


static func _open(path: String) -> Dictionary:
	if _files.has(path):
		return _files[path]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("RigInk: there is no person in %s" % path)
		return {}
	var node := doc.generate_scene(state)
	var out: Dictionary = {"info": node.get_meta("extras", {}), "parts": []}
	for kid in node.find_children("*", "", true, false):
		if (out.info as Dictionary).is_empty():
			out.info = kid.get_meta("extras", {})
		if kid is MeshInstance3D and not String(kid.name).ends_with("_light"):
			RigFlesh._by_name(kid.skin, kid.get_node(kid.skeleton))
			out.parts.append({"name": String(kid.name), "mesh": kid.mesh, "skin": kid.skin})
	node.free()
	_files[path] = out
	return out


static func look(path: String) -> Dictionary:
	return _open(path).info.look.duplicate(true)


static func picture(path: String) -> Texture2D:
	var im := Image.load_from_file(path)
	if im == null:
		return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func wear(a_body: RigBody3, path: String) -> RigInk:
	var f := RigInk.new()
	f.name = "Ink"
	f.body = a_body
	f.info = _open(path).info
	for id: String in HELP:
		var i: int = a_body.skeleton.add_bone(id)
		a_body.skeleton.set_bone_parent(i, HELP[id][0])
		a_body.skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, a_body.bones.offset[HELP[id][1]]))
	f._dress(path)
	a_body.add_child(f)
	a_body.skin.visible = false
	for from: Dictionary in _open(path).parts:
		var m := MeshInstance3D.new()
		m.name = from.name
		m.mesh = from.mesh
		m.custom_aabb = a_body.skin.custom_aabb
		a_body.skeleton.add_child(m)
		m.skin = from.skin
		m.skeleton = NodePath("..")
		f.meshes[String(m.name)] = m
		for i in m.mesh.get_surface_count():
			var kind: String = m.mesh.surface_get_name(i)
			m.set_surface_override_material(i, f.materials.get(kind, f.materials.skin))
	f.redraw()
	return f


func _shader(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + id + ".gdshader")
	return m


## Fill, line and the shadow on the ground, one after the other.
func _with_line(id: String, line: String = "ink_line", ground: String = "ink_ground") -> ShaderMaterial:
	var m := _shader(id)
	var l := _shader(line)
	var g := _shader(ground)
	m.next_pass = l
	l.next_pass = g
	lines.append(l)
	grounds.append(g)
	return m


func _dress(path: String) -> void:
	var stem := path.get_basename()
	var ink: Dictionary = info.get("ink", {})
	materials["skin"] = _with_line("ink_skin")
	materials.skin.set_shader_parameter("paper", picture(stem + "_ink.png"))
	materials.skin.set_shader_parameter("face", picture(stem + "_face.png"))
	materials.skin.set_shader_parameter("face_on", 1.0)
	materials["teeth"] = _shader("ink_teeth")
	if ink.has("sign_lit"):
		materials.skin.set_shader_parameter("sign_lit", ink.sign_lit)
	for id: String in ["light", "shade", "high", "lip", "sign"]:
		if ink.has(id):
			materials.skin.set_shader_parameter(id + "_colour", Color(ink[id] as String))
	for part: String in ["hair", "beard", "brow"]:
		materials[part] = _with_line("ink_hair")
		var c: Dictionary = ink.get(part, ink.get("hair", {}))
		for id: String in c:
			materials[part].set_shader_parameter(id + ("_colour" if c[id] is String else ""), Color(c[id] as String) if c[id] is String else (Vector2(c[id][0], c[id][1]) if c[id] is Array else c[id]))
	materials["cloth"] = _with_line("ink_cloth")
	materials.cloth.set_shader_parameter("sheet", picture(stem + "_cloth.png"))
	if not (info.get("skirt", {}) as Dictionary).is_empty():
		materials["skirt"] = _with_line("ink_skirt", "ink_skirt_line", "ink_skirt_ground")
	var lights := PackedColorArray()
	var shades := PackedColorArray()
	for pair: Array in info.get("cloth", []):
		lights.append(Color(pair[0] as String))
		shades.append(Color(pair[1] as String))
	lights.resize(12)
	shades.resize(12)
	for id: String in ["cloth", "skirt"]:
		if materials.has(id):
			materials[id].set_shader_parameter("lights", lights)
			materials[id].set_shader_parameter("shades", shades)
	materials["eye"] = _shader("ink_eye")
	materials.eye.set_shader_parameter("iris", Color(info.eyes as String))
	_all("key", key)


func _all(id: String, v: Variant) -> void:
	for m: ShaderMaterial in materials.values() + lines + grounds:
		m.set_shader_parameter(id, v)


static func of(a_body: RigBody3) -> RigInk:
	return a_body.get_node_or_null("Ink") as RigInk


func hand(side: String, shape: String) -> void:
	_asked[0 if side == "l" else 1] = shape
	_close_hands()


func shape(id: String, much: float) -> void:
	for m: MeshInstance3D in [meshes.get("face"), meshes.get("teeth")]:
		var at: int = m.find_blend_shape_by_name(id) if m != null else -1
		if at >= 0:
			m.set_blend_shape_value(at, much)


const MOODS: Dictionary = {"calm": [0, {}], "hard": [0, {"brow_down": 0.6, "squint": 0.15}], "grit": [1, {"grit": 1.0, "brow_down": 0.5}], "pain": [2, {"pain": 1.0, "blink_l": 0.55, "blink_r": 0.55, "brow_down": 0.3}],
	"hit": [2, {"pain": 0.6, "shout": 0.7, "blink_l": 0.9, "blink_r": 0.55}],
	"shout": [3, {"shout": 1.0, "brow_down": 0.4}], "smile": [0, {"smile": 0.8}], "out": [2, {"pain": 0.6, "blink_l": 1.0, "blink_r": 1.0, "jaw_open": 0.3}]}

## A face of this person: its shapes and its drawing together.
func mood(id: String, much: float = 1.0) -> void:
	for one: String in ["blink_l", "blink_r", "brow_down", "brow_up", "squint", "jaw_open", "grit", "pain", "shout", "smile"]:
		shape(one, 0.0)
	for one: String in MOODS[id][1]:
		shape(one, MOODS[id][1][one] * much)
	materials.skin.set_shader_parameter("mood", float(MOODS[id][0]))
	var s: Dictionary = MOODS[id][1]
	materials.skin.set_shader_parameter("shut", Vector2(maxf(s.get("blink_l", 0.0), s.get("pain", 0.0) * 0.9), maxf(s.get("blink_r", 0.0), s.get("pain", 0.0) * 0.9)) * much)


## After every new pose: helper bones, hands, the number of the drawing, the bars that throw shadows.
func redraw() -> void:
	drawing += 1.0
	var p: RigPose = body.solved()
	for id: String in HELP:
		var i: int = body.skeleton.find_bone(id)
		var up: int = HELP[id][0]
		var low: int = HELP[id][1]
		var half: Quaternion = Quaternion.IDENTITY.slerp(p.local[low], 0.5)
		var bend: float = p.local[low].get_angle()
		var bones: Vector3 = body.bones.offset[low]
		var after: Vector3 = body.bones.offset[low + 1]
		var out: Vector3 = (bones.normalized() - (p.local[low] * after).normalized())
		body.skeleton.set_bone_pose_position(i, bones + (out.normalized() if out.length() > 0.02 else Vector3.ZERO) * float(HELP[id][2]) * clampf(bend / 1.8, 0.0, 1.0))
		body.skeleton.set_bone_pose_rotation(i, half)
		if up < 0:
			pass
	_close_hands()
	_hang(p)
	_all("drawing", fmod(drawing, 7.0))
	materials.eye.set_shader_parameter("gaze", gaze + Vector2(_aside(), 0.0))
	together([self])


## A drawn face from the side still looks a little out of the picture: the iris comes round towards the eye of the camera.
var aside: float = 0.26
func _aside() -> float:
	var eye: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if eye == null:
		return 0.0
	var head: Basis = body.global_basis * body.solved().turn[RigBones.HEAD]
	var way: Vector3 = (eye.global_position - body.joint("head")).normalized()
	var to: float = atan2(way.dot(head.x), -way.dot(head.z))
	return -signf(to) * aside * smoothstep(0.6, 1.4, absf(to)) * (1.0 - smoothstep(2.0, 2.6, absf(to)))


## The skirt: where the legs are.
var sway := Vector3.ZERO
func _hang(p: RigPose) -> void:
	if not materials.has("skirt"):
		return
	var facts: Dictionary = info.skirt
	# the waist is between hips and spine
	var turn: Basis = p.turn[0].slerp(p.turn[1], 0.5)
	var by_spine: Vector3 = p.place[1] + p.turn[1] * (Vector3(0, facts.waist_up, 0) - body.bones.offset[1])
	var waist: Vector3 = (p.place[0] + p.turn[0].y * float(facts.waist_up)).lerp(by_spine, 0.5)
	# cloth is only so wide: the farther the legs part, the higher it rides
	var long: float = facts.long
	var top: float = waist.y
	for i in 4:
		var y: float = top - long
		var spread: float = _leg_at(p, RigBones.THIGH_L, y).distance_to(_leg_at(p, RigBones.THIGH_R, y))
		var round_: float = 2.0 * spread + TAU * (float(info.radii.shin) * 1.1 + 0.022)
		if round_ <= float(facts.get("wide", 1.45)):
			break
		long *= 0.94
	var list: Dictionary = {"hang_turn": turn, "hang_waist": waist, "hang_long": long, "band": facts.get("band", 0.0),
		"hip_l": p.place[RigBones.THIGH_L], "hip_r": p.place[RigBones.THIGH_R], "knee_l": p.place[RigBones.SHIN_L], "knee_r": p.place[RigBones.SHIN_R],
		"foot_l": p.place[RigBones.FOOT_L], "foot_r": p.place[RigBones.FOOT_R], "sway": sway,
		"leg_size": Vector4(float(info.radii.thigh) * 1.26, float(info.radii.shin) * 1.18, float(info.radii.shin) * 0.8, 0),
		"waist_size": Vector3(facts.waist[0], facts.waist[1], facts.waist[2]), "hip_size": Vector3(facts.hip[0], facts.hip[1], facts.hip[2])}
	for m: ShaderMaterial in [materials.skirt, materials.skirt.next_pass, materials.skirt.next_pass.next_pass]:
		for id: String in list:
			m.set_shader_parameter(id, list[id])


## Where a leg is at this height.
static func _leg_at(p: RigPose, thigh: int, y: float) -> Vector3:
	for i in 2:
		var a: Vector3 = p.place[thigh + i]
		var b: Vector3 = p.place[thigh + i + 1]
		if y >= b.y or i == 1:
			return a.lerp(b, clampf((a.y - y) / maxf(a.y - b.y, 0.02), 0.0, 1.0))
	return p.place[thigh]


## One end, the other end and the thickness of each limb, in the world.
func bars() -> Array:
	var r: Dictionary = info.radii
	var out: Array = []
	var head: Transform3D = body.global_transform * Transform3D(body.solved().turn[RigBones.HEAD], body.solved().place[RigBones.HEAD])
	var k: float = body.bones.size
	for s: String in ["_l", "_r"]:
		out.append([body.joint("shoulder" + s), body.joint("elbow" + s), r.uarm])
		out.append([body.joint("elbow" + s), body.joint("hand" + s), float(r.farm) * 0.92])
		out.append([body.joint("hand" + s), body.joint("hand" + s) + Vector3(0, 0.01, 0), 0.058 * body.bones.hand])
	out.append([head * Vector3(0, 0.06, -0.02) , head * (Vector3(0, 0.15, 0.0) * k), r.head])
	return out


static func together(all: Array) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for one: RigInk in all:
		for bar: Array in one.bars():
			var p: Vector3 = bar[0]
			var q: Vector3 = bar[1]
			a.append(Vector4(p.x, p.y, p.z, bar[2]))
			b.append(Vector4(q.x, q.y, q.z, 0))
	var n: int = mini(a.size(), 24)
	a.resize(24)
	b.resize(24)
	for one: RigInk in all:
		for m: ShaderMaterial in one.materials.values():
			m.set_shader_parameter("bars_a", a)
			m.set_shader_parameter("bars_b", b)
			m.set_shader_parameter("bars", n)


func _close_hands() -> void:
	var m: MeshInstance3D = meshes.get("hands")
	if m == null:
		return
	for i in 2:
		var bone: int = RigBones.FING_L if i == 0 else RigBones.FING_R
		var closed: float = clampf((body.solved().local[bone].get_angle() - 0.12) / 1.5, 0.0, 1.0)
		for shape_ in HANDS:
			var much: float = 0.0
			if _asked[i] != "":
				much = 1.0 if shape_ == _asked[i] else 0.0
			elif shape_ == "fist":
				much = clampf(closed * 2.0 - 1.0, 0.0, 1.0)
			elif shape_ == "grip":
				much = 1.0 - absf(closed * 2.0 - 1.0)
			var at: int = m.find_blend_shape_by_name(shape_ + ("_l" if i == 0 else "_r"))
			if at >= 0:
				m.set_blend_shape_value(at, much)
