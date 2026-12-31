extends SceneTree
## Shows a body from several sides, with one light, as a picture.   -- file=.. out=.. moves=idle,run:0.3 turns=0,40,90,180 wide=0.95 zoom=1.12 at=0.5
const FACET := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform bool has_skin = false;
void fragment() {
	vec3 c = has_skin ? texture(skin, UV).rgb : mix(COLOR.rgb * 12.92, 1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, COLOR.rgb));
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); if (n.z < 0.0) n = -n;
	float key = max(dot(n, normalize(vec3(-0.45, 0.62, 0.64))), 0.0);
	float sky = n.y * 0.5 + 0.5;
	float rim = pow(1.0 - max(n.z, 0.0), 3.0) * max(n.x, 0.0);
	vec3 light = vec3(1.08, 1.0, 0.9) * key * 0.92 + mix(vec3(0.30, 0.25, 0.30), vec3(0.42, 0.47, 0.56), sky) + vec3(0.35, 0.45, 0.6) * rim * 0.5;
	ALBEDO = c * light;
}"
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var w := {"moves": "idle", "turns": "0,40,90,180", "px": "620", "back": "eef4f7"}
	for a in OS.get_cmdline_user_args(): w[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(w.file, st) != OK: push_error("no body in " + w.file); quit(1); return
	var body := doc.generate_scene(st) as Node3D
	var turns: PackedStringArray = w.turns.split(","); var moves: PackedStringArray = w.moves.split(","); var px := int(w.px)
	var v := SubViewport.new(); v.size = Vector2i(int(px * float(w.get("wide", "0.62"))), px); v.msaa_3d = Viewport.MSAA_8X; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(w.back); v.add_child(e)
	v.add_child(body)
	var sh := Shader.new(); sh.code = FACET
	var plain: bool = w.get("light", "facet") == "facet"
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as BaseMaterial3D; var now := ShaderMaterial.new(); now.shader = sh
			if was != null and was.albedo_texture != null: now.set_shader_parameter("skin", was.albedo_texture); now.set_shader_parameter("has_skin", true)
			if plain: m.set_surface_override_material(i, now)
	var pl: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]; pl.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var box := AABB()
	pl.play("idle"); pl.seek(0.0, true)
	for i in 3: await process_frame
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false): var o := m.global_transform * m.bake_mesh_from_current_skeleton_pose().get_aabb(); box = o if box.size == Vector3.ZERO else box.merge(o)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = box.size.y * float(w.get("zoom", "1.12")); v.add_child(cam); cam.make_current()
	var out := Image.create_empty(v.size.x * turns.size(), px * moves.size(), false, Image.FORMAT_RGBA8)
	for y in moves.size():
		pl.play(moves[y].get_slice(":", 0)); pl.seek(float(moves[y].get_slice(":", 1)) * pl.current_animation_length if ":" in moves[y] else 0.0, true)
		for x in turns.size():
			var a := deg_to_rad(float(turns[x])); var mid := Vector3(box.get_center().x, box.position.y + box.size.y * float(w.get("at", "0.5")), box.get_center().z)
			cam.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, deg_to_rad(-6)); cam.position = mid + cam.basis.z * box.size.y * 4.0
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); out.blit_rect(im, Rect2i(Vector2i.ZERO, v.size), Vector2i(v.size.x * x, px * y))
	out.save_png(w.out); quit()
