class_name GameBody
extends Node3D
## How a soldier is seen by the others. The legs run by themselves (moves of the model); chest, head, arms and gun are put where he aims, step by step, so that one
## model with the moves of a sword fighter carries every gun. All bones of these models hang on nothing: each is placed alone (tools/sculpt).

const GRIP := Vector3(0.235, 1.335, 0.135)       # where the right hand holds the gun, on a body that looks along +X
const FORE: Dictionary = {"wren": 0.012, "hornet": 0.17, "bramble": 0.26, "kestrel": 0.27, "heron": 0.25, "knife": 0.0}

var who: GameSoldier
var model: Node3D
var _bones: Skeleton3D
var _moves: AnimationPlayer
var _at: Dictionary = {}                   # name -> number
var _rest: Dictionary = {}                 # name -> place in the model
var _guns: Dictionary = {}
var _shown: String = ""
var _down: bool = false
var _flinch: float = 0.0
var _back: float = 0.0
var _legs: float = 0.0


func _init(who_: GameSoldier) -> void:
	who = who_
	process_priority = 10                  # after the moves


func _ready() -> void:
	model = (load(GameData.SIDES[who.side].model) as PackedScene).instantiate()
	add_child(model)
	GameToon.dress(model)
	_moves = model.find_children("*", "AnimationPlayer", true, false)[0]
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _bones.get_bone_count():
		_at[_bones.get_bone_name(i)] = i
		_rest[_bones.get_bone_name(i)] = _bones.get_bone_rest(i).origin
	for clip: String in ["idle", "run"]:
		_moves.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	who.shot.connect(func(_g: String, _f: Vector3, _h: Array) -> void: _back = 1.0)


## Only his shadow: for the one with whose eyes we see.
func ghost(on: bool) -> void:
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func stand() -> void:
	_down = false
	if _moves != null:
		_moves.speed_scale = 1.0
		_moves.play("idle", 0.0)


func flinch() -> void:
	_flinch = 1.0


func fall(from: Vector3) -> void:
	_down = true
	var way := (from - who.global_position) * Vector3(1, 0, 1)
	if way.length() > 0.1:
		rotation.y = atan2(-way.z, way.x)            # he falls away from the shot
	if _moves != null:
		_moves.speed_scale = 1.25
		_moves.play("flung_down", 0.05)
	scale = Vector3.ONE
	_gun("")


func _gun(name_: String) -> void:
	if name_ == _shown:
		return
	_shown = name_
	for g: String in _guns:
		_guns[g].visible = g == name_
	if name_ != "" and not _guns.has(name_) and ResourceLoader.exists("res://art/%s_bare.glb" % name_):
		var g: Node3D = (load("res://art/%s_bare.glb" % name_) as PackedScene).instantiate()
		add_child(g)
		GameToon.dress(g)
		_guns[name_] = g
		if who == GameMain.eyes:
			ghost(true)


func _process(delta: float) -> void:
	if _down or _bones == null:
		return
	_flinch = maxf(_flinch - delta * 5.0, 0.0)
	_back = maxf(_back - delta * 9.0, 0.0)
	_gun(who.gun())
	rotation.y = who.yaw + PI / 2.0
	scale = Vector3(1, lerpf(1.0, 0.76, who._low), 1)
	var flat := Vector3(who.velocity.x, 0, who.velocity.z)
	var side := 0.0
	if flat.length() > 0.7 and who.is_on_floor():
		var way := Basis(Vector3.UP, -rotation.y) * flat.normalized()
		side = atan2(-way.z, way.x)
		var behind := absf(side) > 1.9
		if behind:
			side = wrapf(side + PI, -PI, PI)
		_moves.play("run", 0.12)
		_moves.speed_scale = clampf(flat.length() / 5.0, 0.4, 1.2) * (-1.0 if behind else 1.0)
	else:
		_moves.play("idle", 0.15)
		_moves.speed_scale = 1.0
	_legs = lerp_angle(_legs, clampf(side, -1.1, 1.1), minf(delta * 12.0, 1.0))
	_pose()


## A bone turned round its own joint and put there.
func _put(name_: String, place: Vector3, turn: Quaternion) -> void:
	_bones.set_bone_pose_position(_at[name_], place)
	_bones.set_bone_pose_rotation(_at[name_], turn)


func _pose() -> void:
	# the legs go where he runs, all above the belt where he looks
	var hip: Vector3 = _bones.get_bone_pose_position(_at["trunk"])
	var turn := Quaternion(Vector3.UP, _legs)
	for name_: String in ["thigh_n", "shin_n", "foot_n", "thigh_f", "shin_f", "foot_f"]:
		_put(name_, turn * _bones.get_bone_pose_position(_at[name_]), turn * _bones.get_bone_pose_rotation(_at[name_]))
	var lean := Quaternion(Vector3.UP, 0.30) * Quaternion(Vector3.BACK, who.pitch * 0.35 - 0.05 - 0.10 * _flinch)      # the right shoulder goes back a little
	var sink := Vector3(0, hip.y - _rest["trunk"].y, 0)
	var base: Vector3 = _rest["trunk"] + sink
	_put("trunk", base, lean)
	var on_chest := func(name_: String) -> Vector3: return base + lean * (_rest[name_] - _rest["trunk"])
	var up := Quaternion(Vector3.BACK, who.pitch * 0.8) * Quaternion(Vector3.RIGHT, 0.10)
	_put("head", on_chest.call("head"), up)
	# the gun: held before the right side of the chest, turned with the eyes round the shoulder
	var aim := Quaternion(Vector3.BACK, who.pitch)
	var pivot := Vector3(0.0, 1.36, 0.10) + sink
	var g := GRIP + sink - Vector3(0.05 * _back, 0, 0)
	if who.zoom:
		g += Vector3(0.02, 0.055, -0.02)
	if who.loading > 0.0:
		g += Vector3(-0.03, -0.06, 0)
		aim = aim * Quaternion(Vector3.BACK, 0.35)
	if who.slot == 2:
		g += Vector3(0.06 + 0.22 * _back, -0.10, 0)
	var grip := pivot + aim * (g - pivot)
	if _guns.has(_shown):
		_guns[_shown].transform = Transform3D(Basis(aim), grip)
	_arm("n", on_chest.call("upper_n"), grip + aim * Vector3(-0.02, -0.035, 0.0), Vector3(-0.2, -1.0, 0.75))
	var other := grip + aim * Vector3(FORE.get(_shown, 0.0), 0.01 if FORE.get(_shown, 0.0) > 0.05 else -0.045, -0.02)
	if who.slot == 2:
		other = base + lean * Vector3(0.20, 0.24, -0.14)
	if who.loading > 0.0:
		other = grip + aim * Vector3(0.12, -0.10 + 0.05 * sin(who.loading * 9.0), -0.03)
	_arm("f", on_chest.call("upper_f"), other, Vector3(-0.1, -1.0, -0.6))


## Two bones and a hand: where the elbow must be so that the hand gets there.
func _arm(k: String, shoulder: Vector3, hand: Vector3, bend: Vector3) -> void:
	var s: Vector3 = _rest["upper_" + k]
	var e: Vector3 = _rest["lower_" + k]
	var h: Vector3 = _rest["hand_" + k]
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var way := hand - shoulder
	var far := clampf(way.length(), 0.05, a + b - 0.002)
	way = way.normalized()
	var cos_ := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var out := (bend - way * bend.dot(way)).normalized()
	var elbow := shoulder + way * a * cos_ + out * a * sqrt(1.0 - cos_ * cos_)
	var wrist := shoulder + way * far
	var upper := Quaternion((e - s).normalized(), (elbow - shoulder).normalized())
	var lower := Quaternion((h - e).normalized(), (wrist - elbow).normalized())
	_put("upper_" + k, shoulder, upper)
	_put("lower_" + k, elbow, lower)
	_put("hand_" + k, wrist, lower)
