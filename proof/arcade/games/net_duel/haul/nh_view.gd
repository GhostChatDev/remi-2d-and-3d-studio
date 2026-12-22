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


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 62
	add_child(camera)
	camera.make_current()
	sparks = NdSparks.new()
	add_child(sparks)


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
	game.place.show_step(clock, won)
	var wind := NhPlace.gust(clock)
	if wind != _wind_was:
		_wind_was = wind
		if wind == 1:
			SndBox.play("warn")
		elif wind == 2:
			SndBox.play("whoosh")
	if wind == 2:
		for i in 2:
			sparks.add(0, Vector3(randf_range(10, 13), NhPlace.HIGH + randf_range(0.2, 2.6), randf_range(-20, -12)), 0.02, 36, Color(1, 1, 1, 0.5), Vector3(randf_range(9, 13), 0.4, 0))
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
