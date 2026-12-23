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
	"hair": preload("res://kit/rig/flesh/flesh_hair.gdshader"), "cloth": preload("res://kit/rig/flesh/flesh_cloth.gdshader")}
const SOFT: Shader = preload("res://kit/rig/flesh/flesh_hair_soft.gdshader")
const HANDS: Array[String] = ["fist", "grip", "point", "open"]
const SHAPES: Array[String] = ["blink_l", "blink_r", "brow_down", "brow_up", "squint", "jaw_open", "grit", "pain", "shout", "smile"]
const WEAVES: Dictionary = {"plain": 0.0, "cloth": 1.0, "knit": 2.0, "leather": 3.0, "metal": 4.0}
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
	a_body.skeleton.set_meta(&"flesh", f.materials)        # they must live longer than the nets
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
	for one: Dictionary in info.get("cloth", []):
		colours.append(_colour(change.get(one.name, one.colour)))
		kinds.append(Vector4(WEAVES[one.weave], one.threads, one.rough, one.sheen))
	while colours.size() < 8:
		colours.append(Color.GRAY)
		kinds.append(Vector4(1, 300, 0.9, 0.2))
	materials.cloth.set_shader_parameter("colours", colours)
	materials.cloth.set_shader_parameter("kinds", kinds)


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


func _process(_seconds: float) -> void:
	for id in SHARED:
		var v: Variant = body.material.get_shader_parameter(id)
		if v != null:
			for m: ShaderMaterial in materials.values():
				m.set_shader_parameter(id, v)
	for id: String in ["skin", "cloth"]:
		materials[id].set_shader_parameter("sweat", sweat)
		materials[id].set_shader_parameter("dust", dust)
	materials.eye.set_shader_parameter("gaze", gaze)
	if body.material.next_pass != _over:                   # a fire around her edge, a frost
		_over = body.material.next_pass
		for id: String in ["skin", "cloth", "soft"]:
			materials[id].next_pass = _over
	_close_hands()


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
