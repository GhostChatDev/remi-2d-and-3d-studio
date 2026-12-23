class_name FloorMirror extends SubViewport
## The true picture of the world as a flat floor mirrors it: water, or a street after the rain. A second camera looks from below the floor.
## Costs one more drawing of what it sees, so it is small, has no shadows and sees neither the ground (layer 2) nor small things (layer 3).
var eye: Camera3D
var from: Camera3D
var height := 0.0
var soft: SubViewport
static func make(parent: Node3D, cam: Camera3D, floor_height: float, wide: int, air: Environment) -> FloorMirror:
	var m := FloorMirror.new(); m.name = "mirror"; m.from = cam; m.height = floor_height; m.size = Vector2i(wide, wide * 9 / 16); m.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.use_hdr_2d = true; m.msaa_3d = Viewport.MSAA_DISABLED; m.positional_shadow_atlas_size = 0; m.mesh_lod_threshold = 6.0
	m.eye = Camera3D.new(); m.eye.cull_mask = 1; var e: Environment = air.duplicate(); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.tonemap_exposure = 1.0; e.glow_enabled = false; e.adjustment_enabled = false; m.eye.environment = e; m.add_child(m.eye); parent.add_child(m); m.follow(); return m
func _process(_d: float) -> void: follow()
func follow() -> void:
	var b := from.global_basis; var o := from.global_position; var f := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	eye.global_transform = Transform3D(Basis(f.call(b.x), -f.call(b.y), f.call(b.z)), Vector3(o.x, 2.0 * height - o.y, o.z)); eye.fov = from.fov; eye.near = from.near; eye.far = from.far
## A second, small picture, smeared as a rough wet road does it.
func smeared() -> ViewportTexture:
	if soft == null:
		soft = SubViewport.new(); soft.name = "smeared"; soft.disable_3d = true; soft.size = Vector2i(320, 180); soft.use_hdr_2d = true; soft.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_sibling(soft)
		var r := TextureRect.new(); r.texture = get_texture(); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.size = soft.size; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; var m := ShaderMaterial.new(); m.shader = load("res://look/smear.gdshader"); r.material = m; soft.add_child(r)
	return soft.get_texture()
