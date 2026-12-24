class_name ArnActor
extends Node3D
## One fighter as the eye sees it: the body, ribbons on fast limbs, soft shadows under feet, the light of the lantern.
## It reads FightBody.view() and never writes into the rules.

const SHAKE_M: float = 0.028          ## how far a struck body trembles in the hit pause
const LEAN: float = 0.5               ## share of a missing way that the hips make, the limb makes the rest
const LUNGE: float = 0.30             ## metres the hips go at most in one try
const EDGE: Shader = preload("res://games/arena/shaders/arn_edge.gdshader")
const AURA: Shader = preload("res://games/arena/shaders/arn_aura.gdshader")

var body: RigBody3
var color := Color.WHITE
var who: int = 0
var lit: float = 0.0                  ## how strong the lantern light is shown, 0..1
var gathering: float = 0.0            ## 0..1 while the world stands still for its super
var grip: Dictionary = {}             ## set while it throws or is thrown: {"at", "yaw", "clip", "phase", "t"}
var shift := Vector3.ZERO             ## added by the fight, for intro and wins

var reach: float = 9.0                ## metres ahead a blow may go: to the skin of the other one, not through him
var goal := Vector3.ZERO              ## where the blow should touch, in the world,
var lead: float = 0.0                 ## and how much it is led there, 0..1

var _jolt: float = 0.0                ## how far the last blow still folds the body, 0..1
var _side: float = 1.0                ## each blow folds and turns it the other way
var _twist: float = 0.0               ## a body in the air never hangs straight
var _probe: RigPose
var _strikes: Dictionary = {}         ## clip -> place of its limb at the first active step
var _reach_now: float = 9.0
var _trails: Dictionary = {}          ## joint -> RigTrail
var _was: Dictionary = {}             ## view one step ago
var _now: Dictionary = {}
var _at_was := Vector3.ZERO
var _at_now := Vector3.ZERO
var _turn_was: float = 0.0
var _turn_now: float = 0.0
var _flash: float = 0.0
var _flash_color := Color.WHITE
var _aura: MeshInstance3D
var _aura_mat: ShaderMaterial
var _edge_mat: ShaderMaterial          ## the fire along the outline; hangs on the skin only while it burns
var _tremble: float = 0.0
var _foot_y: PackedFloat32Array = [0.0, 0.0]
var _clock: int = 0


static func make(look: Dictionary, a_color: Color, number: int, stage: ArnStage) -> ArnActor:
	var a := ArnActor.new()
	a.who = number
	a.color = a_color
	a.body = RigBody3.build(look)
	a.add_child(a.body)
	a._probe = RigPose.new(a.body.bones)
	a.body.style = a._bend
	if stage != null:
		a.body.material.set_shader_parameter("rim_color", stage.rim)
		a.body.material.set_shader_parameter("shadow_tint", stage.shade)
		a.body.material.set_shader_parameter("rim", 1.25 if stage.night else 0.75)
		a.body.material.set_shader_parameter("tint", Color(0.74, 0.72, 0.70))
	for joint: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		var t := RigTrail.make(a.body, joint, Color(a_color, 0.75), 0.17 if joint.begins_with("foot") else 0.13)
		t.layers = 1 << 2
		a.add_child(t)
		a._trails[joint] = t
	a._aura = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.3, 2.9)
	a._aura.mesh = quad
	a._aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a._aura_mat = ShaderMaterial.new()
	a._aura_mat.shader = AURA
	a._aura.material_override = a._aura_mat
	a._edge_mat = ShaderMaterial.new()
	a._edge_mat.shader = EDGE
	a._aura.visible = false
	a._aura.layers = 1 << 2
	a.add_child(a._aura)
	return a


## Places it at once, for the start of a round.
func reset(b: FightBody) -> void:
	read(b)
	read(b)
	body.mirrored = not b.looks_right
	_put(1.0)
	body.snap(_now.clip, _now.phase, _now.t / 1000.0)
	for t: RigTrail in _trails.values():
		t.clear()
	lit = 0.0
	_flash = 0.0
	shift = Vector3.ZERO
	reach = 9.0
	_reach_now = 9.0
	lead = 0.0
	_jolt = 0.0
	_twist = 0.0


## The rules have made one step.
func read(b: FightBody) -> void:
	_was = _now if not _now.is_empty() else b.view()
	_now = b.view()
	_at_was = _at_now
	_at_now = Vector3(b.x, b.y, b.z) / 1000.0
	_turn_was = _turn_now
	_turn_now = atan2(-b.face_x, -b.face_z)
	_clock += 1
	if b.is_free() and body.mirrored == b.looks_right and b.t > 3:   # the chest stays toward the camera when the sides have changed
		body.mirrored = not b.looks_right
	if body.mirrored and _now.clip in ["side_step_l", "side_step_r"]:
		_now.clip = "side_step_r" if _now.clip == "side_step_l" else "side_step_l"
	_tremble = 1.0 if b.pause > 0 and (b.state == FightBody.State.HIT or b.state == FightBody.State.LAUNCHED or b.state == FightBody.State.SPLAT or b.state == FightBody.State.CRUMPLE) else (0.35 if b.pause > 0 and b.state == FightBody.State.BLOCK else 0.0)
	lit = move_toward(lit, 1.0 if b.glow > 0 else 0.0, 0.06)
	_flash = maxf(0.0, _flash - 0.09)
	_jolt *= 0.97 if b.pause > 0 else 0.88
	_twist = move_toward(_twist, _side if b.state == FightBody.State.LAUNCHED and b.y > 250 and not b.locked else 0.0, 0.09)
	_light_limbs(b)


## Shows the moment between the last two steps, `part` 0..1. At full speed it is always the newest one.
func display(part: float, moving: bool) -> void:
	_put(part)
	var t: float = _now.t
	if _was.clip == _now.clip and _was.phase == _now.phase:
		var from: float = _was.t
		if _now.phase == "loop" and t < from - 500.0:
			from -= 1000.0
		if from <= t:
			t = fposmod(lerpf(from, t, part), 1000.001)
	if not grip.is_empty():
		body.position = grip.at
		body.rotation.y = grip.yaw
		body.pose(grip.clip, grip.phase, grip.t)
	elif gathering > 0.0:
		body.pose("super_pose", "startup" if gathering < 0.5 else "active", fposmod(gathering * 2.0, 1.0))
	else:
		body.pose(_now.clip, _now.phase, t / 1000.0)
	if moving:
		for trail: RigTrail in _trails.values():
			trail.step()
	var glow: float = lit * (0.10 + 0.05 * sin(_clock * 0.3))
	if _flash > glow:
		body.flash(_flash, _flash_color)
	else:
		body.flash(glow, Color("#ffb648"))


func _put(part: float) -> void:
	var at: Vector3 = _at_was.lerp(_at_now, part) if _at_was.distance_to(_at_now) < 0.6 else _at_now
	if _tremble > 0.0:
		var side := Vector3(cos(_turn_now), 0, -sin(_turn_now))
		at += (side * 0.4 + Vector3(sin(_turn_now), 0, cos(_turn_now))) * SHAKE_M * _tremble * (1.0 if _clock % 4 < 2 else -1.0)
	body.position = at + shift
	body.rotation.y = lerp_angle(_turn_was, _turn_now, part)


## The joint that hits in the clip shown now, on the side where it is seen; "" when nothing hits.
func striker() -> String:
	var limb: String = RigClips.striker(_now.get("clip", "idle"))
	return limb.replace("_l", "_x").replace("_r", "_l").replace("_x", "_r") if body.mirrored else limb


func strike_height() -> float:
	var c: String = _now.get("clip", "idle")
	return RigClips.strike_point(c, body.bones).y if RigClips.striker(c) != "" else 1.2


## Between the clip and the bones: what the last blow and the flight do to the body, and what the distance does to a blow.
func _bend(clip: String, phase: String, t: float, pose: PackedVector3Array) -> void:
	if grip.is_empty() and (_jolt > 0.02 or absf(_twist) > 0.01) and _now.phase == "stun":
		var flies: bool = _at_now.y > 0.25
		pose[RigPose.S] += Vector3(16.0 if flies else 5.0, 14.0 * _side, 6.0 * _side) * _jolt + Vector3(0, 13, 5) * _twist
		pose[RigPose.C] += Vector3(10.0 if flies else 4.0, 9.0 * _side, 0) * _jolt
		pose[RigPose.H] += Vector3(-14.0, 12.0 * _side, 0) * _jolt
		if flies:
			pose[RigPose.R] += Vector3(-6.0 * _jolt, 0, 9.0 * _twist)
			pose[RigPose.LF] += Vector3(0, 0.20 * _jolt + 0.07 * _twist, -0.12 * _jolt)
			pose[RigPose.RF] += Vector3(0, 0.12 * _jolt - 0.07 * _twist, -0.18 * _jolt)
			pose[RigPose.LH] += Vector3(-0.10, -0.12, -0.14) * _jolt
			pose[RigPose.RH] += Vector3(0.10, -0.12, -0.14) * _jolt
	if lead > 0.0 and grip.is_empty() and gathering <= 0.0:
		_go_to(clip, phase, pose)
	_shorten(clip, phase, t, pose)


## Where the clip shown now has its limb at the first active step, in the world.
func strike_place() -> Vector3:
	var clip: String = _now.get("clip", "idle")
	if not _strikes.has(clip):
		_strikes[clip] = RigClips.strike_point(clip, body.bones)
	return body.transform * (_strikes[clip] as Vector3 * Vector3(-1 if body.mirrored else 1, 1, 1))


## Leads the striking limb to the goal: the body leans and steps into it, the arm or leg does the rest.
func _go_to(clip: String, phase: String, pose: PackedVector3Array) -> void:
	var limb: String = RigClips.striker(clip)
	var mirror := Vector3(-1 if body.mirrored else 1, 1, 1)
	var to: Vector3 = body.transform.affine_inverse() * goal * mirror
	strike_place()
	_probe.solve(pose)
	var want: Vector3 = (to - (_strikes[clip] if phase == "startup" else _probe.joint(limb))) * lead
	var long: bool = limb.begins_with("hand") or limb.begins_with("foot")
	var part: float = 1.0 if not long else (LEAN if want.z < 0.0 else 0.2)
	var step := Vector3(want.x * part, 0.0 if long else clampf(want.y, -0.12, 0.12), want.z * part).limit_length(LUNGE)
	var i: int = {"hand_l": RigPose.LH, "hand_r": RigPose.RH, "foot_l": RigPose.LF, "foot_r": RigPose.RF}.get(limb, -1)
	var start: Vector3 = _probe.joint(limb)
	for turn in 3:                                     # what the limb cannot do in the first try, the body adds
		_lean(clip, i, pose, step)
		_probe.solve(pose)
		var left: Vector3 = start + want - _probe.joint(limb)
		if long:
			_move_limb(i, pose, left)
			_probe.solve(pose)
			left = start + want - _probe.joint(limb)
		if left.length() < 0.01:
			break
		step = Vector3(left.x, 0, left.z).limit_length(LUNGE)


func _lean(clip: String, limb: int, pose: PackedVector3Array, step: Vector3) -> void:
	var by: Vector3 = step / body.bones.leg
	pose[RigPose.P] += by
	for foot: int in [RigPose.LF, RigPose.RF]:
		if foot == limb or RigClips.find(clip).air:
			pose[foot] += by


func _move_limb(i: int, pose: PackedVector3Array, by: Vector3) -> void:
	if i == RigPose.LF or i == RigPose.RF:
		pose[i] += by / body.bones.leg
		if by.z > 0.15:
			pose[i + 2] += Vector3(0, minf(1.0, by.z * 2.0), 0)      # too near: the knee goes up
	else:
		pose[i] += _probe.turn[RigBones.CHEST].transposed() * by / body.bones.arm


## A blow thrown very near bends the arm or the knee instead of coming out at the back of the other one.
func _shorten(clip: String, _phase: String, _t: float, pose: PackedVector3Array) -> void:
	if not grip.is_empty() or gathering > 0.0:
		return
	_reach_now = reach if _reach_now > 5.0 else lerpf(_reach_now, reach, 0.5)
	if _reach_now > 1.6:
		return
	var limb: String = RigClips.striker(clip)
	if limb.begins_with("foot"):
		var i: int = RigPose.LF if limb == "foot_l" else RigPose.RF
		var far: float = -pose[i].z * body.bones.leg
		if far > _reach_now and pose[i].y > 0.10:
			pose[i].z = -_reach_now / body.bones.leg
			pose[i + 2] += Vector3(0, minf(1.0, (far - _reach_now) * 2.5), 0)      # the knee goes up
	elif limb.begins_with("hand"):
		_probe.solve(pose)
		var far: float = -_probe.joint(limb).z
		if far > _reach_now:
			var i: int = RigPose.LH if limb == "hand_l" else RigPose.RH
			pose[i] += _probe.turn[RigBones.CHEST].transposed() * Vector3(0, 0, far - _reach_now) / body.bones.arm


## A blow has landed on this body.
func jolt(amount: float) -> void:
	_jolt = amount
	_side = -_side


func strike(color_now: Color, amount: float) -> void:
	_flash = amount
	_flash_color = color_now


## The ribbon belongs to the limb that hits, from the last part of the startup to the end of the active steps.
func _light_limbs(b: FightBody) -> void:
	var limb: String = ""
	var m: FightMove = b.move()
	if b.state == FightBody.State.ATTACK and m != null and b.t > m.startup * 0.45 and b.t <= m.startup + m.active + 1:
		limb = RigClips.striker(_now.clip).replace("knee", "foot").replace("elbow", "hand").replace("shoulder", "hand")
		if body.mirrored:
			limb = limb.replace("_l", "_x").replace("_r", "_l").replace("_x", "_r")
	for joint: String in _trails:
		var t: RigTrail = _trails[joint]
		t.lit = joint == limb
		if t.lit:
			t.color = Color(Color("#ffb03a") if b.glow > 0 else color, 0.60 + 0.13 * m.weight)
			t.steps = 7 + 2 * m.weight


## Soft shadows where the body is near the floor, also in a fight full of coloured light.
func shades() -> Array[Array]:
	var hips: Vector3 = body.joint("hips")
	var out: Array[Array] = [[Vector3(hips.x, 0.014, hips.z), 0.62, 0.50 / (1.0 + maxf(0.0, hips.y - 0.8) * 1.5)]]
	for id: String in ["foot_l", "foot_r"]:
		var at: Vector3 = body.joint(id)
		if at.y < 0.6:
			out.append([Vector3(at.x, 0.018, at.z), 0.25, 0.75 * (1.0 - at.y / 0.6)])
	return out


## True when a foot has just come down: for dust and sounds of steps.
func footfall() -> Vector3:
	var hit := Vector3.INF
	for i in 2:
		var at: Vector3 = body.joint(["foot_l", "foot_r"][i])
		if at.y < 0.05 and _foot_y[i] >= 0.075:
			hit = at
			_foot_y[i] = 0.0
		elif at.y >= 0.075:
			_foot_y[i] = at.y
	return hit


func show_aura(camera: Camera3D, clock: float, strong: float = -1.0, tone := Color("#ffa53a")) -> void:
	var amount: float = lit if strong < 0.0 else strong
	_aura.visible = amount > 0.01
	body.material.next_pass = _edge_mat if _aura.visible else null
	if not _aura.visible:
		return
	var mid: Vector3 = body.joint("hips") + Vector3(0, 0.28, 0)
	var away: Vector3 = (mid - camera.global_position).normalized()
	_aura.global_position = mid + away * 0.30
	_aura.global_basis = Basis(camera.global_basis.x, Vector3.UP, camera.global_basis.z)
	for m: ShaderMaterial in [_aura_mat, _edge_mat]:
		m.set_shader_parameter("strength", amount)
		m.set_shader_parameter("clock", clock + who * 3.7)
		m.set_shader_parameter("tone", tone)


## Places that must be inside a picture that shows the whole body.
func outline() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: String in ["head", "chest", "hips", "hand_l", "hand_r", "foot_l", "foot_r"]:
		out.append(body.joint(id))
	return out
