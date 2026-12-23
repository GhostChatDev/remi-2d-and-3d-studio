extends TestKit
## A person of flesh on a body of the kit. The person of this test is three small nets, written to a file and read back, with its bones in another order.

const NAME := "flesh_test"
var dir: String = OS.get_user_data_dir().path_join("flesh_test")


func run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(NAME + ".glb")
	check(_write(path), "a small person is written and has two pictures")
	var look := RigFlesh.look(path)
	check(is_equal_approx(look.get("height", 0.0), 1.9), "look() gives the numbers of her own bones: %s" % look)
	var body := RigBody3.build(look)
	root.add_child(body)
	var flesh := RigFlesh.wear(body, path, {"cloth": "ff0000"})
	check(not body.skin.visible and flesh.meshes.size() == 3, "the plain body is hidden, face, hands and body are there: %s" % [flesh.meshes.keys()])
	check((flesh.materials.cloth.get_shader_parameter("colours") as PackedColorArray)[0] == Color.RED, "a piece of cloth takes another colour by its name")
	var worst: float = 0.0
	for id in ["guard_idle", "hook", "kick", "down"]:
		if not id in RigClips.names():
			continue
		body.snap(id, RigClips.find(id).phases.keys()[0] if "phases" in RigClips.find(id) else "loop", 0.0)
		worst = maxf(worst, _far(body, flesh))
	check(worst < 0.002, "her hand is where the hand of the plain body is, in every clip: %.4f m off" % worst)
	_hands(body, flesh)
	_shared(body, flesh)
	body.free()
	body = RigBody3.build(look)
	root.add_child(body)
	flesh = RigFlesh.wear(body, path, {"light": true})
	check(flesh.meshes.size() == 1 and flesh.meshes.has("body"), "light: the nets for phones instead, here only a body")
	body.free()


## The middle of the ring as the bones carry it, against the hand of the plain body.
func _far(body: RigBody3, flesh: RigFlesh) -> float:
	var m := flesh.meshes.body
	var a: Array = m.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var middle := Vector3.ZERO
	for i in points.size():
		for k in 4:
			var bind: int = a[Mesh.ARRAY_BONES][i * 4 + k]
			var bone: int = body.skeleton.find_bone(m.skin.get_bind_name(bind))
			middle += body.skeleton.get_bone_global_pose(bone) * m.skin.get_bind_pose(bind) * points[i] * (a[Mesh.ARRAY_WEIGHTS][i * 4 + k] / points.size())
	return (body.skeleton.global_transform * middle).distance_to(body.global_transform * body.solved().place[RigBones.HAND_R])


func _hands(body: RigBody3, flesh: RigFlesh) -> void:
	var m := flesh.meshes.hands
	var fist := m.find_blend_shape_by_name("fist_r")
	RigFlesh.hand(body, "r", "fist")
	check(m.get_blend_shape_value(fist) == 1.0 and m.get_blend_shape_value(m.find_blend_shape_by_name("open_r")) == 0.0, "hand(): a fist")
	RigFlesh.hand(body, "r", "open")
	check(m.get_blend_shape_value(fist) == 0.0 and m.get_blend_shape_value(m.find_blend_shape_by_name("open_r")) == 1.0, "and an open hand")
	RigFlesh.hand(body, "r", "")
	body.snap("guard_idle", "loop", 0.0)
	flesh._process(0.0)
	check(m.get_blend_shape_value(fist) > 0.9, "left to the clip, a guard closes it: %.2f" % m.get_blend_shape_value(fist))
	RigFlesh.face(body, "shout", 0.7)
	check(is_equal_approx(flesh.meshes.face.get_blend_shape_value(flesh.meshes.face.find_blend_shape_by_name("shout")), 0.7), "face(): she shouts")


func _shared(body: RigBody3, flesh: RigFlesh) -> void:
	body.material.set_shader_parameter("flash", 0.6)
	var fire := ShaderMaterial.new()
	fire.shader = RigFlesh.SOFT
	body.material.next_pass = fire
	flesh.sweat = 0.8
	flesh._process(0.0)
	check(flesh.materials.skin.get_shader_parameter("flash") == 0.6 and flesh.materials.hair.get_shader_parameter("flash") == 0.6, "a flash on the plain material shows on skin and hair")
	check(flesh.materials.skin.next_pass == body.material.next_pass and flesh.materials.hair.next_pass == flesh.materials.soft, "a second pass comes along, the soft hair stays")
	check(flesh.materials.skin.get_shader_parameter("sweat") == 0.8, "sweat is one number")
	body.material.next_pass = null
	flesh._process(0.0)
	check(flesh.materials.skin.next_pass == null, "and goes again")


## Two rings around the hand, bound to it alone; every second bone of the file stands at another place than ours.
func _write(path: String) -> bool:
	var bones := RigBones.make({"height": 1.9})
	var top := Node3D.new()
	top.name = NAME
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	top.add_child(skeleton)
	skeleton.owner = top
	var order: Array = range(RigBones.NAMES.size())
	order.reverse()
	for i: int in order:
		skeleton.add_bone(RigBones.NAMES[i])
	for k in order.size():
		skeleton.set_bone_rest(k, Transform3D(Basis.IDENTITY, bones.rest[order[k]]))
	skeleton.reset_bone_poses()
	for part: Array in [["face", RigFlesh.SHAPES], ["hands", ["fist_l", "fist_r", "grip_l", "grip_r", "point_l", "point_r", "open_l", "open_r"]], ["body", []], ["body_light", []]]:
		var m := MeshInstance3D.new()
		m.name = part[0]
		m.mesh = _ring(bones.rest[RigBones.HAND_R], order.find(RigBones.HAND_R), part[1])
		m.set_meta("extras", {})
		skeleton.add_child(m)
		m.owner = top
		m.skin = skeleton.create_skin_from_rest_transforms()
		m.skeleton = NodePath("..")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_scene(top, state) != OK or doc.write_to_filesystem(state, path) != OK:
		return false
	top.free()
	_info(path, {"look": {"height": 1.9}, "eyes": "336699", "hair": "221100", "tips": "443322", "cloth": [{"name": "cloth", "colour": "888888", "weave": "knit", "threads": 200, "rough": 0.9, "sheen": 0.2}]})
	for word in ["_skin", "_depth"]:
		Image.create(8, 8, false, Image.FORMAT_RGB8).save_webp(path.get_basename() + word + ".webp")
	return Image.create(8, 8, false, Image.FORMAT_RGBA8).save_webp(path.get_base_dir().path_join("strands.webp")) == OK


func _ring(at: Vector3, bone: int, shapes: Array) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var joints := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tris := PackedInt32Array()
	for i in 8:
		var out := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
		points.append(at + out * 0.05)
		normals.append(out)
		joints.append_array([bone, 0, 0, 0])
		weights.append_array([1, 0, 0, 0])
		if i > 1:
			tris.append_array([0, i - 1, i])
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_BONES] = joints
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	var moved: Array = []
	for id: String in shapes:
		mesh.add_blend_shape(id)
		var b: Array = [points.duplicate(), normals.duplicate(), null]
		moved.append(b)
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, moved)
	var material := StandardMaterial3D.new()
	material.resource_name = "skin"
	mesh.surface_set_material(0, material)
	return mesh


## Writes what the tool says about a person into the file, on its first node.
func _info(path: String, info: Dictionary) -> void:
	var raw := FileAccess.get_file_as_bytes(path)
	var size := raw.decode_u32(12)
	var text: Dictionary = JSON.parse_string(raw.slice(20, 20 + size).get_string_from_utf8())
	text.nodes[int(text.scenes[0].nodes[0])]["extras"] = info
	var said := JSON.stringify(text).to_utf8_buffer()
	while said.size() % 4 != 0:
		said.append(32)
	var out := raw.slice(0, 20)
	out.append_array(said)
	out.append_array(raw.slice(20 + size))
	out.encode_u32(8, out.size())
	out.encode_u32(12, said.size())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(out)
