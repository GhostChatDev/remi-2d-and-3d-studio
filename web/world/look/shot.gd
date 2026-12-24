extends SceneTree
## Renders one scene script to shots/<name>.png and prints what it costs:  -s shot.gd -- <scene> <width> <name> [frames]
## VIEWS="left:x,y,z,to_x,to_y,to_z,angle;right:..." takes several pictures in one go: shots/<name>_left.png ...
func _initialize() -> void: go.call_deferred()
func cost(v: Viewport, kind: int) -> Array: return [v.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), v.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)]
func go() -> void:
	var a := OS.get_cmdline_user_args(); var wide := int(a[1]); var view := SubViewport.new(); view.size = Vector2i(wide, wide * 9 / 16); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_DISABLED if OS.has_environment("NOMSAA") else Viewport.MSAA_4X; view.mesh_lod_threshold = float(OS.get_environment("LOD")) if OS.has_environment("LOD") else 2.0; root.add_child(view)
	for i in 3: await process_frame
	print("EMPTY TEXMB ", snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1))
	var script: Script = load("res://%s.gd" % a[0])
	if script == null or not script.can_instantiate(): print("ERROR: scene does not load"); quit(1); return
	var world: Node3D = script.new(); view.add_child(world)
	var r := TextureRect.new(); r.texture = view.get_texture(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.stretch_mode = TextureRect.STRETCH_SCALE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; var s := ShaderMaterial.new(); s.shader = load("res://fine.gdshader"); r.material = s; root.add_child(r)
	var frames := int(a[3]) if a.size() > 3 else 10
	for one: String in OS.get_environment("VIEWS").split(";"):
		var n: String = a[2]
		if one != "":
			var c := one.get_slice(":", 1).split_floats(","); n += "_" + one.get_slice(":", 0); var cam := view.get_camera_3d(); cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5])); cam.fov = c[6]
		for i in frames: await process_frame
		tell(view, n); root.get_texture().get_image().save_png("res://shots/%s.png" % n); frames = 3
	quit()
## The sum counts everything the card has to draw: what is seen, what the mirror sees and what the sun's shadow needs. (The engine does not count the calls of the shadow in this renderer.)
func tell(view: Viewport, n: String) -> void:
	var seen := 0; var shade := 0; var calls := 0; var views: Array = [view] + view.find_children("*", "SubViewport", true, false)
	for v: Viewport in views:
		var c := cost(v, Viewport.RENDER_INFO_TYPE_VISIBLE); var d := cost(v, Viewport.RENDER_INFO_TYPE_SHADOW); seen += c[0]; calls += c[1]; shade += d[0]
		if views.size() > 1: print("VIEW ", v.name, " seen ", c, " shadow ", d)
	print("TRI ", n, " seen ", seen, " + shadow ", shade, " = ", seen + shade, " CALLS ", calls, " TEXMB ", snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1), " BUFMB ", snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, 0.1))
