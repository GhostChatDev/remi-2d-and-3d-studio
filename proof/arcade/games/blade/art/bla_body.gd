class_name BlaBody
extends Node3D
## A person of the rig kit with things of this game on it: hammers, wings, lamps, shields. Only used to bake the sheets.
## A look (BlaLooks.ALL) may have "gear": pieces that hang on a bone:
##   {"bone": "chest", "box": half size m, "at": m, "turn": degrees, "color": "#..", "glow": 0..1, "tip": 1.0}     "ball" instead of "box" for a round one
## "grip": true: `at` is counted from the fist, -Z runs out of it on the thumb side, as a blade does.

var rig: RigBody3
var _now: String = ""


static func build(look: Dictionary) -> BlaBody:
	var b := BlaBody.new()
	b.rig = RigBody3.build(look)
	b.add_child(b.rig)
	var by_bone: Dictionary = {}
	for g: Dictionary in look.get("gear", []):
		by_bone.get_or_add([g.bone, g.get("grip", false)], []).append(g)
	for key: Array in by_bone:
		var hook := BoneAttachment3D.new()
		b.rig.skeleton.add_child(hook)
		hook.bone_idx = RigBones.NAMES.find(key[0])
		hook.add_child(_piece(by_bone[key], key[1], b.rig.bones.hand))
	return b


static func _piece(list: Array, grip: bool, hand: float) -> MeshInstance3D:
	var m := RigMesh.new()
	for g: Dictionary in list:
		var turn: Vector3 = g.get("turn", Vector3.ZERO)
		var basis_ := Basis.from_euler(turn * (PI / 180.0))
		var colour := Color(g.color as String)
		if g.has("ball"):
			m.ball(g.get("at", Vector3.ZERO), g.ball, colour, 0, 10, 6, g.get("glow", 0.0), basis_)
		else:
			m.box(g.get("at", Vector3.ZERO), g.box, colour, 0, basis_, g.get("tip", 1.0), g.get("glow", 0.0))
	m.bones.clear()
	m.weights.clear()
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.verts
	a[Mesh.ARRAY_NORMAL] = m.normals()
	a[Mesh.ARRAY_COLOR] = m.colors
	a[Mesh.ARRAY_TEX_UV] = m.uv
	a[Mesh.ARRAY_INDEX] = m.index
	var out := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = RigBody3.SHADER
	out.material_override = mat
	if grip:                              # the same place in the fist as RigProp
		var palm := Vector3(-cos(deg_to_rad(RigBones.ARM_REST_DEG)), -sin(deg_to_rad(RigBones.ARM_REST_DEG)), 0)
		var d := RigBones.arm_dir(1.0)
		out.transform = Transform3D(Basis(palm, d, Vector3.BACK).orthonormalized(), (d * 0.088 + palm * 0.030) * hand)
	return out


func snap(clip: String, phase: String, t: float) -> void:
	rig.snap(clip, phase, t)


func key_places(clip: String, phase: String, n: int) -> PackedFloat32Array:
	return rig.key_places(clip, phase, n)


func joint(id: String) -> Vector3:
	return rig.joint(id)


func hold(kind: String, color: Color = Color(0.85, 0.90, 0.98)) -> void:
	rig.hold(kind, color)
