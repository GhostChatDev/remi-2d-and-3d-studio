class_name CityWalk
extends CharacterBody3D
## The hero on foot, seen from behind: stands, walks, runs, turns softly; the camera never goes through a wall.
##   var h := CityWalk.new(); add_child(h); h.position = Vector3(8.5, 0.2, 9)
##   h.dress(CityPerson.make("hero"))         # any figure with an AnimationPlayer that knows "idle", "walk", "run"; without one a plain capsule walks
##   h.crowd = walkers                         # he walks round them and not through them (anything with nearby(place, metres))
## Keys: W A S D or arrows, Shift runs, the mouse turns the view (Escape lets it go). Game pad: left stick walks, pushed far it runs, right stick looks.
## Touch: left half of the picture = a stick that appears under the thumb, right half = look round. The walls are the collision shapes of your world.

const WALK: float = 1.35               ## metres a second, if the figure does not say
const RUN: float = 3.6
const PULL: float = 7.0                ## metres a second faster in every second
const STOP: float = 11.0
const TURN: float = 9.0                ## how quickly he turns round, share of the rest a second
const FALL: float = 9.8                ## metres a second in every second
const THICK: float = 0.28              ## radius of the body, metres
const TALL: float = 1.75
const KERB_DEG: float = 66.0           ## how steep a round foot may meet the ground: this lets him step up 0.16 m
const BACK: float = 3.1                ## metres from the camera to his head
const BESIDE: float = 0.38             ## metres the camera stands to the right of him
const HIGH: float = 1.52               ## metres above the ground which the camera looks at
const EYE_THICK: float = 0.22          ## metres the camera keeps from walls
const LONGER: float = 1.6              ## metres a second the camera goes back again after a wall
const MOUSE: float = 0.0026            ## radians for one dot
const THUMB: float = 0.0052            ## radians for one dot on glass
const PAD_LOOK: float = 2.4            ## radians a second
const STICK_DOTS: float = 70.0         ## dots from the middle of the stick on glass to its edge

var figure: Node3D
var camera: Camera3D
var crowd: Object
var catch_mouse: bool = true           ## a click into the picture catches the mouse
var look_turn: float = 0.0             ## where the camera looks, radians, 0 = towards -Z
var look_down: float = 0.10
var follows: bool = true               ## the camera slowly comes round behind him while he walks
var push := Vector2.ZERO               ## set by hand to steer him from a script: x to the right, y forward; longer than 0.8 runs
var bound := AABB()                    ## he stays in this box, if it has a size
var now_move: String = "idle"
var speed: float = 0.0
var reach: float = BACK                ## how far the camera is away now

var _pace := {"walk": WALK, "run": RUN}
var _ball := SphereShape3D.new()
var _thumb: int = -1
var _thumb_from := Vector2.ZERO
var _thumb_now := Vector2.ZERO
var _eye_finger: int = -1
var _still: float = 9.0
var _focus := Vector3.INF
var _dial: Control
var _player: AnimationPlayer
var _beat: float = 1.0
var _shade: MeshInstance3D
var dark: float = 0.38:                ## how dark the ground under the shoes is; 0 = off
	set(v):
		dark = v
		if _shade != null:
			(_shade.material_override as ShaderMaterial).set_shader_parameter("own", v)


func _init() -> void:
	floor_max_angle = deg_to_rad(KERB_DEG)
	floor_snap_length = 0.22
	safe_margin = 0.02
	var s := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = THICK
	c.height = TALL
	s.shape = c
	s.position.y = TALL / 2.0
	add_child(s)
	_ball.radius = EYE_THICK
	_shade = MeshInstance3D.new()
	_shade.mesh = PlaneMesh.new()
	(_shade.mesh as PlaneMesh).size = Vector2(0.75, 0.95)
	_shade.position.y = 0.016
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load((get_script() as Script).resource_path.get_base_dir() + "/under.gdshader")
	m.set_shader_parameter("own", dark)
	_shade.material_override = m
	add_child(_shade)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.near = 0.08
	camera.far = 700.0
	camera.top_level = true
	add_child(camera)


## paces: metres a second at which the feet of "walk" and "run" stand still, for a figure that can't say it itself.
func dress(who: Node3D, paces: Dictionary = {}) -> void:
	if figure != null:
		figure.queue_free()
	figure = who
	add_child(who)
	if who.has_method("pace"):
		for k: String in _pace:
			var p: float = who.call("pace", k)
			if p > 0.1:
				_pace[k] = p
	_pace.merge(paces, true)
	var players := who.find_children("*", "AnimationPlayer", true, false)
	_player = players[0] if not players.is_empty() else null
	now_move = ""
	_act(0.0)


func _ready() -> void:
	camera.current = true
	if figure == null:
		var m := MeshInstance3D.new()
		m.mesh = CapsuleMesh.new()
		(m.mesh as CapsuleMesh).radius = THICK
		(m.mesh as CapsuleMesh).height = TALL
		m.position.y = TALL / 2.0
		figure = Node3D.new()
		figure.add_child(m)
		add_child(figure)
	if DisplayServer.is_touchscreen_available():
		_make_dial()
	_camera(0.0, true)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and catch_mouse and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(e.relative * MOUSE)
	elif e is InputEventScreenTouch:
		if e.pressed and e.position.x < get_viewport().get_visible_rect().size.x * 0.45 and _thumb < 0:
			_thumb = e.index
			_thumb_from = e.position
			_thumb_now = e.position
		elif e.pressed and _eye_finger < 0:
			_eye_finger = e.index
		elif not e.pressed:
			if e.index == _thumb:
				_thumb = -1
			if e.index == _eye_finger:
				_eye_finger = -1
	elif e is InputEventScreenDrag:
		if e.index == _thumb:
			_thumb_now = e.position
		elif e.index == _eye_finger:
			_look(e.relative * THUMB)


func _look(by: Vector2) -> void:
	look_turn = wrapf(look_turn - by.x, -PI, PI)
	look_down = clampf(look_down + by.y, -0.55, 1.05)
	_still = 0.0


## What keys, pad, thumb or script want: x to the right, y forward, at most 1 long. Above 0.8 he runs.
func wish() -> Vector2:
	if push != Vector2.ZERO:
		return push.limit_length(1.0)
	if _thumb >= 0:
		var d := (_thumb_now - _thumb_from) / STICK_DOTS
		return Vector2(d.x, -d.y).limit_length(1.0) if d.length() > 0.15 else Vector2.ZERO
	var k := Vector2(float(_key(KEY_D, KEY_RIGHT)) - float(_key(KEY_A, KEY_LEFT)), float(_key(KEY_W, KEY_UP)) - float(_key(KEY_S, KEY_DOWN)))
	if k != Vector2.ZERO:
		return k.normalized() * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.7)
	var p := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	return p.limit_length(1.0) if p.length() > 0.2 else Vector2.ZERO


static func _key(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)


func _physics_process(dt: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.18:
		_look(stick * PAD_LOOK * dt)
	var w := wish()
	var want := 0.0
	if w != Vector2.ZERO:
		want = _pace["run"] if w.length() > 0.8 else _pace["walk"] * clampf(w.length() / 0.6, 0.55, 1.0)
	var way := Vector3(w.x, 0, -w.y).rotated(Vector3.UP, look_turn).normalized()
	speed = move_toward(speed, want, (PULL if want > speed else STOP) * dt)
	if w != Vector2.ZERO:
		var turn := wrapf(atan2(-way.x, -way.z) - figure.rotation.y, -PI, PI)
		figure.rotation.y = wrapf(figure.rotation.y + turn * (1.0 - exp(-TURN * dt)), -PI, PI)
		speed = minf(speed, maxf(want * clampf(1.4 - absf(turn) * 0.55, 0.25, 1.0), 0.0) + 0.02)
		if follows and _still > 1.2 and absf(turn) < 1.6:     # softly behind him, but never against the finger
			look_turn = wrapf(look_turn + clampf(wrapf(atan2(-way.x, -way.z) - look_turn, -PI, PI), -1.0, 1.0) * dt * 0.55, -PI, PI)
	_still += dt
	var go := Vector3(0, 0, -speed).rotated(Vector3.UP, figure.rotation.y)
	go = _round_people(go)
	velocity = Vector3(go.x, velocity.y - FALL * dt if not is_on_floor() else -0.5, go.z)
	if bound.size != Vector3.ZERO:
		var next := global_position + velocity * dt
		if next.x < bound.position.x and velocity.x < 0.0 or next.x > bound.end.x and velocity.x > 0.0:
			velocity.x = 0.0
		if next.z < bound.position.z and velocity.z < 0.0 or next.z > bound.end.z and velocity.z > 0.0:
			velocity.z = 0.0
	var was_high := global_position.y
	move_and_slide()
	var up := global_position.y - was_high
	if is_on_floor() and absf(up) > 0.03:                    # a kerb: the body is up at once, the figure takes a moment
		figure.position.y -= up
	figure.position.y = lerpf(figure.position.y, 0.0, 1.0 - exp(-14.0 * dt))
	_act(Vector2(get_real_velocity().x, get_real_velocity().z).length())
	_camera(dt, false)


## Nobody is walked through: the part of the way that leads into somebody is taken away, so he slides past.
func _round_people(go: Vector3) -> Vector3:
	if crowd == null or not crowd.has_method("nearby"):
		return go
	for p: Vector3 in crowd.call("nearby", global_position, 1.2):
		var to := Vector3(p.x - global_position.x, 0, p.z - global_position.z)
		var d := to.length()
		if d < THICK + 0.26 and d > 0.01:
			var into := go.dot(to / d)
			if into > 0.0:
				go -= to / d * into
			go -= to / d * (THICK + 0.26 - d) * 2.0
	return go


func _act(true_speed: float) -> void:
	var m := "idle"
	if true_speed > (_pace["walk"] + _pace["run"]) * 0.45:
		m = "run"
	elif true_speed > 0.12:
		m = "walk"
	if figure.has_method("move") or _player != null:
		var beat := clampf(true_speed / _pace[m], 0.4, 1.4) if m != "idle" else 1.0
		if m != now_move:
			if figure.has_method("move"):
				figure.call("move", m, 0.22, beat)
			elif _player.has_animation(m):
				_player.play(m, 0.22, beat)
		elif m != "idle" and _player != null:
			_player.speed_scale = beat / maxf(0.01, _beat)       # the feet stay where they stand
		if m != now_move:
			_beat = beat
			if _player != null:
				_player.speed_scale = 1.0
	now_move = m


# --- the camera ------------------------------------------------------------------------------------------------------

func _camera(dt: float, at_once: bool) -> void:
	var head := global_position + Vector3.UP * HIGH
	if at_once or _focus == Vector3.INF or _focus.distance_to(head) > 4.0:
		_focus = head
	_focus = Vector3(head.x, lerpf(_focus.y, head.y, 1.0 - exp(-9.0 * dt)), head.z)      # a kerb is no jolt
	var turn := Basis.from_euler(Vector3(-look_down, look_turn, 0))
	var space := get_world_3d().direct_space_state
	# first to the shoulder, then back from there: both only as far as there is air
	var side := _air(space, _focus, turn.x * BESIDE)
	var shoulder := _focus + turn.x * BESIDE * side
	var free := _air(space, shoulder, turn.z * BACK) * BACK
	reach = free if at_once or free < reach else minf(free, reach + LONGER * dt)
	var at := shoulder + turn.z * reach
	at = _focus + (at - _focus) * _air(space, _focus, at - _focus)      # and never round an edge which he is hidden by
	camera.global_transform = Transform3D(turn, at)
	if figure != null:
		figure.visible = reach > 0.62                        # the camera is in his neck: rather see the street


## Which share of this way a ball as thick as the camera can go.
func _air(space: PhysicsDirectSpaceState3D, from: Vector3, by: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _ball
	q.transform.origin = from
	q.motion = by
	q.exclude = [get_rid()]
	var r := space.cast_motion(q)
	return r[0] if r.size() == 2 else 1.0


## The stick on glass, only to be seen while the thumb is there.
func _make_dial() -> void:
	var l := CanvasLayer.new()
	_dial = Control.new()
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dial.draw.connect(func() -> void:
		if _thumb >= 0:
			_dial.draw_arc(_thumb_from, STICK_DOTS, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
			_dial.draw_circle(_thumb_from + (_thumb_now - _thumb_from).limit_length(STICK_DOTS), 24.0, Color(1, 1, 1, 0.35)))
	l.add_child(_dial)
	add_child(l)


func _process(_dt: float) -> void:
	if _dial != null:
		_dial.queue_redraw()
