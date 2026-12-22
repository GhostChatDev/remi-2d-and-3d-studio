class_name NhView
extends Node3D
## What the eye gets of the haul: a camera behind the own shoulder that never looks through a wall, wind, and sparks.

var game: NhGame
var camera: Camera3D
var sparks: NdSparks
var yaw: float = 0.0
var pitch: float = -0.28
var looked: int = 0                  # steps since the player last turned the camera
var _wind_was: int = 0
var _ring: MeshInstance3D
var _bolt_was: int = -1


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 62
	add_child(camera)
	camera.make_current()
	sparks = NdSparks.new()
	add_child(sparks)
	_ring = MeshInstance3D.new()
	var tube := CylinderMesh.new()       # drawn on whatever it cuts through would need a decal; a low wall of light is seen from far
	tube.top_radius = NhPlace.RING_M
	tube.bottom_radius = NhPlace.RING_M
	tube.height = 0.9
	tube.radial_segments = 40
	_ring.mesh = tube
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled; uniform float fill = 0.0; varying vec3 at; void vertex() { at = VERTEX; } void fragment() { float r = length(at.xz) / 1.7; float up = at.y + 0.45; float wall = step(0.98, r) * (1.0 - smoothstep(0.0, 0.9, up)); float floor_part = (1.0 - step(0.98, r)) * step(up, 0.05) * (0.22 + 0.55 * step(r, fill)); ALBEDO = mix(vec3(1.0, 0.75, 0.25), vec3(1.0, 0.25, 0.2), fill); ALPHA = clamp(wall * 0.9 + floor_part, 0.0, 1.0); }"
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


## How near the storm is, 0 to 1: the light, the rain and the thunder follow it.
func storm() -> float:
	return smoothstep(0.02, 0.55, float(game.clock) / NhGame.CLOCK)


## The stroke itself: a jagged line from the clouds, light on everything, thunder.
func bolt(at: Vector3) -> void:
	game.place.lightning(0.25 if NdSave.calm else 1.0)
	var last := at
	for i in 9:
		var next := at + Vector3(randf_range(-0.8, 0.8), 1.6 * (i + 1), randf_range(-0.8, 0.8))
		for k in 5:
			sparks.add(1, last.lerp(next, k / 5.0), 0.34 - 0.02 * i, 12, Color(0.85, 0.93, 1.0, 0.95))
		last = next
	sparks.burst(at + Vector3(0, 0.1, 0), 30, 5.0, 0.035, Color(0.8, 0.92, 1.0), 26)
	sparks.add(2, at + Vector3(0, 0.5, 0), 2.2, 24, Color(0.7, 0.88, 1.0, 0.9))
	SndBox.play("blast", at)


## The ring on the floor that says where: it fills until the stroke.
func _show_ring() -> void:
	var on: bool = game.bolt_clock >= 0 and game.phase == NhGame.Phase.WORK
	if game.bolt_clock != _bolt_was:
		_bolt_was = game.bolt_clock
		if on:
			SndBox.play("warn", game.bolt_at)
	_ring.visible = on
	if on:
		_ring.global_position = game.bolt_at + Vector3(0, 0.45, 0)
		(_ring.material_override as ShaderMaterial).set_shader_parameter("fill", clampf(1.0 - float(game.bolt_clock - game.clock) / NhGame.BOLT_WARN, 0.0, 1.0))
		if game.clock % 5 == 0:
			sparks.add(0, game.bolt_at + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)), 0.03, 20, Color(0.8, 0.92, 1.0), Vector3(0, 3.0, 0))


func look(turn: float, nod: float) -> void:
	yaw -= turn
	pitch = clampf(pitch - nod, -1.0, 0.3)
	if turn != 0.0:
		looked = 0


## Nobody turns the camera: it comes round behind the one who walks by itself.
func come_round(w: NhWalker) -> void:
	looked += 1
	var flat := Vector2(w.velocity.x, w.velocity.z)
	if looked > 120 and flat.length() > 1.0 and w.hold < 0:
		var off := angle_difference(yaw, atan2(-flat.x, -flat.y))
		yaw += off * 0.015 if absf(off) < 2.2 else 0.0


func show_step(own: NhWalker) -> void:
	var clock: int = game.clock
	var coil := game.coil
	var won: bool = game.phase == NhGame.Phase.WON
	game.place.show_step(clock, won, storm())
	_show_ring()
	var rain: float = 0.0 if won else smoothstep(0.25, 0.9, storm())
	for i in int(rain * 7.0 + randf()):
		var turn := randf() * TAU        # around the eye, never so near that one drop fills the picture
		var near := camera.global_position + Vector3(sin(turn), 0, cos(turn)) * randf_range(3.5, 11.0) + Vector3(0, randf_range(2.5, 4.5), 0)
		sparks.add(0, near, 0.011, 24, Color(0.7, 0.82, 1.0, 0.45), Vector3(1.5, -13.0, 0.6))
	var wind := NhPlace.gust(clock)
	if wind != _wind_was:
		_wind_was = wind
		if wind == 1:
			SndBox.play("warn")
		elif wind == 2:
			SndBox.play("whoosh")
	if wind == 2:
		for i in NhPlace.BRIDGES.size():
			var box := NhPlace.BRIDGES[i]
			var from := Vector3(randf_range(box.position.x, box.end.x), NhPlace.HIGH + randf_range(0.2, 2.6), randf_range(box.position.z, box.end.z)) - NhPlace.WINDS[i] * 3.0
			if from.distance_to(camera.global_position) > 3.5:
				sparks.add(0, from, 0.02, 36, Color(1, 1, 1, 0.5), NhPlace.WINDS[i] * randf_range(9, 13) + Vector3(0, 0.4, 0))
	if own != null:
		var focus := own.global_position + Vector3(0, 1.45, 0)
		var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		var far: float = 4.6 if own.hold >= 0 else 3.9
		var goal := focus + turn * Vector3(0.45, 0.25, far)
		var ray := PhysicsRayQueryParameters3D.create(focus, goal, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			goal = focus.lerp(hit.position, 0.88)
		camera.global_position = camera.global_position.lerp(goal, 0.35) if camera.global_position.distance_to(goal) < 6.0 else goal
		camera.basis = turn
	if won:
		coil.global_position = coil.global_position.lerp(NhPlace.SOCKET, 0.06)
		coil.quaternion = coil.quaternion.slerp(Quaternion.IDENTITY if coil.global_basis.z.z > 0.0 else Quaternion(Vector3.UP, PI), 0.06)
		if clock % 2 == 0 and randf() < 0.3:
			sparks.burst(coil.global_position + Vector3(0, 0.4, 0), 2, 2.5, 0.025, NdPlace.MINT, 26)
	sparks.step(camera)
