class_name Even
extends Node
## Smooth on every screen. A game goes on in steps of 1/60 s; a phone with 90 or a screen with 144 pictures a second then shows some steps once and
## some twice, and everything trembles. With this the screen shows the places between two steps, at most one step (17 ms) late.
##   Even.keep(self)              as long as this node lives. ActPixelView (smooth ones), WarActor and ArnCamera do it already
##   Even.keep(self, false)       never while this node lives, whatever others say: a pixel game, or a setting of the player
##   Even.jump(node)              he was put somewhere else (door, new round, cut): no way between the two places is shown
##   Even.on()                    is it done now?       Even.part()    how far this picture is between the last two steps, 0 to 1; 1 if it is not done
## Up to 66 pictures a second nothing at all changes. Bones: EvenBones. What you draw yourself in the world in every step: see `part` there or in RigTrail.
## It sees big jumps of cameras and of character bodies by itself; Even.jump is for the small ones and for other nodes.
## Things that you move in _process:  node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

const OVER: float = 66.0               # pictures a second from which it begins
const UNDER: float = 63.0              # and below which it ends again
const FIRST: int = 20                  # steps it counts pictures before it decides for the first time,
const AGAIN: int = 60                  # and then always
const METRES: float = 1.0              # a camera or body that goes farther in one step has jumped, if it was not nearly as fast before
const HEIGHTS: float = 0.17            # the same in 2D, in heights of the picture
const DEGREES: float = 30.0            # and for a 3D camera that turns
const FASTER: float = 3.0              # times the step before: a fast car does not jump

static var _all: Array[Even] = []
static var _fast: bool = false         # what the last count said; a new scene begins with it
static var _ours: bool = false         # we have switched the engine, so we switch it back
static var _fix: float = 0.5
static var _pictures: int = 0
static var _since: int = -1
static var _span: int = FIRST
static var _watched: Dictionary = {}   # camera or body -> [place, way of the last step, turn, degrees of the last step]

var wants: bool = true


static func keep(who: Node, wanted: bool = true) -> Even:
	for n in who.get_children(true):
		if n is Even:
			n.wants = wanted
			_decide(who)
			return n
	var e := Even.new()
	e.name = "Even"
	e.wants = wanted
	who.add_child(e, false, Node.INTERNAL_MODE_BACK)
	return e


static func on() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.physics_interpolation


## Where this picture is between the last step but one (0) and the last one (1).
static func part() -> float:
	return Engine.get_physics_interpolation_fraction() if on() else 1.0


## Before or after its place is set, in the same step: the place it has when the step is over counts.
static func jump(node: Node) -> void:
	if on() and is_instance_valid(node) and node.is_inside_tree():
		node.reset_physics_interpolation.call_deferred()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000    # when all have moved


func _enter_tree() -> void:
	_all.append(self)
	_decide(self)


func _exit_tree() -> void:
	_all.erase(self)
	_decide(self)


## Counts pictures against steps. Nobody asks the screen: a browser does not answer, and a slow machine draws less than its screen could show.
func _process(_delta: float) -> void:
	if _all[0] != self:
		return
	var step := Engine.get_physics_frames()
	if _since < 0 or step < _since:
		_since = step
		_pictures = 0
	_pictures += 1
	if step - _since >= _span:
		var rate := float(_pictures) / (step - _since) * Engine.physics_ticks_per_second
		_fast = rate > (UNDER if _fast else OVER)
		_since = -1
		_span = AGAIN
		_decide(self)


static func _decide(near: Node) -> void:
	var tree := near.get_tree() if near.is_inside_tree() else Engine.get_main_loop() as SceneTree
	var want := _fast and not _all.is_empty() and _all.all(func(e: Even) -> bool: return e.wants)
	if want == _ours or tree.physics_interpolation and not _ours:      # the second: the project does it anyway, that is not ours to end
		return
	_ours = want
	if want:
		_fix = Engine.physics_jitter_fix
		tree.node_added.connect(_met)
		_look(tree.root)
	else:
		tree.node_added.disconnect(_met)
		_watched = {}
	Engine.physics_jitter_fix = 0.0 if want else _fix                  # it works against the mixing
	tree.physics_interpolation = want


static func _look(node: Node) -> void:
	_met(node)
	for n in node.get_children(true):
		_look(n)


static func _met(node: Node) -> void:
	if node is Camera3D or node is CharacterBody3D or node is Camera2D or node is CharacterBody2D:
		_watched[node] = []
	elif (node is MultiMeshInstance3D or node is MultiMeshInstance2D) and node.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # sparks change their numbers when one goes out: they would shoot across the picture


func _physics_process(_delta: float) -> void:
	if not _ours or _all[0] != self:
		return
	for n: Variant in _watched.keys():
		if not is_instance_valid(n) or not n.is_inside_tree():
			_watched.erase(n)
			continue
		var was: Array = _watched[n]
		var now := _seen(n, was)
		if not was.is_empty() and (now[1] > maxf(now[4], was[1] * FASTER) or now[3] > maxf(DEGREES, was[3] * FASTER)):
			jump(n)
			now[1] = 0.0
			now[3] = 0.0
		_watched[n] = now


## [place, how far it went, turn, how many degrees it turned, how far is a jump]
static func _seen(n: Node, was: Array) -> Array:
	if n is Node3D:
		var at: Transform3D = n.global_transform
		var turn := at.basis.get_rotation_quaternion() if n is Camera3D else Quaternion.IDENTITY
		var before: Array = was if not was.is_empty() else [at.origin, 0.0, turn, 0.0]
		return [at.origin, at.origin.distance_to(before[0]), turn, rad_to_deg(turn.angle_to(before[2])), METRES]
	var place: Vector2 = n.global_position
	return [place, place.distance_to(was[0]) if not was.is_empty() else 0.0, null, 0.0, HEIGHTS * n.get_viewport_rect().size.y]
