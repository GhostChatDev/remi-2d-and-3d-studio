class_name RigFlesh
extends Node3D
## A person with muscles, a face, hair and cloth on a RigBody3. Every clip, blow and rule stays as it is: the bones are the same.
##   var body := RigBody3.build(RigFlesh.look("res://art/shelf/people/mara.glb"))      her own height and bones
##   RigFlesh.wear(body, "res://art/shelf/people/mara.glb", {"cloth": "3b2a5a", "hair": "101014", "eyes": "4a6a8a"})
##   RigFlesh.hand(body, "r", "point")          fist, grip, point, open; "" = as the clip has it
##   RigFlesh.face(body, "shout", 1.0)          one of SHAPES, 0..1
##   RigFlesh.of(body).sweat = 0.8              0..1; so too dust; gaze = where the eyes look, radians to her left and up
## The files are made by tools/people/people.py. What a game sets on body.material (rim, tint, flash, a second pass) shows on her too.

const SHADERS: Dictionary = {"skin": preload("res://kit/rig/flesh/flesh_skin.gdshader"), "eye": preload("res://kit/rig/flesh/flesh_eye.gdshader"),
	"hair": preload("res://kit/rig/flesh/flesh_hair.gdshader"), "cloth": preload("res://kit/rig/flesh/flesh_cloth.gdshader"), "skirt": preload("res://kit/rig/flesh/flesh_skirt.gdshader")}
const SOFT: Shader = preload("res://kit/rig/flesh/flesh_hair_soft.gdshader")
const HANDS: Array[String] = ["fist", "grip", "point", "open"]
const SHAPES: Array[String] = ["blink_l", "blink_r", "brow_down", "brow_up", "squint", "jaw_open", "grit", "pain", "shout", "smile"]
const WEAVES: Dictionary = {"plain": 0.0, "cloth": 1.0, "knit": 2.0, "leather": 3.0, "metal": 4.0, "bandage": 5.0, "printed": 6.0}
## The limbs that take light from what is near them: from joint, to joint, radius against the reference body.
const LIMBS: Array = [["shoulder_l", "elbow_l", 0.052], ["elbow_l", "hand_l", 0.044], ["shoulder_r", "elbow_r", 0.052], ["elbow_r", "hand_r", 0.044], ["hips", "chest", 0.145],
	["chest", "neck", 0.16], ["head", "neck", 0.095], ["thigh_l", "knee_l", 0.085], ["knee_l", "foot_l", 0.058], ["thigh_r", "knee_r", 0.085], ["knee_r", "foot_r", 0.058]]
## Bones between two bones: name -> [parent, bone that is followed, how much of its turn]. They keep the flesh of elbow, knee, hip and shoulder.
const HELPERS: Dictionary = {"x_sho": ["clav", "uarm", 0.5], "x_elb": ["uarm", "farm", 0.5], "x_fore": ["uarm", "farm", 1.0], "x_bic": ["uarm", "farm", 0.0], "x_hip": ["hips", "thigh", 0.5], "x_kne": ["thigh", "shin", 0.5]}
## What a game may change on the plain body and what she takes over from there.
const SHARED: Array[StringName] = [&"rim_color", &"rim", &"tint", &"flash", &"flash_color"]

var body: RigBody3
var info: Dictionary = {}
var meshes: Dictionary[String, MeshInstance3D] = {}
var materials: Dictionary[String, ShaderMaterial] = {}
var sweat: float = 0.0
var dust: float = 0.0
var gaze := Vector2.ZERO

static var _files: Dictionary[String, Dictionary] = {}     ## path -> {"info", "parts": [{"name", "mesh", "skin"}]}
static var _pictures: Dictionary[String, Texture2D] = {}
var _asked: Array[String] = ["", ""]
var _over: Material
var _helpers: Array[Dictionary] = []
var _hips_were := Vector3.ZERO
var _swing := Vector3.ZERO
var _swing_speed := Vector3.ZERO
var _clock: float = 0.0
static var all: Array[RigFlesh] = []
static var caps_a := PackedVector4Array()                  ## limbs of everybody, for floors that want their shadow too
static var caps_b := PackedVector4Array()


static func _open(path: String) -> Dictionary:
	if _files.has(path):
		return _files[path]
	var node: Node = null
	if ResourceLoader.exists(path):
		node = (load(path) as PackedScene).instantiate()
	else:                                                  # a file that no editor has imported yet
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path, state) == OK:
			node = doc.generate_scene(state)
	if node == null:
		push_error("RigFlesh: there is no person in %s" % path)
		return {}
	var out: Dictionary = {"info": node.get_meta("extras", {}), "parts": []}
	for kid in node.find_children("*", "", true, false):
		if (out.info as Dictionary).is_empty():
			out.info = kid.get_meta("extras", {})
		if kid is MeshInstance3D:
			_by_name(kid.skin, kid.get_node(kid.skeleton))
			out.parts.append({"name": String(kid.name), "mesh": kid.mesh, "skin": kid.skin})
	node.free()
	_files[path] = out
	return out


## The skin of a file says "bone 12"; ours may have another number, only the name is sure.
static func _by_name(skin: Skin, from: Skeleton3D) -> void:
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == &"" and skin.get_bind_bone(i) >= 0:
			skin.set_bind_name(i, from.get_bone_name(skin.get_bind_bone(i)))
			skin.set_bind_bone(i, -1)


static func _picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		if ResourceLoader.exists(path):
			_pictures[path] = load(path)
		else:
			var im := Image.load_from_file(path)
			im.generate_mipmaps()
			_pictures[path] = ImageTexture.create_from_image(im)
	return _pictures[path]


## The numbers of her bones and what hangs loose, for RigBody3.build().
static func look(path: String) -> Dictionary:
	return _open(path).info.look.duplicate(true)


static func of(a_body: RigBody3) -> RigFlesh:
	return a_body.get_node_or_null("Flesh") as RigFlesh


## change: a colour (hex text or Color) for "hair", "tips", "eyes" or one of her pieces of cloth; info.cloth names them.
## "light": true takes the net with half the triangles; phones and browsers get it by themselves.
static func wear(a_body: RigBody3, path: String, change: Dictionary = {}) -> RigFlesh:
	var f := RigFlesh.new()
	f.name = "Flesh"
	f.body = a_body
	f.info = _open(path).info
	f._dress(path, change)
	a_body.add_child(f)
	a_body.skin.visible = false
	f._add_helpers()
	var end: String = "_light" if change.get("light", OS.has_feature("mobile") or OS.has_feature("web")) else ""
	for from: Dictionary in _open(path).parts:
		if String(from.name).ends_with("_light") != (end != ""):
			continue
		var m := MeshInstance3D.new()
		m.name = String(from.name).trim_suffix("_light")
		m.mesh = from.mesh
		m.custom_aabb = a_body.skin.custom_aabb
		a_body.skeleton.add_child(m)
		m.skin = from.skin
		m.skeleton = NodePath("..")
		f.meshes[String(m.name)] = m
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, f.materials.get(m.mesh.surface_get_name(i), f.materials.skin))
	f._process(0.0)
	return f


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


## Sets one value of the light (key_way, key_color, rim_a_way, ...) on everything she is made of.
func light(values: Dictionary) -> void:
	for m: ShaderMaterial in materials.values():
		for id: String in values:
			m.set_shader_parameter(id, values[id])


func _add_helpers() -> void:
	var sk: Skeleton3D = body.skeleton
	for side: int in 2:
		var end: String = ["_l", "_r"][side]
		for id: String in HELPERS:
			var h: Array = HELPERS[id]
			var parent: int = RigBones.NAMES.find(h[0] if h[0] == "hips" else h[0] + end)
			var bone: int = RigBones.NAMES.find(h[1] + end)
			var at: Vector3 = body.bones.offset[bone]
			if id == "x_bic":
				at = at * 0.56 + Vector3(0, 0, -0.012)
			var i: int = sk.add_bone(id + end)
			sk.set_bone_parent(i, parent)
			sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
			sk.set_bone_pose_position(i, at)
			_helpers.append({"id": id, "bone": i, "of": bone, "much": h[2], "at": at, "along": RigBones.arm_dir(-1.0 if side == 0 else 1.0) if id != "x_kne" else Vector3.DOWN})


## Turns the helper bones after the clip has turned the others.
func bend() -> void:
	var turns: Array[Quaternion] = body.solved().local
	var sk: Skeleton3D = body.skeleton
	var size: float = body.bones.size
	for h: Dictionary in _helpers:
		var q: Quaternion = turns[h.of]
		var d: Vector3 = h.along
		if h.id in ["x_elb", "x_fore", "x_bic", "x_kne"]:            # only the bend, without the twist of the wrist
			var twist := Quaternion(d.x * d.dot(Vector3(q.x, q.y, q.z)), d.y * d.dot(Vector3(q.x, q.y, q.z)), d.z * d.dot(Vector3(q.x, q.y, q.z)), q.w).normalized()
			q = q * twist.inverse()
		var bent: float = q.get_angle()
		if bent > PI:
			bent = TAU - bent
		if h.id == "x_bic":
			var swell: float = smoothstep(0.5, 2.3, bent)
			sk.set_bone_pose_scale(h.bone, Vector3.ONE * (1.0 + 0.20 * swell))
			sk.set_bone_pose_position(h.bone, h.at + Vector3(0, 0, -0.006 * size * swell))
			continue
		sk.set_bone_pose_rotation(h.bone, Quaternion.IDENTITY.slerp(q, h.much))
		if h.id in ["x_elb", "x_kne"]:
			var out: Vector3 = d - q * d
			var push: float = (1.0 / cos(minf(bent, 2.6) * 0.25) - 1.0) * (0.050 if h.id == "x_elb" else 0.062) * size
			sk.set_bone_pose_position(h.bone, h.at + (out.normalized() * push if out.length() > 0.01 else Vector3.ZERO))
			sk.set_bone_pose_scale(h.bone, Vector3.ONE * (1.0 + 0.10 * smoothstep(0.6, 2.4, bent)))


## The limbs of everybody as capsules in the world: each shades what is near it.
static func gather() -> void:
	caps_a.resize(0)
	caps_b.resize(0)
	for f in all:
		var size: float = f.body.bones.size
		for l: Array in LIMBS:
			var a: Vector3 = f.body.joint(l[0])
			var b: Vector3 = f.body.joint(l[1])
			if caps_a.size() < 32:
				caps_a.append(Vector4(a.x, a.y, a.z, l[2] * size * float(f.info.get("broad", 1.0))))
				caps_b.append(Vector4(b.x, b.y, b.z, 0.0))
	var n: int = caps_a.size()
	while caps_a.size() < 32:
		caps_a.append(Vector4.ZERO)
		caps_b.append(Vector4.ZERO)
	for f in all:
		for m: ShaderMaterial in f.materials.values():
			m.set_shader_parameter("caps_a", caps_a)
			m.set_shader_parameter("caps_b", caps_b)
			m.set_shader_parameter("caps", n)


func _dress(path: String, change: Dictionary) -> void:
	for id: String in SHADERS:
		materials[id] = ShaderMaterial.new()
		materials[id].shader = SHADERS[id]
	var stem := path.get_basename()
	materials.skin.set_shader_parameter("colour", _picture(stem + "_skin.webp"))
	materials.skin.set_shader_parameter("depth", _picture(stem + "_depth.webp"))
	materials.eye.set_shader_parameter("iris", _colour(change.get("eyes", info.eyes)))
	var soft := ShaderMaterial.new()
	soft.shader = SOFT
	materials.hair.next_pass = soft
	materials.soft = soft
	for m: ShaderMaterial in [materials.hair, soft]:
		m.set_shader_parameter("strands", _picture(path.get_base_dir().path_join("strands.webp")))
		m.set_shader_parameter("hair", _colour(change.get("hair", info.hair)))
		m.set_shader_parameter("tips", _colour(change.get("tips", change.get("hair", info.get("tips", info.hair)))))
	var colours := PackedColorArray()
	var kinds := PackedVector4Array()
	var extras := PackedVector4Array()
	for one: Dictionary in info.get("cloth", []):
		colours.append(_colour(change.get(one.name, one.colour)))
		kinds.append(Vector4(WEAVES[one.weave], one.threads, one.rough, one.sheen))
		extras.append(Vector4(one.get("wet", 0.0), one.get("worn", 0.6), one.get("thin", 0.0), one.get("strip", 0.045)))
	while colours.size() < 16:
		colours.append(Color.GRAY)
		kinds.append(Vector4(1, 300, 0.9, 0.2))
		extras.append(Vector4(0, 0.6, 0, 0.045))
	for id: String in ["cloth", "skirt"]:
		materials[id].set_shader_parameter("colours", colours)
		materials[id].set_shader_parameter("kinds", kinds)
		materials[id].set_shader_parameter("extras", extras)
		if info.has("under"):
			materials[id].set_shader_parameter("under", _colour(info.under))
		if info.has("print"):
			materials[id].set_shader_parameter("print_color", _colour(info.print))


static func _colour(from: Variant) -> Color:
	return from if from is Color else Color(from as String)


static func hand(a_body: RigBody3, side: String, shape: String) -> void:
	of(a_body)._asked[0 if side == "l" else 1] = shape
	of(a_body)._process(0.0)


static func face(a_body: RigBody3, shape: String, much: float) -> void:
	var m: MeshInstance3D = of(a_body).meshes.get("face")
	var at: int = m.find_blend_shape_by_name(shape) if m else -1
	if at < 0:
		push_error("RigFlesh: no face shape is called %s; there are %s" % [shape, ", ".join(SHAPES)])
		return
	m.set_blend_shape_value(at, much)


## The legs for the shader of the skirt, and how far its hem lags behind the hips.
func _hang(seconds: float) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var pose: RigPose = body.solved()
	var r: Array = info.get("legs", [0.108, 0.080, 0.080, 0.060])
	for l: Array in [["thigh_l", "knee_l", r[0], r[1]], ["thigh_r", "knee_r", r[0], r[1]], ["knee_l", "foot_l", r[2], r[3]], ["knee_r", "foot_r", r[2], r[3]]]:
		var p: Vector3 = pose.joint(l[0])
		var q: Vector3 = pose.joint(l[1])
		a.append(Vector4(p.x, p.y, p.z, l[2] + 0.016))
		b.append(Vector4(q.x, q.y, q.z, l[3] + 0.016))
	materials.skirt.set_shader_parameter("legs_a", a)
	materials.skirt.set_shader_parameter("legs_b", b)
	if seconds > 0.0:
		var hips: Vector3 = body.joint("hips")
		var at: Vector3 = hips - _hips_were
		_hips_were = hips
		if at.length() < 0.3:
			_swing_speed += (-at / seconds * 0.9 - _swing_speed * 7.0 - _swing * 90.0) * seconds
			_swing += _swing_speed * seconds
			_swing = _swing.limit_length(0.22)
		_clock += seconds
	materials.skirt.set_shader_parameter("swing", body.global_basis.inverse() * _swing if body.is_inside_tree() else Vector3.ZERO)
	materials.skirt.set_shader_parameter("time_", _clock)


func _process(seconds: float) -> void:
	for id in SHARED:
		var v: Variant = body.material.get_shader_parameter(id)
		if v != null:
			for m: ShaderMaterial in materials.values():
				m.set_shader_parameter(id, v)
	for id: String in ["skin", "cloth", "skirt"]:
		materials[id].set_shader_parameter("sweat", sweat)
		materials[id].set_shader_parameter("dust", dust)
	materials.eye.set_shader_parameter("gaze", gaze)
	if body.material.next_pass != _over:                   # a fire around her edge, a frost
		_over = body.material.next_pass
		for id: String in ["skin", "cloth", "skirt", "soft"]:
			materials[id].next_pass = _over
	_close_hands()
	bend()
	if meshes.has("body"):
		_hang(seconds)
	if all.is_empty() or all[0] == self:
		gather()


## The closer the fingers of the clip, the more of a fist.
func _close_hands() -> void:
	var m: MeshInstance3D = meshes.get("hands")
	if m == null:
		return
	for i in 2:
		var bone: int = RigBones.FING_L if i == 0 else RigBones.FING_R
		var closed: float = clampf((body.solved().local[bone].get_angle() - 0.12) / 1.5, 0.0, 1.0)
		for shape in HANDS:
			var much: float = 0.0
			if _asked[i] != "":
				much = 1.0 if shape == _asked[i] else 0.0
			elif shape == "fist":
				much = clampf(closed * 2.0 - 1.0, 0.0, 1.0)
			elif shape == "grip":
				much = 1.0 - absf(closed * 2.0 - 1.0)
			var at: int = m.find_blend_shape_by_name(shape + ("_l" if i == 0 else "_r"))
			if at >= 0:
				m.set_blend_shape_value(at, much)
