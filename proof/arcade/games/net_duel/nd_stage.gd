class_name NdStage
extends Node3D
## The picture of a match: one plain stage on the roof of a relay station, two bodies, sparks and camera. It only reads the rules.
##   stage.start(match)      stage.show_step(match) once per step, after match.tick()

const MM: float = 0.001
const LOOKS: Dictionary = {"tove": "greta_stahl", "idris": "tobias_reed", "suna": "mara_sol", "bram": "bruno_kaz"}
const TINTS: Array[Color] = [Color("#5ff2c8"), Color("#ff9a5c")]
const EYE_UP: float = 0.17           # m the picture looks higher than the middle of the bodies: room for the big words over the heads
const SMOOTH: float = 0.72           # what is left of a jump of the truth after each step

var bodies: Array[RigBody3] = []
var camera: Camera3D
var sparks: NdSparks
var calm: bool = false               # less motion: no shaking, no pushing in
var jumps: int = 0                   # corrections that had to be smoothed; for tests
var _trails: Array[RigTrail] = []
var _off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _flash: PackedFloat32Array = [0.0, 0.0]
var _flash_color: Array[Color] = [Color.WHITE, Color.WHITE]
var _shake: float = 0.0
var _push: float = 0.0
var _eye := Vector3(0, 1.6, 6)
var _look := Vector3(0, 1.0, 0)
var _t: int = 0
var _round: int = 1
var _shots: Array[MeshInstance3D] = []
var _half := Vector2(5, 5)
var _edge: Node3D


func _ready() -> void:
	RigClips.warm()
	NdPlace.evening(self)
	NdPlace.islands(self, -5.0)
	_build_roof()
	camera = Camera3D.new()
	camera.fov = 42
	add_child(camera)
	sparks = NdSparks.new()
	add_child(sparks)


func _build_roof() -> void:
	var stone := NdPlace.surface(Color("#3a4560"), 0.75)
	var dark := NdPlace.surface(Color("#2c3650"), 0.8)
	var trim := NdPlace.surface(Color("#6b4a3c"), 0.45, 0.5)
	NdPlace.box(self, Vector3(14.4, 1.0, 14.4), Vector3(0, -0.52, 0), NdPlace.surface(Color("#222a40"), 0.9))
	NdPlace.box(self, Vector3(12.6, 9, 12.6), Vector3(0, -5.5, 0), NdPlace.surface(Color("#1a2135"), 0.95))
	for x in 7:
		for z in 7:
			NdPlace.box(self, Vector3(1.94, 0.06, 1.94), Vector3(x * 2 - 6, -0.03, z * 2 - 6), stone if (x + z) % 2 == 0 else dark)
	for r: float in [1.0, 2.6]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.035
		ring.outer_radius = r + 0.035
		ring.rings = 48
		ring.ring_segments = 4
		var m := NdPlace.put(self, ring, Vector3(0, 0.0, 0), trim, false)
		m.scale.y = 0.15
	for i in 4:
		var s := NdPlace.box(self, Vector3(1.6, 0.012, 0.07), Vector3.ZERO, trim, false)
		s.position = Vector3(1.8, 0.0, 0).rotated(Vector3.UP, i * PI / 2.0)
		s.rotation.y = i * PI / 2.0
	var tops: Array = []
	for i in 4:
		var a: float = i * PI / 2.0 + PI / 4.0
		tops.append(NdPlace.mast(self, Vector3(sin(a) * 9.4, -0.4, cos(a) * 9.4), 8.5, a, NdPlace.COPPER if i % 2 == 0 else NdPlace.MINT))
	var pairs: Array = []
	for i in 4:
		for k in 4:
			pairs.append([tops[i][k], tops[(i + 1) % 4][k ^ 1]])
		var a: float = i * PI / 2.0 + PI / 4.0
		var last: Array[Vector3] = tops[i]
		for n in 3:                  # the line goes on over the sea, from mast to mast
			var next := NdPlace.mast(self, Vector3(sin(a) * (34 + n * 30), -5.0, cos(a) * (34 + n * 30)), 12.0, a)
			for k in 4:
				pairs.append([last[k], next[k]])
			last = next
	NdPlace.wires(self, pairs, 0.9, 0.022)
	for i in 4:                      # houses with cables at the rim, so that the roof has a story
		var a: float = i * PI / 2.0
		var hut := Node3D.new()
		hut.position = Vector3(sin(a) * 6.75, 0, cos(a) * 6.75) + Vector3(cos(a), 0, -sin(a)) * (3.4 if i % 2 == 0 else -3.0)
		hut.rotation.y = a
		add_child(hut)
		NdPlace.box(hut, Vector3(1.7, 0.75, 0.8), Vector3(0, 0.375, 0), NdPlace.surface(Color("#46506c"), 0.6))
		NdPlace.box(hut, Vector3(1.8, 0.07, 0.9), Vector3(0, 0.78, 0), trim)
		for k in 4:
			NdPlace.box(hut, Vector3(0.10, 0.10, 0.02), Vector3(-0.6 + k * 0.4, 0.5, -0.41), NdPlace.surface(TINTS[(k + i) % 2], 0.4, 0.0, TINTS[(k + i) % 2]), false)


## The glowing edge is where the wall of the rules is.
func _build_edge(half: Vector2) -> void:
	if _edge != null:
		_edge.queue_free()
	_edge = Node3D.new()
	add_child(_edge)
	var glow := NdPlace.surface(NdPlace.MINT.darkened(0.2), 0.4, 0.0, NdPlace.MINT * 0.7)
	var post := NdPlace.surface(Color("#1b2133"), 0.5, 0.4)
	var x: float = half.x + 0.3
	var z: float = half.y + 0.3 if half.y > 1.0 else 3.6
	for s: float in [-1.0, 1.0]:
		NdPlace.box(_edge, Vector3(x * 2.0, 0.05, 0.05), Vector3(0, 0.03, s * z), glow, false)
		NdPlace.box(_edge, Vector3(0.05, 0.05, z * 2.0), Vector3(s * x, 0.03, 0), glow, false)
		for k: float in [-1.0, 1.0]:
			NdPlace.box(_edge, Vector3(0.16, 0.5, 0.16), Vector3(s * x, 0.25, k * z), post)
			NdPlace.box(_edge, Vector3(0.18, 0.05, 0.18), Vector3(s * x, 0.52, k * z), glow, false)


## New bodies for the two of this match. `looks` may give other people than the usual ones.
func start(bout: NetMatch, looks: Array[String] = ["", ""]) -> void:
	for n: Node in bodies + _trails + _shots:
		n.queue_free()
	bodies.clear()
	_trails.clear()
	_shots.clear()
	sparks.clear()
	var ids: Array[String] = []
	for i in 2:
		var id: String = looks[i] if looks[i] != "" else LOOKS.get(bout.sim.fighters[i].data.id, "ren_hale")
		var look: Dictionary = RigLooks.ALL[id]
		if ids.has(id):
			look = other_colours(look)
		ids.append(id)
		var b := RigBody3.build(look)
		add_child(b)
		bodies.append(b)
		var t := RigTrail.make(b, "hand_r", Color(TINTS[i], 0.55))
		add_child(t)
		_trails.append(t)
		_off[i] = Vector3.ZERO
	_half = Vector2(bout.sim.rules.half_x, bout.sim.rules.half_z) * MM
	_build_edge(_half)
	_t = 0
	_round = bout.sim.round
	_shake = 0.0
	_push = 0.0
	for i in 2:
		_at[i] = _place(bout.sim, i)
		_pose(bout.sim, i, true)
	_aim(bout.sim, 1.0)


## The same person in other clothes, for two alike.
static func other_colours(look: Dictionary) -> Dictionary:
	var out := look.duplicate(true)
	for key: String in out:
		if out[key] is Color and not key in ["skin", "eye_color", "brow_color", "finger_color"]:
			var c: Color = out[key]
			out[key] = Color.from_hsv(fposmod(c.h + 0.42, 1.0), clampf(c.s * 0.9 + 0.1, 0, 1), clampf(c.v + 0.08, 0, 1))
	return out


static func _place(sim: FightSim, i: int) -> Vector3:
	var f: FightBody = sim.fighters[i]
	return Vector3(f.x, f.y, f.z) * MM


func show_step(bout: NetMatch) -> void:
	var sim := bout.sim
	_t += 1
	if sim.round != _round:          # both stand at their places again: a cut, not a flight of the camera
		_round = sim.round
		_push = 0.0
		for i in 2:
			_off[i] = Vector3.ZERO
			_at[i] = _place(sim, i)
			_pose(sim, i, true)
		_aim(sim, 1.0)
	var corrected: bool = bout.net != null and bout.net.went_back_to >= 0
	for i in 2:
		var now := _place(sim, i)
		if corrected and _at[i].distance_to(now) > 0.12 and _at[i].distance_to(now) < 2.0:
			_off[i] = _at[i] - now   # the truth is elsewhere: glide there, do not jump
			jumps += 1
		_off[i] *= SMOOTH
		_at[i] = now + _off[i]
		_pose(sim, i, false)
	for e in bout.events:
		_show_event(sim, e)
	_show_shots(sim)
	_aim(sim, 0.14)
	sparks.step(camera)


func _pose(sim: FightSim, i: int, at_once: bool) -> void:
	var f: FightBody = sim.fighters[i]
	var b := bodies[i]
	b.position = _at[i]
	if f.pause > 0 and f.is_stunned() and not calm:   # the one who was hit trembles in the hit pause
		b.position += Vector3(sim.right_x, 0, sim.right_z) * 0.00002 * (1 if _t % 2 == 0 else -1) * mini(f.pause, 8) * 0.25
	b.rotation.y = lerp_angle(b.rotation.y, atan2(-f.face_x, -f.face_z), 1.0 if at_once else 0.35)
	b.mirrored = not f.looks_right
	var v := f.view()
	if at_once:
		b.snap(v.clip, v.phase, v.t * MM)
	else:
		b.pose(v.clip, v.phase, v.t * MM)
	_flash[i] = maxf(_flash[i] - 0.13, 0.0)
	var glow: float = 0.16 + 0.10 * sin(_t * 0.25) if f.glow > 0 else 0.0
	b.flash(maxf(_flash[i], glow), _flash_color[i] if _flash[i] > glow else TINTS[i])
	if f.state == FightBody.State.ATTACK:
		var limb := RigClips.striker(v.clip)
		if limb != "":
			_trails[i].joint_name = _swap_side(limb) if b.mirrored else limb
	_trails[i].lit = v.phase == "active" and f.state == FightBody.State.ATTACK
	_trails[i].step()


static func _swap_side(joint_name: String) -> String:
	return joint_name.left(-1) + ("r" if joint_name.ends_with("_l") else "l") if joint_name.ends_with("_l") or joint_name.ends_with("_r") else joint_name


func _show_event(sim: FightSim, e: Dictionary) -> void:
	var at := Vector3(e.x, e.y, e.z) * MM
	var victim: int = 1 - int(e.who)
	var hot := Color(1.0, 0.86, 0.5, 1.0)
	match e.id:
		"hit", "counter":
			var k: int = e.level
			sparks.add(1, at, 0.22 + 0.11 * k, 7 + k, Color(1.0, 0.95, 0.8, 0.95))
			sparks.burst(at, 5 + 4 * k, 2.6 + 1.2 * k, 0.022 + 0.004 * k, hot, 14 + k * 2)
			if k >= 3 or e.id == "counter":
				sparks.add(2, at, 0.5 + 0.1 * k, 14, Color(1.0, 0.7, 0.4, 0.8))
			_flash[victim] = 0.40 + 0.06 * k
			_flash_color[victim] = Color(1, 0.95, 0.85) if e.id == "hit" else Color(1, 0.5, 0.35)
			shake(0.05 * k * k / 2.0)
		"block":
			sparks.add(2, at, 0.34, 10, Color(0.6, 0.85, 1.0, 0.8))
			sparks.burst(at, 5, 2.0, 0.018, Color(0.6, 0.85, 1.0), 10)
			_flash[victim] = 0.25
			_flash_color[victim] = Color(0.6, 0.85, 1.0)
		"throw", "tech", "clash":
			sparks.add(2, at, 0.6, 14, Color(0.9, 1.0, 0.8, 0.7))
			sparks.burst(at, 8, 2.4, 0.022, Color(0.9, 1.0, 0.8))
		"launch":
			sparks.dust(Vector3(at.x, 0.05, at.z), 9)
		"land", "bound":
			sparks.dust(Vector3(at.x, 0.05, at.z), 5 if e.id == "land" else 10)
			if e.id == "bound":
				shake(0.12)
		"wall":
			sparks.add(2, at + Vector3(0, 1.0, 0), 1.0, 16, Color(0.4, 1.0, 0.8, 0.8))
			sparks.burst(at + Vector3(0, 1.0, 0), 16, 4.0, 0.03, NdPlace.MINT, 20)
			shake(0.3)
		"super", "glow":
			sparks.add(2, bodies[e.who].joint("chest"), 1.6, 24, Color(TINTS[e.who], 0.9))
			sparks.burst(bodies[e.who].joint("chest"), 22, 4.0, 0.028, TINTS[e.who], 24)
			_push = 1.0
		"mark":
			sparks.add(1, at, 0.4, 14, Color(TINTS[e.who], 0.9))
		"ko":
			sparks.add(1, at + Vector3(0, 1.0, 0), 1.3, 16, Color(1, 1, 1, 0.95))
			sparks.add(2, at + Vector3(0, 1.0, 0), 2.2, 26, Color(1.0, 0.8, 0.5, 0.9))
			sparks.burst(at + Vector3(0, 1.0, 0), 34, 5.5, 0.032, hot, 34)
			shake(0.5)
			_push = 1.0


func shake(amount: float) -> void:
	if not calm:
		_shake = minf(maxf(_shake, amount), 0.6)


func _show_shots(sim: FightSim) -> void:
	while _shots.size() < sim.shots.size():
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.32
		_shots.append(NdPlace.put(self, ball, Vector3.ZERO, NdPlace.surface(Color.WHITE, 0.3, 0.0, Color(0.6, 0.9, 1.0) * 1.4), false))
	for i in _shots.size():
		_shots[i].visible = i < sim.shots.size()
		if _shots[i].visible:
			var s: FightShot = sim.shots[i]
			_shots[i].position = Vector3(s.x, s.y, s.z) * MM
			_shots[i].scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 0.8))
			sparks.add(0, _shots[i].position, 0.035, 10, TINTS[s.who], Vector3(-signf(s.speed) * 2.0, randf_range(-0.6, 0.6), randf_range(-0.4, 0.4)))


## Looks across the line between the two, near when they are near.
func _aim(sim: FightSim, k: float) -> void:
	var a := _at[0]
	var b := _at[1]
	var middle := (a + b) / 2.0
	var right := Vector3(sim.right_x, 0, sim.right_z) * MM
	var out := Vector3(-right.z, 0, right.x)
	var wide: float = maxf(absf((b - a).dot(right)), 1.0)
	var high: float = maxf(a.y, b.y)
	var far: float = clampf(2.7 + wide * 0.80, 3.7, 5.4) + high * 0.75
	if sim.phase == "ko":
		far = maxf(far, 4.5)         # after the last blow a step back: the words and the raised arm need the room
	_push = maxf(_push - 0.03, 0.0)
	if not calm:
		far -= 0.8 * smoothstep(0.0, 1.0, _push)
	var look := Vector3(middle.x, 0.93 + EYE_UP + high * 0.62, middle.z)
	if not sim.rules.depth:
		look.x = clampf(look.x, -_half.x + 1.5, _half.x - 1.5)
	_look = _look.lerp(look, k)
	_eye = _eye.lerp(look + out * far + Vector3(0, 0.40 + high * 0.1, 0), k)
	var jolt := Vector3.ZERO
	if _shake > 0.005:
		jolt = camera.basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.16
		_shake *= 0.86
	if _eye.distance_to(_look) > 0.1:
		camera.look_at_from_position(_eye + jolt, _look + jolt)


## Where on the window a fighter's head is.
func head_on_screen(i: int) -> Vector2:
	return camera.unproject_position(bodies[i].joint("head") + Vector3(0, 0.3, 0))
