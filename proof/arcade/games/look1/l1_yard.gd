class_name L1Yard
extends Node3D
## The kiln yard: trodden earth, a wall of old brick with fire behind its arches, people who watch, dust in the air.
## The far part is a picture of half size that a lens blurs (l1_lens); it costs little and lets the fighters stand out.
##   var yard := L1Yard.new(); add_child(yard); yard.dress(RigFlesh.of(body)); each step: yard.step(camera, seconds)

const HERE: String = "res://games/look1/"
const BULBS: Array[Vector3] = [Vector3(-5.6, 3.35, -5.6), Vector3(-4.1, 3.02, -5.5), Vector3(-2.6, 2.90, -5.4), Vector3(-1.1, 3.0, -5.4), Vector3(0.6, 3.36, -5.5), Vector3(2.2, 3.05, -5.4), Vector3(3.7, 2.92, -5.4), Vector3(5.2, 3.08, -5.5), Vector3(6.6, 3.4, -5.6)]

var rig: Dictionary = {
	"key_way": Vector3(-0.58, 0.60, 0.55), "key_color": Vector3(3.5, 2.80, 2.05),
	"rim_a_way": Vector3(0.70, 0.42, -0.58), "rim_a_color": Vector3(1.0, 2.2, 4.1),
	"rim_b_way": Vector3(-0.66, 0.16, -0.74), "rim_b_color": Vector3(3.6, 1.30, 0.36),
	"sky_color": Vector3(0.115, 0.165, 0.26), "floor_color": Vector3(0.20, 0.115, 0.065), "back_color": Vector3(0.80, 0.34, 0.13), "exposure": 0.36}
var sun: DirectionalLight3D
var ground: ShaderMaterial
var clock: float = 0.0
var bare: bool = false
var far_view: SubViewport
var far_eye: Camera3D
var lens: MeshInstance3D
var _mats: Array[ShaderMaterial] = []       ## what gets the light and the clock
var air: Node3D


## bare: only the ground and the light, to look at a person.
func _init(a_bare: bool = false) -> void:
	bare = a_bare
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 3.5
	sun.shadow_blur = 1.3
	add_child(sun)
	add_child(_world(Color.BLACK))
	ground = _mat("l1_ground.gdshader")
	ground.set_shader_parameter("earth", picture(HERE + "art/earth.webp"))
	ground.set_shader_parameter("relief", picture(HERE + "art/relief.png"))
	add_child(_plane(ground, Vector2(16, 9), Vector3(0, 0, 1.5)))
	_far()
	_air()
	light({})


func _ready() -> void:
	if not bare:
		_crowd()
	light({})


func _world(back: Color) -> WorldEnvironment:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	world.environment = e
	e.background_mode = Environment.BG_COLOR
	e.background_color = back
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.BLACK
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return world


func _mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(HERE + file)
	_mats.append(m)
	return m


func _plane(m: Material, size: Vector2, at: Vector3) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	o.mesh = plane
	o.material_override = m
	o.position = at
	return o


func _card(m: Material, size: Vector2, at: Vector3) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	o.mesh = q
	o.material_override = m
	o.position = at
	return o


func _far() -> void:
	far_view = SubViewport.new()
	far_view.own_world_3d = true
	far_view.size = Vector2i(960, 540)
	far_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(far_view)
	far_view.add_child(_world(Color("2b3038")))
	far_eye = Camera3D.new()
	far_view.add_child(far_eye)
	far_view.add_child(_card(_mat("l1_sky.gdshader"), Vector2(70, 34), Vector3(0, 12, -24)))
	var wall := _mat("l1_wall.gdshader")
	wall.set_shader_parameter("bricks", picture(HERE + "art/brick.webp"))
	wall.set_shader_parameter("bricks_h", picture(HERE + "art/brick_h.png"))
	far_view.add_child(_card(wall, Vector2(21, 4.0), Vector3(0.4, 2.0, -6.6)))
	var earth := _mat("l1_far_ground.gdshader")
	earth.set_shader_parameter("earth", picture(HERE + "art/earth.webp"))
	far_view.add_child(_plane(earth, Vector2(40, 34), Vector3(0, 0, -7)))
	if not bare:
		_props()
	lens = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	lens.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load(HERE + "l1_lens.gdshader")
	m.set_shader_parameter("far_view", far_view.get_texture())
	lens.material_override = m
	lens.extra_cull_margin = 1000.0
	add_child(lens)
	ground.set_shader_parameter("far_view", far_view.get_texture())


## Posts, a cable with lamps, stacks of brick, barrels: a few boxes and drums in one mesh.
func _props() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := func(size: Vector3, at: Vector3, turn: float) -> void:
		var b := BoxMesh.new()
		b.size = size
		st.append_from(b, 0, Transform3D(Basis(Vector3.UP, turn), at))
	var drum := func(r: float, high: float, at: Vector3) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r * 0.94
		c.height = high
		c.radial_segments = 18
		c.rings = 1
		st.append_from(c, 0, Transform3D(Basis.IDENTITY, at))
	for x: float in [-5.7, 0.6, 6.7]:
		box.call(Vector3(0.16, 3.6, 0.16), Vector3(x, 1.8, -5.7), 0.1)
		box.call(Vector3(0.9, 0.12, 0.12), Vector3(x, 3.35, -5.7), 0.0)
	for k in 26:                                          # bricks that wait
		var row: int = k / 7
		box.call(Vector3(0.34, 0.13, 0.20), Vector3(-7.0 + (k % 7) * 0.36 + 0.12 * (row % 2), 0.07 + row * 0.135, -5.2), 0.05 * sin(k * 2.7))
	for k in 18:
		var row: int = k / 6
		box.call(Vector3(0.34, 0.13, 0.20), Vector3(6.2 + (k % 6) * 0.36 + 0.10 * (row % 2), 0.07 + row * 0.135, -4.9), 0.06 * sin(k * 1.9))
	drum.call(0.33, 0.95, Vector3(2.9, 0.47, -5.9))
	drum.call(0.33, 0.95, Vector3(3.55, 0.47, -5.7))
	drum.call(0.30, 0.90, Vector3(-2.35, 0.45, -5.9))
	for x: float in [-6.4, -3.2, 0.0, 3.2, 6.4]:          # the rail that keeps the people back
		box.call(Vector3(0.10, 1.02, 0.10), Vector3(x, 0.51, -4.0), 0.0)
	for y: float in [0.55, 0.98]:
		box.call(Vector3(13.4, 0.07, 0.05), Vector3(0, y, -3.95), 0.0)
	var o := MeshInstance3D.new()
	o.mesh = st.commit()
	o.material_override = _mat("l1_prop.gdshader")
	far_view.add_child(o)
	var bulbs := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	mm.mesh = ball
	mm.instance_count = BULBS.size()
	for i in BULBS.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, BULBS[i]))
	bulbs.multimesh = mm
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.90, 0.68)
	bulbs.material_override = glow
	far_view.add_child(bulbs)


## The people who watch: four bodies of the kit in four poses, frozen, drawn many times.
func _crowd() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	var names: Array = RigLooks.ALL.keys()
	var poses: Array = [["idle", 0.2], ["talk", 0.3], ["win", 0.4], ["idle", 0.7], ["talk", 0.8]]
	var m := _mat("l1_prop.gdshader")
	m.set_shader_parameter("sway", 1.0)
	m.set_shader_parameter("stuff", Color("6b5443"))
	for k in poses.size():
		var b := RigBody3.build(RigLooks.ALL[names[k % names.size()]])
		far_view.add_child(b)
		b.snap(poses[k][0], "loop", poses[k][1])
		var mesh: Mesh = b.skin.bake_mesh_from_current_skeleton_pose()
		b.free()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = 5
		for i in 5:
			var x: float = -7.0 + (i * 5 + k) * 0.60 + chance.randf_range(-0.12, 0.12)
			var z: float = -4.55 - 0.45 * ((i + k) % 2) + chance.randf_range(-0.1, 0.1)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI + x * -0.07 + chance.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * chance.randf_range(0.93, 1.03)), Vector3(x, 0, z)))
			mm.set_instance_custom_data(i, Color(chance.randf(), chance.randf(), chance.randf()))
		var o := MultiMeshInstance3D.new()
		o.multimesh = mm
		o.material_override = m
		far_view.add_child(o)


func _air() -> void:
	air = Node3D.new()
	add_child(air)
	var chance := RandomNumberGenerator.new()
	chance.seed = 11
	for set_: Array in [[0.0, 9, Color(0.50, 0.33, 0.22, 0.20)], [1.0, 4, Color(1.0, 0.80, 0.55, 0.12)], [2.0, 60, Color(1.0, 0.78, 0.50, 0.75)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = set_[1]
		for i: int in set_[1]:
			var t := Transform3D.IDENTITY
			if set_[0] < 0.5:
				t = Transform3D(Basis.IDENTITY.scaled(Vector3(chance.randf_range(3.0, 5.0), chance.randf_range(1.0, 1.7), 1)), Vector3(-5.0 + i * 1.25, chance.randf_range(0.15, 0.55), chance.randf_range(-3.2, -1.2)))
			elif set_[0] < 1.5:
				t = Transform3D(Basis(Vector3.BACK, -0.80 + 0.05 * i).scaled(Vector3(1.0 + 0.4 * i, 8.0, 1)), Vector3(-3.4 + i * 1.7, 2.0, -2.2 - 0.3 * i))
			else:
				t = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * chance.randf_range(0.008, 0.022)), Vector3(chance.randf_range(-4, 4), chance.randf_range(0.1, 2.9), chance.randf_range(-2.5, 1.5)))
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, set_[2])
			mm.set_instance_custom_data(i, Color(chance.randf(), chance.randf(), chance.randf()))
		var o := MultiMeshInstance3D.new()
		o.multimesh = mm
		var m := _mat("l1_air.gdshader")
		m.set_shader_parameter("kind", set_[0])
		o.material_override = m
		air.add_child(o)


## Changes the light of the place; everybody gets it with dress().
func light(change: Dictionary) -> void:
	rig.merge(change, true)
	sun.look_at_from_position(rig.key_way, Vector3.ZERO, Vector3.UP)
	for m in _mats:
		for id: String in rig:
			m.set_shader_parameter(id, rig[id])


func dress(f: RigFlesh) -> void:
	f.light(rig)


## Once for each picture, after the bodies have moved.
func step(eye: Camera3D, seconds: float = 0.0) -> void:
	clock += seconds
	for m in _mats:
		m.set_shader_parameter("clock", clock)
	far_eye.global_transform = eye.global_transform
	far_eye.fov = eye.fov
	far_eye.near = 1.0
	far_eye.far = 80.0
	lens.global_transform = eye.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 60.0 * tan(deg_to_rad(eye.fov * 0.5)) * 2.2), Vector3(0, 0, -40.0))
	RigFlesh.gather()
	ground.set_shader_parameter("caps_a", RigFlesh.caps_a)
	ground.set_shader_parameter("caps_b", RigFlesh.caps_b)
	ground.set_shader_parameter("caps", mini(32, RigFlesh.all.size() * RigFlesh.LIMBS.size()))


static func picture(path: String) -> Texture2D:
	var im := Image.load_from_file(path)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
