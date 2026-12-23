class_name EvenBones
extends Node
## Bones between two steps. The engine shows nodes between them, but never bones: a body glides on and its planted foot skates with it.
##   EvenBones.wear(skeleton)         once. RigBody3 does it already; do it for a model of the shelf whose moves run in the physics step
## The poses of the steps stay what they are: whoever asks the skeleton during a step, gets the pose of the step. Works while Even.on().
## A skeleton with a SkeletonModifier3D below it is left alone: the engine would run that once more for every picture. Hair and tails: RigSprings.

var skeleton: Skeleton3D
var _turn: Array[Quaternion] = []      # of every bone in the last step
var _turn_was: Array[Quaternion] = []  # and in the one before
var _at := PackedVector3Array()
var _at_was := PackedVector3Array()
var _turns: PackedInt32Array = []      # bones that turn in this step, and those that also change their place
var _moves: PackedInt32Array = []
var _known: int = 0                    # steps it has seen without a gap, up to 2
var _between: bool = false             # the skeleton holds a pose between two steps now


static func wear(who: Skeleton3D) -> EvenBones:
	var b := EvenBones.new()
	b.name = "EvenBones"
	b.skeleton = who
	who.add_child(b)
	return b


func _init() -> void:
	process_physics_priority = 990     # when all have posed it
	process_priority = -1000           # before anybody draws what he sees on it


func _enter_tree() -> void:
	get_tree().physics_frame.connect(_give_back)


func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_give_back)
	_known = 0


## Even.jump(body), or any new place without a way.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION and _known > 0:
		_give_back()
		_known = 0
		_read()


## Before a step begins the true pose is there again.
func _give_back() -> void:
	if not _between:
		return
	_between = false
	for i in _turns:
		skeleton.set_bone_pose_rotation(i, _turn[i])
	for i in _moves:
		skeleton.set_bone_pose_position(i, _at[i])


func _physics_process(_delta: float) -> void:
	if not Even.on() or not skeleton.is_visible_in_tree():
		_known = 0
	else:
		_read()


func _read() -> void:
	var many := skeleton.get_bone_count()
	if _known == 0:
		_turn_was.resize(many)
		_at_was.resize(many)
		_turn.resize(many)
		_at.resize(many)
	var keep := _turn_was              # the two change places, nothing new is made
	_turn_was = _turn
	_turn = keep
	var keep_at := _at_was
	_at_was = _at
	_at = keep_at
	_turns = []
	_moves = []
	for i in many:
		_turn[i] = skeleton.get_bone_pose_rotation(i)
		_at[i] = skeleton.get_bone_pose_position(i)
		if _turn[i] != _turn_was[i]:
			_turns.append(i)
		if _at[i] != _at_was[i]:
			_moves.append(i)
	_known = mini(_known + 1, 2)


func _process(_delta: float) -> void:
	if _known < 2 or not Even.on() or _turns.is_empty() and _moves.is_empty():
		return
	for n in skeleton.get_children():
		if n is SkeletonModifier3D:
			return
	var part := Engine.get_physics_interpolation_fraction()
	_between = true
	for i in _turns:
		skeleton.set_bone_pose_rotation(i, _turn_was[i].slerp(_turn[i], part))
	for i in _moves:
		skeleton.set_bone_pose_position(i, _at_was[i].lerp(_at[i], part))
