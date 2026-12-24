extends SceneTree
## Tries each of Godot's own tools in one scene, one after the other: how much does the picture change, what does it cost?  -s tools.gd -- <scene> <width> [air|shape]
## The time is that of the processor drawing (no graphics card here): only good to compare the lines with each other.
var view: SubViewport
var world: Node3D
var first: Image
func _initialize() -> void: go.call_deferred()
func snap(n: String) -> Image:
	for i in 2: await process_frame
	var t := Time.get_ticks_usec()
	for i in 2: await process_frame
	var ms := (Time.get_ticks_usec() - t) / 2000.0; var im := view.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var d := 0.0
	if first: var a := first.get_data(); var b := im.get_data(); for i in range(0, a.size(), 7): d += absi(a[i] - b[i])
	d /= im.get_data().size() / 7.0
	print("TOOL %-26s change %6.2f of 255   %7.0f ms   seen %d calls %d   shadow %d   pictures %.1f MB" % [n, d, ms, view.get_render_info(0, 1), view.get_render_info(0, 2), view.get_render_info(1, 1), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0]); im.save_png("res://shots/tool_%s.png" % n.replace(" ", "_")); return im
func go() -> void:
	var a := OS.get_cmdline_user_args(); view = SubViewport.new(); view.size = Vector2i(int(a[1]), int(a[1]) * 9 / 16); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_4X; view.mesh_lod_threshold = 2.0; root.add_child(view); world = (load("res://%s.gd" % a[0]) as Script).new(); view.add_child(world); Engine.time_scale = 0.0
	if world.has_node("water"): world.get_node("water").visible = false      # it moves, and would hide small changes
	var e: Environment = world.env; var s: DirectionalLight3D = world.sun; first = null; await snap("warm up"); first = await snap("as it is"); await snap("nothing changed")
	if a.size() > 2 and a[2] == "shape": await shape(s); quit(); return
	e.ssao_enabled = true; e.ssao_radius = 1.5; e.ssao_intensity = 3.0; e.ssao_light_affect = 0.3; await snap("SSAO on"); e.ssao_enabled = false
	e.ssil_enabled = true; await snap("SSIL on"); e.ssil_enabled = false; e.ssr_enabled = true; await snap("SSR on"); e.ssr_enabled = false; e.sdfgi_enabled = true; await snap("SDFGI on"); e.sdfgi_enabled = false; e.volumetric_fog_enabled = true; await snap("volumetric fog on"); e.volumetric_fog_enabled = false
	e.glow_enabled = false; await snap("glow off"); e.glow_enabled = true
	var g := GradientTexture1D.new(); g.gradient = Gradient.new(); g.gradient.colors = PackedColorArray([Color(0.02, 0.03, 0.06), Color(1.0, 0.97, 0.90)]); e.adjustment_enabled = true; e.adjustment_color_correction = g; await snap("colour table on"); e.adjustment_color_correction = null; e.adjustment_contrast = 1.1; e.adjustment_saturation = 1.1; await snap("adjustment 1.1 1.1"); e.adjustment_enabled = false
	e.fog_height = 6.0; e.fog_height_density = 0.12; await snap("fog by height on"); e.fog_height_density = 0.0; e.fog_enabled = false; await snap("fog off"); e.fog_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; await snap("one shadow split"); s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; await snap("four shadow splits"); s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for q in [2048, 3072]: RenderingServer.directional_shadow_atlas_set_size(q, true); await snap("shadow picture %d" % q)
	RenderingServer.directional_shadow_atlas_set_size(4096, true); await snap("shadow picture 4096"); s.light_angular_distance = 3.0; await snap("soft sun (angular size 3)"); s.light_angular_distance = 0.6; s.shadow_enabled = false; await snap("shadow off"); s.shadow_enabled = true
	for q in [0, 2, 5]: RenderingServer.directional_soft_shadow_filter_set_quality(q); await snap("shadow filter %d" % q)
	RenderingServer.directional_soft_shadow_filter_set_quality(3)
	for q in [[0, "MSAA off"], [1, "MSAA 2x"], [3, "MSAA 8x"]]: view.msaa_3d = q[0]; await snap(q[1])
	view.msaa_3d = Viewport.MSAA_DISABLED; view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; await snap("FXAA alone"); view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; await snap("SMAA alone"); view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; view.msaa_3d = Viewport.MSAA_4X
	view.scaling_3d_scale = 0.75; await snap("scale 0.75"); view.scaling_3d_scale = 1.0
	quit()
func shape(_s: DirectionalLight3D) -> void:
	for p in world.find_children("*", "ReflectionProbe", true, false): p.visible = false
	await snap("mirror probe off")
	for p in world.find_children("*", "ReflectionProbe", true, false): p.visible = true
	for q in [0.0, 1.0, 4.0, 8.0]: view.mesh_lod_threshold = q; await snap("LOD threshold %d" % q)
	view.mesh_lod_threshold = 2.0
	for b: Array in [[Vector3(-17, 7, -37), Vector3(13, 13, 50)], [Vector3(16, 6, -37), Vector3(12, 12, 50)], [Vector3(24, 6, -20), Vector3(28, 11, 15)], [Vector3(-26, 7, -19), Vector3(30, 13, 13)]]: var o := OccluderInstance3D.new(); var x := BoxOccluder3D.new(); x.size = b[1]; o.occluder = x; o.position = b[0]; world.add_child(o)
	view.use_occlusion_culling = true; await snap("occluders on")
