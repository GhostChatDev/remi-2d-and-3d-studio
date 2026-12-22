class_name WarMover
extends WarActor
## The legs of the hero: running, sprint, jump with coyote time and buffer, climbing onto ledges, gliding in the wind.

const H: Dictionary = WarData.HERO

var wish := Vector3.ZERO             ## where the stick points in the world, length 0..1
var floor_was: bool = true
var coyote: int = 0
var jumped: bool = false
var gliding: bool = false
var can_glide: bool = false          ## the first ember gives it
var wind: float = 0.0                ## set by the game while the hero is in a column of wind: metres per second upwards
var sprinting: bool = false
var held: RigidBody3D                ## a stone in the arms
var top_fall: float = 0.0            ## fastest fall since the last ground
var climb_to := Vector3.ZERO
var climb_from := Vector3.ZERO
var way_made: float = 0.0            ## metres on foot, for steps and the end screen
var safe_spots: Array[Vector3] = []  ## firm ground, the oldest first
var sail: MeshInstance3D
var _step_way: float = 0.0
var _firm: int = 0


func flat_speed() -> float:
	return Vector2(speed.x, speed.z).length()


func _aim_speed(goal: Vector3, change: float) -> void:
	var now := Vector3(speed.x, 0, speed.z).move_toward(goal, change)
	speed.x = now.x
	speed.z = now.z


## Running on the ground and steering in the air. `locked` = the eyes stay on somebody.
func move_free(inp: WarInput, locked: bool) -> void:
	var grounded: bool = is_on_floor()
	var most: float = H.run
	if held != null:
		most = H.carry
	elif st == "drink":
		most = H.walk
	elif sprinting:
		most = H.sprint
	if grounded:
		if not floor_was:
			_landed()
		coyote = H.coyote
		jumped = false
		gliding = false
		if wish.length() > 0.05:
			_aim_speed(wish * most, H.speed_up)
			if not locked or sprinting:
				turn_to(yaw_to(wish), H.turn)
		else:
			_aim_speed(Vector3.ZERO, H.slow_down)
		_footsteps()
		_remember_ground()
	else:
		coyote = maxi(coyote - 1, 0)
		_firm = 0
		top_fall = minf(top_fall, speed.y)
		if not gliding:
			_aim_speed(wish * maxf(most, minf(flat_speed(), H.sprint)) if wish.length() > 0.05 else Vector3(speed.x, 0, speed.z) * 0.98, H.air_turn)
			if wish.length() > 0.05 and not locked:
				turn_to(yaw_to(wish), 6.0)
		_gravity(inp)
		_glide(inp)
	if st == "free" and held == null and coyote > 0 and not jumped and inp.take("war_jump"):
		jump()
	floor_was = grounded


func jump() -> void:
	speed.y = H.jump
	jumped = true
	coyote = 0
	floor_was = false
	say("jump", global_position)


func _gravity(inp: WarInput) -> void:
	if jumped and speed.y > 0.0 and not inp.held("war_jump"):
		speed.y *= 1.0 - (1.0 - H.jump_cut) * 0.5     # let go early: a small jump
	speed.y -= (H.gravity if speed.y > 0.0 else H.gravity_down) / 60.0
	speed.y = maxf(speed.y, -H.fall_most)


## Holding jump while falling opens the sail. In a column of wind it lifts.
func _glide(inp: WarInput) -> void:
	var before: bool = gliding
	gliding = can_glide and held == null and st == "free" and inp.held("war_jump") and (speed.y < 0.5 or gliding)
	if gliding != before:
		say("sail" if gliding else "sail_in", global_position)
	if not gliding:
		return
	var goal: float = H.wind_up if wind > 0.0 else -H.glide_sink
	speed.y = move_toward(speed.y, goal, 0.9)
	if wish.length() > 0.05:
		turn_to(yaw_to(wish), 3.6)
	_aim_speed(ahead() * H.glide_speed * (1.0 if wish.length() > 0.05 else 0.45), 0.25)


func _landed() -> void:
	if top_fall < -4.0:
		say("land", global_position, {"hard": top_fall < -13.0})
	if top_fall < -15.5 and st == "free":
		enter("land")
	top_fall = 0.0


func _footsteps() -> void:
	var made: float = flat_speed() / 60.0
	way_made += made
	_step_way += made
	if _step_way > 1.32:
		_step_way = 0.0
		say("step", global_position)


## Where to put her back after a fall into the sea: ground she stood on for a while.
func _remember_ground() -> void:
	_firm += 1
	if _firm % 24 != 0 or WarIsle.lost(global_position) or get_floor_normal().y < 0.9:
		return
	var space := get_world_3d().direct_space_state
	for i in 4:
		var a: float = TAU * i / 4.0
		var from: Vector3 = global_position + Vector3(cos(a) * 0.9, 0.6, sin(a) * 0.9)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 1.6, 0), WarWorld.LAYER)).is_empty():
			return
	safe_spots.append(global_position)
	if safe_spots.size() > 3:
		safe_spots.pop_front()


## An edge to climb on: a wall in front, its top within reach, room to stand on it.
func find_ledge() -> Vector3:
	if wish.length() < 0.3 or speed.y > 5.5 or held != null:
		return Vector3.INF
	var way: Vector3 = wish.normalized()
	var space := get_world_3d().direct_space_state
	var wall: Dictionary = {}
	for high: float in [1.5, 0.9, 0.35]:
		wall = _ray(space, global_position + Vector3(0, high, 0), way * (radius + 0.45))
		if not wall.is_empty() and absf(wall.normal.y) < 0.4 and (wall.normal as Vector3).dot(way) < -0.4:
			break
		wall = {}
	if wall.is_empty():
		return Vector3.INF
	var over: Vector3 = (wall.position as Vector3) + way * 0.38
	var top: Dictionary = _ray(space, Vector3(over.x, global_position.y + float(H.climb_high) + 0.25, over.z), Vector3(0, -float(H.climb_high) + 0.4, 0))
	if top.is_empty() or top.normal.y < 0.8 or not _ray(space, top.position + Vector3(0, 0.1, 0), Vector3(0, 1.6, 0)).is_empty():
		return Vector3.INF
	var rise: float = top.position.y - global_position.y
	if rise < H.climb_low or rise > H.climb_high:
		return Vector3.INF
	# nothing over the head on the way up
	if not _ray(space, global_position + Vector3(0, 1.0, 0), Vector3(0, rise + 0.6, 0)).is_empty():
		return Vector3.INF
	yaw = yaw_to(-(wall.normal as Vector3) * Vector3(1, 0, 1))
	return top.position


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, WarWorld.LAYER | WarWorld.LAYER_THING))


func start_climb(to: Vector3) -> void:
	climb_from = global_position
	climb_to = to
	speed = Vector3.ZERO
	knock = Vector3.ZERO
	gliding = false
	jumped = false
	enter("climb")
	say("climb", to)


## First up along the wall, then over the edge. The body is moved by hand: the capsule would hang on the corner.
func step_climb() -> void:
	var n: int = H.climb_steps
	var x: float = float(t) / n
	var up: float = smoothstep(0.0, 0.62, x)
	var over: float = smoothstep(0.50, 1.0, x)
	global_position = Vector3(lerpf(climb_from.x, climb_to.x, over), lerpf(climb_from.y, climb_to.y + 0.02, up), lerpf(climb_from.z, climb_to.z, over))
	if x < 0.35:
		show_pose("war_mantle", "startup", x / 0.35)
	elif x < 0.72:
		show_pose("war_mantle", "active", (x - 0.35) / 0.37)
	else:
		show_pose("war_mantle", "recovery", (x - 0.72) / 0.28)
	if t >= n:
		velocity = Vector3.ZERO
		enter("free")


## A sail of cloth over the hands, only seen while gliding.
func make_sail(color: Color) -> void:
	var b := WarBuild.Batch.new()
	const PARTS: int = 6
	for i in PARTS:
		var a0: float = lerpf(-1.0, 1.0, float(i) / PARTS)
		var a1: float = lerpf(-1.0, 1.0, float(i + 1) / PARTS)
		var p := func(x: float, back: float) -> Vector3: return Vector3(x * 1.35, 0.42 - x * x * 0.46 - back * 0.16, 0.30 * absf(x) - 0.42 + back * (1.15 - 0.45 * absf(x)))
		for v: Vector3 in [p.call(a0, 0.0), p.call(a1, 0.0), p.call(a1, 1.0), p.call(a0, 0.0), p.call(a1, 1.0), p.call(a0, 1.0)]:
			b.verts.append(v)
			b.normals.append(Vector3.UP)
			b.colors.append(color if i % 2 == 0 else color.lightened(0.25))
			b.uv.append(Vector2(0.25, 0))
	sail = WarBuild.mesh_node(b, body, 0.0)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	sail.material_override = m
	sail.position = Vector3(0, 1.98, -0.12)
	sail.visible = false
