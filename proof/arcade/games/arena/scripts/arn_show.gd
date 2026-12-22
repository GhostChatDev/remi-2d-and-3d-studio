class_name ArnShow
extends Node3D
## Bodies on a stage without a fight: the choice of characters, the story pages, the endings.

const SPOTS: Array[Vector3] = [Vector3(-1.08, 0, 0), Vector3(1.08, 0, 0)]

var stage: ArnStage
var camera := Camera3D.new()
var fx := ArnFx.new()
var clock: float = 0.0
var ending: bool = false
var story: bool = false                ## nearer, with room for words below
var lit: float = 0.0                  ## the great Lantern, 0..1

var _bodies: Dictionary = {}          ## "id/variant/spot" -> ArnActor
var _shown: Array[String] = ["", ""]
var _since: PackedInt32Array = [0, 0]
var _clips: Array[String] = ["guard_idle", "guard_idle"]
var _sun: OmniLight3D


static func make(which: ArnStage, calm: bool, is_ending: bool = false) -> ArnShow:
	var s := ArnShow.new()
	s.stage = which
	s.ending = is_ending
	s.add_child(which)
	s.add_child(s.camera)
	s.fx.calm = calm
	s.fx.dust_color = which.dust
	s.add_child(s.fx)
	s.camera.fov = 34.0
	s.camera.near = 0.1
	s.camera.far = 240.0
	var key := OmniLight3D.new()
	key.position = Vector3(0, 2.6, 3.4)
	key.omni_range = 7.0
	key.light_energy = 0.9
	key.light_color = Color("#ffe2bd")
	s.add_child(key)
	if is_ending:
		s._sun = OmniLight3D.new()
		s._sun.position = Vector3(0, 3.3, -2.6)
		s._sun.omni_range = 16.0
		s._sun.light_color = Color("#ffb648")
		s._sun.light_energy = 0.0
		s.add_child(s._sun)
		var globe := MeshInstance3D.new()                  # the last lantern itself
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.3
		globe.mesh = ball
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("#2a2130")
		globe.material_override = m
		globe.position = s._sun.position + Vector3(0, 0.6, -1.4)
		globe.name = "Globe"
		s.add_child(globe)
		for y: float in [-0.75, -0.4, 0.0, 0.4, 0.75]:
			var hoop := MeshInstance3D.new()
			var t := TorusMesh.new()
			var r: float = sqrt(maxf(0.05, 1.0 - pow(y / 1.15, 2.0)))
			t.inner_radius = r - 0.02
			t.outer_radius = r + 0.05
			t.ring_segments = 6
			hoop.mesh = t
			var iron := StandardMaterial3D.new()
			iron.albedo_color = Color("#3a2a20")
			hoop.material_override = iron
			hoop.position = Vector3(0, y, 0)
			globe.add_child(hoop)
	return s


func _ready() -> void:
	camera.make_current()
	step()


## Puts a body on a spot; "" takes it away.
func put(spot: int, id: String, variant: int = 0, clip: String = "guard_idle") -> void:
	var key: String = "" if id == "" else "%s/%d/%d" % [id, variant, spot]
	_clips[spot] = clip
	if _shown[spot] == key:
		return
	if _bodies.has(_shown[spot]):
		_bodies[_shown[spot]].visible = false
	_shown[spot] = key
	_since[spot] = 0
	if key == "":
		return
	if not _bodies.has(key):
		var a := ArnActor.make(ArnCast.look(id, variant), ArnCast.color(id), spot, stage)
		a.body.mirrored = spot == 1
		_bodies[key] = a
		add_child(a)
	_bodies[key].visible = true
	fx.ring_on_floor(place(spot), 1.3, ArnCast.color(id), 22.0)


func place(spot: int) -> Vector3:
	return Vector3(0, 0, 0.3) if ending else SPOTS[spot]


func cheer(spot: int) -> void:
	_clips[spot] = "win"
	_since[spot] = 0
	fx.gather(place(spot) + Vector3(0, 1.1, 0), Color("#ffb648"), 24, 1.2)


func step() -> void:
	clock += 1.0
	stage.step(1.0 / 60.0)
	fx.step(1.0)
	fx.shades.clear()
	for spot in 2:
		_since[spot] += 1
		if not _bodies.has(_shown[spot]):
			continue
		var a: ArnActor = _bodies[_shown[spot]]
		var t: float = _since[spot]
		var in_from: float = (1.0 - ArnStyle.arrive(t / 14.0)) * (-1.6 if spot == 0 else 1.6)
		a.body.position = place(spot) + Vector3(in_from, 0, 0)
		a.body.rotation.y = PI + (0.0 if ending else (0.62 if spot == 0 else -0.62))
		if t < 14.0:
			a.body.pose("dash", "active", t / 14.0)
		else:
			a.body.pose(_clips[spot], "loop", fposmod(t / (75.0 if _clips[spot] == "win" else 58.0), 1.0))
		fx.shades.append_array(a.shades())
	if ending:
		lit = minf(1.0, maxf(0.0, (clock - 60.0) / 110.0))
		var burn: float = lit * (0.92 + 0.08 * sin(clock * 0.21))
		_sun.light_energy = burn * 3.4
		var globe: MeshInstance3D = get_node("Globe")
		globe.material_override.albedo_color = Color("#2a2130").lerp(Color("#ffd27a"), burn)
		if int(clock) == 62:
			fx.gather(globe.position, Color("#ffb648"), 40, 3.2)
		if clock > 90.0 and int(clock) % 7 == 0:           # small lanterns rise over the city
			var at := Vector3(fx.chance.randf_range(-7, 7), -0.5, fx.chance.randf_range(-9, -4))
			fx.put(ArnFx.SOFT, at, Vector3(0.002, fx.chance.randf_range(0.012, 0.022), 0), 420.0, 0.16, 0.12, Color("#ffae4a")).fade = 0.4
		var k: float = ArnStyle.arrive(clock / 420.0)
		camera.position = Vector3(0.5 * sin(clock * 0.003), 1.15 + 0.35 * k, 3.6 + 1.9 * k)
		camera.look_at(Vector3(0, 1.2 + 0.75 * k, 0))
	else:
		var k: float = ArnStyle.arrive(clock / 300.0) if story else 0.0
		camera.position = Vector3(0.22 * sin(clock * 0.006), 1.42, 5.7 - (0.7 + 0.4 * k if story else 0.0))
		camera.look_at(Vector3(0, 0.74 if story else 0.86, 0))
	stage.look_from(camera)
	fx.show_from(camera.global_basis)


## Small pictures of all heads, made once, for the bars of the fight and the choice of characters.
static func faces(owner_node: Node) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["tove/0", "idris/0", "nima/0", "orso/0", "snuffer/0", "tove/1", "idris/1", "nima/1", "orso/1", "tove/2", "idris/2", "nima/2", "orso/2"]:
		var id: String = key.get_slice("/", 0)
		var variant: int = key.get_slice("/", 1).to_int()
		var view := SubViewport.new()
		view.size = Vector2i(192, 192)
		view.own_world_3d = true
		view.transparent_bg = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		owner_node.add_child(view)
		var body := RigBody3.build(ArnCast.look(id, variant))
		view.add_child(body)
		body.snap("guard_idle", "loop", 0.0)
		body.material.set_shader_parameter("rim_color", ArnCast.color("shadow" if variant == 2 else id).lightened(0.3))
		body.material.set_shader_parameter("rim", 1.3)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-32, 148, 0)
		sun.light_energy = 1.15
		sun.light_color = Color("#ffeedd")
		view.add_child(sun)
		var eye := Camera3D.new()
		eye.fov = 25.0
		view.add_child(eye)
		var head: Vector3 = body.joint("head") + Vector3(0, 0.045, 0)
		eye.position = head + Vector3(0.42, 0.03, -0.85)
		eye.look_at_from_position(eye.position, head)
		out[key] = view.get_texture()
	return out
