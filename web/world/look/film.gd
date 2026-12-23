extends SceneTree
## A short walk as single pictures, to judge flicker:  -s film.gd -- <scene> <width> <name> [frames]
## PATH_FROM="x,y,z,to_x,to_y,to_z,angle"  STEP="x,y,z" metres for each picture. Writes shots/film_<name>/000.png ...
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var wide := int(a[1]); var view := SubViewport.new(); view.size = Vector2i(wide, wide * 9 / 16); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_4X; view.mesh_lod_threshold = 2.0; root.add_child(view)
	var world: Node3D = (load("res://%s.gd" % a[0]) as Script).new(); view.add_child(world)
	var r := TextureRect.new(); r.texture = view.get_texture(); r.set_anchors_preset(Control.PRESET_FULL_RECT); var s := ShaderMaterial.new(); s.shader = load("res://fine.gdshader"); r.material = s; root.add_child(r)
	var c := OS.get_environment("PATH_FROM").split_floats(","); var d := OS.get_environment("STEP").split_floats(","); var cam := view.get_camera_3d(); cam.fov = c[6]; var folder := "res://shots/film_%s" % a[2]; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)); var step := Vector3(d[0], d[1], d[2])
	for i in int(a[3]) + 4:
		var at := Vector3(c[0], c[1], c[2]) + step * maxi(0, i - 4); cam.look_at_from_position(at, Vector3(c[3], c[4], c[5]) + step * maxi(0, i - 4)); await process_frame
		if i >= 4: root.get_texture().get_image().save_png("%s/%03d.png" % [folder, i - 4])
	quit()
