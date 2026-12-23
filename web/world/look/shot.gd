extends SceneTree
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	var wide := int(a[1])
	var view := SubViewport.new()
	view.size = Vector2i(wide, wide * 9 / 16)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(view)
	var world: Node3D = load("res://%s.gd" % a[0]).new()
	view.add_child(world)
	var pal := PackedStringArray(a[2].split(",")) if a.size() > 2 and a[2] != "-" else PackedStringArray()
	var lines := a[3] == "x"
	if lines:
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://line.gdshader")
		m.render_priority = 100
		q.material_override = m
		q.extra_cull_margin = 16000
		q.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(q)
	var r := TextureRect.new()
	r.texture = view.get_texture()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if a[3] == "fine" else CanvasItem.TEXTURE_FILTER_NEAREST
	var s := ShaderMaterial.new()
	s.shader = load("res://fine.gdshader")
	if not pal.is_empty():
		var img := Image.create(pal.size(), 1, false, Image.FORMAT_RGB8)
		for i in pal.size(): img.set_pixel(i, 0, Color(pal[i]))
		s.set_shader_parameter("palette", ImageTexture.create_from_image(img))
		s.set_shader_parameter("colors", pal.size())
	if a[3] == "fine":
		view.msaa_3d = Viewport.MSAA_4X
		s.shader = load("res://fine.gdshader")
		r.material = s
	root.add_child(r)
	for i in (10 if a[3] == "fine" else 100): await process_frame
	print("TRI ", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), " CALLS ", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), " TEXMB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0)
	root.get_texture().get_image().save_png("res://shots/%s.png" % a[4])
	quit()
