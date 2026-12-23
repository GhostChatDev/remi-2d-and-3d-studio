class_name RigPaint
extends Node3D
## The painted look on a RigBody3: closed sculpted nets, two painted pictures, light laid on in strokes. A trial for the contest of looks.
##   var body := RigBody3.build(RigPaint.look(path)); RigPaint.wear(body, path)
## Every clip stays as it is. Half-turned helper bones keep elbows, knees, hips and wrists round.

const HANDS: Array[String] = ["fist", "grip", "point", "open", "claw"]
const HELP: Array = [["half_elbow", RigBones.UARM_L, RigBones.FARM_L, 1.0], ["half_knee", RigBones.THIGH_L, RigBones.SHIN_L, -1.0], ["half_wrist", RigBones.FARM_L, RigBones.HAND_L, 0.0],
	["half_shoulder", RigBones.CLAV_L, RigBones.UARM_L, 0.0], ["half_hip", RigBones.HIPS, RigBones.THIGH_L, 0.0], ["half_ankle", RigBones.SHIN_L, RigBones.FOOT_L, 0.0]]
const SHARED: Array[StringName] = [&"flash", &"flash_color"]

var body: RigBody3
var info: Dictionary = {}
var meshes: Dictionary[String, MeshInstance3D] = {}
var materials: Dictionary[String, ShaderMaterial] = {}
var gaze := Vector2.ZERO
var sway: PaintSway
var _asked: Array[String] = ["", ""]
var _help: Array = []                 ## [bone in the skeleton, upper, lower, side of the outer bend]


static func look(path: String) -> Dictionary:
	return RigFlesh.look(path)


static func of(a_body: RigBody3) -> RigPaint:
	return a_body.get_node_or_null("Paint") as RigPaint


static func wear(a_body: RigBody3, path: String, clay: bool = false) -> RigPaint:
	var f := RigPaint.new()
	f.name = "Paint"
	f.body = a_body
	var file: Dictionary = RigFlesh._open(path)
	f.info = file.info
	f._bones()
	f.sway = PaintSway.of(f.info, a_body.skeleton)
	f._dress(path, clay)
	a_body.add_child(f)
	a_body.skin.visible = false
	for from: Dictionary in file.parts:
		if String(from.name).ends_with("_light"):
			continue
		var m := MeshInstance3D.new()
		m.name = String(from.name)
		m.mesh = from.mesh
		m.custom_aabb = a_body.skin.custom_aabb
		a_body.skeleton.add_child(m)
		m.skin = from.skin
		m.skeleton = NodePath("..")
		f.meshes[String(m.name)] = m
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, f.materials.get(m.mesh.surface_get_name(i), f.materials.skin))
	f.follow()
	return f


func _bones() -> void:
	var s: Skeleton3D = body.skeleton
	for side in 2:
		for h: Array in HELP:
			var low: int = h[2] + (4 if side == 1 and h[2] >= RigBones.THIGH_L else 7 if side == 1 else 0)
			var up: int = h[1] if h[1] == RigBones.HIPS else h[1] + (4 if side == 1 and h[1] >= RigBones.THIGH_L else 7 if side == 1 else 0)
			var i: int = s.add_bone("%s_%s" % [h[0], "l" if side == 0 else "r"])
			s.set_bone_rest(i, Transform3D(Basis.IDENTITY, body.bones.rest[low]))
			_help.append([i, up, low, h[3]])


func _dress(path: String, clay: bool) -> void:
	if clay:
		for id: String in ["skin", "eye", "wear"]:
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			m.shader.code = "shader_type spatial; void fragment(){ ALBEDO = vec3(0.55,0.47,0.42); ROUGHNESS = 0.75; SPECULAR = 0.3; }"
			materials[id] = m
		return
	var stem := path.get_basename()
	for id: String in ["skin", "wear"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://kit/rig/paint/paint_%s.gdshader" % ("body" if id == "skin" else "wear"))
		m.set_shader_parameter("colour", RigFlesh._picture("%s_%s.webp" % [stem, id]))
		m.set_shader_parameter("touch", RigFlesh._picture("%s_%s2.webp" % [stem, id]))
		m.set_shader_parameter("slope", RigFlesh._picture("%s_%s3.webp" % [stem, id]))
		m.set_shader_parameter("flesh", 1.0 if id == "skin" else 0.0)
		materials[id] = m
	materials.eye = ShaderMaterial.new()
	materials.eye.shader = load("res://kit/rig/paint/paint_eye.gdshader")
	materials.eye.set_shader_parameter("iris", Color(info.eyes as String))


func put(id: StringName, value: Variant) -> void:
	for m: ShaderMaterial in materials.values():
		m.set_shader_parameter(id, value)


static func hand(a_body: RigBody3, side: String, shape: String) -> void:
	of(a_body)._asked[0 if side == "l" else 1] = shape


static func face(a_body: RigBody3, shape: String, much: float) -> void:
	var m: MeshInstance3D = of(a_body).meshes.get("face")
	var at: int = m.find_blend_shape_by_name(shape) if m else -1
	if at >= 0:
		m.set_blend_shape_value(at, much)


func _process(_seconds: float) -> void:
	follow()


## After body.pose(): helper bones, hands, eyes.
func follow() -> void:
	var pose: RigPose = body.solved()
	var s: Skeleton3D = body.skeleton
	for h: Array in _help:
		var a := pose.turn[h[1]].get_rotation_quaternion()
		var b := pose.turn[h[2]].get_rotation_quaternion()
		var half: Quaternion = a.slerp(b, 0.5)
		var at: Vector3 = pose.place[h[2]]
		var big := Vector3.ONE
		if h[3] != 0.0:                                    # the outside of a bent joint: bone stands out there
			var bent: float = a.angle_to(b)
			var k: float = clampf(1.0 / maxf(cos(minf(bent, 2.4) * 0.5), 0.55), 1.0, 1.8) - 1.0
			big.z = 1.0 + 0.42 * k
			big.y = 1.0 + 0.10 * k
			at += Basis(half) * Vector3(0, 0, h[3]) * 0.016 * k * body.bones.size
		s.set_bone_pose(h[0], Transform3D(Basis(half).scaled_local(big), at))
	sway.step(pose, s, body.global_transform if body.is_inside_tree() else body.transform)
	if sway.ring:
		materials.wear.set_shader_parameter("leg", sway.leg)
		materials.wear.set_shader_parameter("hip_turn", sway.hip_turn)
		materials.wear.set_shader_parameter("legs", 1.0)
	for id in SHARED:
		var v: Variant = body.material.get_shader_parameter(id)
		if v != null:
			put(id, v)
	if materials.has("eye"):
		materials.eye.set_shader_parameter("gaze", gaze)
	_close_hands()


func _close_hands() -> void:
	var m: MeshInstance3D = meshes.get("hands")
	if m == null:
		return
	for i in 2:
		var bone: int = RigBones.FING_L if i == 0 else RigBones.FING_R
		var closed: float = clampf((body.solved().local[bone].get_angle() - 0.12) / 1.12, 0.0, 1.0)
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
