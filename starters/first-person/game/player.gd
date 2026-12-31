class_name GamePlayer
extends Node3D
## The eyes and hands of whoever plays: buttons and mouse into the wishes of a soldier, the camera, the gun before it, light and dust of the shots.
## When he is down it looks through the eyes of a mate. A test plays with `control`: func() -> Dictionary of wishes, with "yaw" and "pitch".

const KEYS: Dictionary = {"use": [KEY_E], "load": [KEY_R], "crouch": [KEY_CTRL], "walk": [KEY_SHIFT], "shop": [KEY_B], "next": [KEY_Q]}

var control: Callable = Callable()
var shop: bool = false                     # the shop is open: the number keys buy
var eye := Camera3D.new()
var _hold := Node3D.new()
var _guns: Dictionary = {}
var _shown: String = ""
var _flash := OmniLight3D.new()
var _spark := MeshInstance3D.new()
var _soft := Vector3.ZERO                  # how the gun lags behind: side, up, turn
var _push: float = 0.0
var _dip: float = 0.0
var _walked: float = 0.0
var _new: float = 0.0
var _flat: float = 0.0
var _turned := Vector2.ZERO
var _fell: float = 0.0
var _was_on: bool = true
var _tap: float = 0.0
var _keys: Dictionary = {}
var _shake: float = 0.0


func _ready() -> void:
	add_child(eye)
	eye.fov = GameData.CAMERA.wide
	eye.near = 0.03
	eye.far = 220.0
	eye.add_child(_hold)
	eye.make_current()
	_flash.light_color = Color("#ffca80")
	_flash.omni_range = 7.0
	_flash.light_energy = 0.0
	eye.add_child(_flash)
	var star := QuadMesh.new()
	star.size = Vector2(0.26, 0.26)
	_spark.mesh = star
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _star()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	_spark.material_override = m
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spark.visible = false
	eye.add_child(_spark)


## The light of a shot: a middle and five uneven rays.
static func _star() -> ImageTexture:
	var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := (Vector2(x, y) - Vector2(31.5, 31.5)) / 32.0
			var a := p.angle()
			var ray := 0.36 + 0.50 * pow(absf(cos(a * 2.5 + 0.4)), 7.0)
			var k := clampf(1.0 - p.length() / ray, 0.0, 1.0)
			im.set_pixel(x, y, Color(1.0, 0.72 + 0.28 * k, 0.35 + 0.6 * k * k, 1.0) * Color(1, 1, 1, clampf(k * 2.2, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)


func you() -> GameSoldier:
	return GameMain.you


## With whose eyes we see: his own, or those of a mate who still stands.
func through() -> GameSoldier:
	var me := you()
	if me.alive():
		return me
	for s: GameSoldier in GameMain.all:
		if s.side == me.side and s.alive():
			return s
	return me


func _unhandled_input(event: InputEvent) -> void:
	var me := you()
	if event is InputEventMouseButton and event.pressed and GameMain.playing and not TchPad.on():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_next(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event is InputEventMouseMotion and me.alive() and GameMain.playing and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or event.device == TchPad.SWIPE):
		_turn(event.relative * (GameData.CAMERA.thumb if event.device == TchPad.SWIPE else GameData.CAMERA.mouse))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_6:
			number(event.physical_keycode - KEY_1)


func number(n: int) -> void:
	if shop:
		GameMain.buy(you(), n)
	elif n < 3:
		you().want.slot = n


## by: degrees to the right and down.
func _turn(by: Vector2) -> void:
	var me := you()
	var slow := 1.0 / maxf(facts_zoom(me), 1.0)
	if TchPad.on() or Input.get_connected_joypads().size() > 0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		slow *= GameData.CAMERA.help if _on_somebody(me) else 1.0
	me.yaw = wrapf(me.yaw - deg_to_rad(by.x) * slow, -PI, PI)
	me.pitch = clampf(me.pitch - deg_to_rad(by.y) * slow, -1.45, 1.45)
	_turned += by * slow


static func facts_zoom(s: GameSoldier) -> float:
	return s.facts().zoom if s.zoom else 1.0


func _on_somebody(me: GameSoldier) -> bool:
	for s: GameSoldier in GameMain.all:
		if s.side != me.side and s.alive():
			var way := s.global_position + Vector3(0, 1.2, 0) - me.eye()
			if way.length() < 45.0 and way.angle_to(me.ahead()) < 0.05 + 0.4 / way.length():
				return true
	return false


func _next(by: int) -> void:
	var me := you()
	for i in range(1, 3):
		var n := posmod(me.slot + by * i, 3)
		if me.guns[n] != "":
			me.want.slot = n
			return


func _down(what: String) -> bool:
	return KEYS[what].any(func(k: Key) -> bool: return Input.is_physical_key_pressed(k))


func _pad(button: JoyButton) -> bool:
	return Input.is_joy_button_pressed(0, button)


func _physics_process(delta: float) -> void:
	var me := you()
	if not GameMain.playing:
		me.want.merge({"way": Vector2.ZERO, "fire": false, "use": false, "jump": false, "aim": false}, true)
		return
	if control.is_valid():
		var said: Dictionary = control.call()
		me.yaw = said.get("yaw", me.yaw)
		me.pitch = said.get("pitch", me.pitch)
		said.erase("yaw")
		said.erase("pitch")
		me.want.merge(said, true)
		return
	var mouse := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	me.want.way = Input.get_vector("act_left", "act_right", "act_up", "act_down")
	me.want.jump = Input.is_action_pressed("act_jump") and not shop
	var thumbs := TchPad.on()
	var pull := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	var pull_2 := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	me.want.fire = mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (_pad(JOY_BUTTON_X) if thumbs else pull)
	me.want.aim = mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or (_pad(JOY_BUTTON_B) if thumbs else pull_2)
	me.want.use = _down("use") or _pad(JOY_BUTTON_Y if thumbs else JOY_BUTTON_B)
	me.want.load = _down("load") or (pull if thumbs else _pad(JOY_BUTTON_X))
	me.want.crouch = _down("crouch") or _pad(JOY_BUTTON_RIGHT_STICK)
	me.want.walk = _down("walk") or _pad(JOY_BUTTON_LEFT_STICK)
	var now := {"next": _down("next") or (pull_2 if thumbs else _pad(JOY_BUTTON_Y)), "shop": _down("shop") or _pad(JOY_BUTTON_DPAD_UP), "go": Input.is_action_pressed("act_jump")}
	if now.next and not _keys.get("next", false):
		_next(1)
	if now.shop and not _keys.get("shop", false):
		shop = not shop and GameMain.may_buy(me)
	if shop and (now.go and not _keys.get("go", false) or not GameMain.may_buy(me)):
		shop = false
	_keys = now
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.14:
		_turn(stick * stick.length() * GameData.CAMERA.turn * delta)


func shake(how: float) -> void:
	_shake = maxf(_shake, how)


## Somebody has shot: his light if it is ours, dust and holes where it went, a streak through the air.
func seen(who: GameSoldier, gun_: String, hits: Array) -> void:
	var mine := who == through()
	var g: Dictionary = GameData.GUNS[gun_]
	if mine:
		_push = 1.0
		_shake = maxf(_shake, 0.003 * g.weight)
		if gun_ != "knife":
			_flash.light_energy = 1.1
			_spark.position = _hold.position + Vector3(0, 0.055, -g.nose - 0.06)
			_spark.rotation.z = randf() * TAU
			_spark.scale = Vector3.ONE * (0.55 + 0.35 * g.weight) * randf_range(0.8, 1.2) * (0.45 if who.zoom else 1.0)
			_spark.visible = who.facts().zoom < 2.0 or not who.zoom
			_flat = 0.045
	for h: Dictionary in hits:
		if gun_ != "knife":
			_streak(who.eye() + who.ahead() * 0.7 + Vector3(0, -0.09, 0) if not mine else eye.global_transform * Vector3(0.10, -0.09, -0.6), h.at)
		if h.who == null and h.normal != Vector3.ZERO:
			GameBits.burst(self, h.at + h.normal * 0.03, Color("#cdb48a"), 5, 2.4, 0.045)
			_hole(h.at, h.normal)
		elif h.who != null:
			GameBits.burst(self, h.at, Color("#c8d4dc") if not h.head else GameData.COLOURS.light, 7, 2.6, 0.035)      # dust from the cloth, no blood


static var _lines: Array[MeshInstance3D] = []

func _streak(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 2.5:
		return
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.012, 0.012, minf(from.distance_to(to) * 0.5, 7.0))
	line.mesh = box
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.86, 0.55, 0.55)
	line.material_override = m
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(line)
	line.look_at_from_position(from.lerp(to, 0.35), to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.RIGHT)
	var t := line.create_tween().set_parallel()
	t.tween_property(line, "global_position", from.lerp(to, 0.8), 0.06)
	t.tween_property(m, "albedo_color:a", 0.0, 0.07)
	t.chain().tween_callback(line.queue_free)


var _holes: Array[MeshInstance3D] = []

func _hole(at: Vector3, normal: Vector3) -> void:
	var hole := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(0.10, 0.10)
	hole.mesh = disc
	hole.material_override = _dark()
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(hole)
	hole.look_at_from_position(at + normal * 0.006, at - normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT)
	_holes.append(hole)
	if _holes.size() > 60:
		_holes.pop_front().queue_free()


static var _hole_stuff: StandardMaterial3D = null

static func _dark() -> StandardMaterial3D:
	if _hole_stuff == null:
		var im := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var p := (Vector2(x, y) - Vector2(15.5, 15.5)) / 16.0
				var r := p.length() * (1.0 + 0.16 * sin(p.angle() * 5.0) + 0.1 * sin(p.angle() * 9.0))
				im.set_pixel(x, y, Color(0.05, 0.04, 0.03, 0.95).lerp(Color(0.62, 0.52, 0.40, 0.7), smoothstep(0.30, 0.42, r)) * Color(1, 1, 1, 1.0 - smoothstep(0.55, 0.95, r)))
		_hole_stuff = StandardMaterial3D.new()
		_hole_stuff.albedo_texture = ImageTexture.create_from_image(im)
		_hole_stuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hole_stuff.roughness = 1.0
	return _hole_stuff


func new_round() -> void:
	for h in _holes:
		h.queue_free()
	_holes.clear()
	_shown = ""


func _gun(name_: String) -> void:
	if name_ == _shown:
		return
	_shown = name_
	_new = 1.0
	for g: String in _guns:
		_guns[g].visible = g == name_
	if not _guns.has(name_) and ResourceLoader.exists("res://art/%s.glb" % name_):
		var g: Node3D = (load("res://art/%s.glb" % name_) as PackedScene).instantiate()
		_hold.add_child(g)
		g.rotation.y = PI / 2.0                 # it points along +X, the eye along -Z
		GameToon.dress(g)
		for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in m.mesh.get_surface_count():     # drawn nearer than it is: it never sticks in a wall
				var own := m.get_active_material(i).duplicate() as BaseMaterial3D
				own.use_z_clip_scale = true
				own.z_clip_scale = 0.35
				m.set_surface_override_material(i, own)
		_guns[name_] = g


func _process(delta: float) -> void:
	var s := through()
	if s == null:
		return
	if GameMain.eyes != s:
		if GameMain.eyes != null and is_instance_valid(GameMain.eyes):
			GameMain.eyes.body.ghost(false)
		GameMain.eyes = s
		s.body.ghost(true)
		_shown = ""
	_gun(s.gun())
	var g := s.facts()
	var flat := Vector2(s.velocity.x, s.velocity.z).length()
	if s.is_on_floor() and not _was_on:
		_dip = 1.0
	_was_on = s.is_on_floor()
	_dip = lerpf(_dip, 0.0, minf(delta * 9.0, 1.0))
	_push = lerpf(_push, 0.0, minf(delta * (13.0 if g.weight < 3 else 7.0), 1.0))
	_new = maxf(_new - delta * 3.4, 0.0)
	_shake = maxf(_shake - delta * 0.05, 0.0)
	_flat -= delta
	if _flat <= 0.0:
		_flash.light_energy = 0.0
		_spark.visible = false
	# the eye: where he looks, and two thirds of what the pattern does to the gun
	var t := Time.get_ticks_msec() * 0.001
	var fall := 0.0
	_fell = minf(_fell + delta * 2.2, 1.0) if not s.alive() else 0.0
	if not s.alive():
		fall = 1.0 - pow(1.0 - _fell, 3.0)
	var look := Vector3(s.pitch + deg_to_rad(s.kick.y * 0.66), s.yaw - deg_to_rad(s.kick.x * 0.66), fall * 0.9)
	eye.global_transform = Transform3D(Basis.from_euler(look), s.eye() - Vector3(0, 0.05 * _dip + 1.15 * fall, 0) + Vector3(sin(t * 91.0), cos(t * 77.0), 0) * _shake)
	var near := 1.0 / tan(deg_to_rad(GameData.CAMERA.wide * 0.5)) * facts_zoom(s)
	var view := get_viewport().get_visible_rect().size
	if view.y > view.x:
		near /= minf(sqrt(view.y / view.x), 1.3)
	eye.fov = lerpf(eye.fov, rad_to_deg(2.0 * atan(1.0 / near)), minf(delta * 16.0, 1.0))
	# the gun lags behind the eye, swings with the steps, leans into the way he goes, jumps back with a shot
	var scope: bool = s.zoom and g.zoom > 2.0
	_hold.visible = s.alive() and not scope
	var goal := Vector3(clampf(-_turned.x * 0.0022, -0.03, 0.03), clampf(_turned.y * 0.0022, -0.03, 0.03), 0.0)
	_turned = Vector2.ZERO
	var side := (Basis(Vector3.UP, -s.yaw) * s.velocity).x
	goal.z = clampf(-side * 0.012, -0.07, 0.07)
	_soft = _soft.lerp(goal, minf(delta * 10.0, 1.0))
	_walked += flat * delta * (1.0 if s.is_on_floor() else 0.0)
	var bob := clampf(flat / 5.0, 0.0, 1.0) * (0.25 if s.zoom else 1.0)
	var step := _walked / 1.9 * PI
	var at: Vector3 = g.at
	if s.zoom:
		at = Vector3(0.0, -g.sight, at.z)
	_tap = lerpf(_tap, 1.0 if s.zoom else 0.0, minf(delta * 15.0, 1.0))
	at = (g.at as Vector3 * Vector3(clampf(view.x / view.y * 1.1, 0.35, 1.0), 1, 1)).lerp(at, _tap)          # upright the picture is narrow: the gun comes in
	var load_part := 0.0
	if s.loading > 0.0:
		load_part = sin(clampf(1.0 - s.loading / g.load, 0.0, 1.0) * PI)
	var cut := sin(_push * PI) if _shown == "knife" else 0.0
	_hold.position = Vector3(at.x + _soft.x + cos(step) * 0.007 * bob - cut * 0.13, at.y + _soft.y - absf(sin(step)) * 0.009 * bob - 0.045 * _dip - 0.24 * _new * _new - 0.10 * load_part, -at.z + (0.012 + 0.022 * g.weight) * _push - cut * 0.16)
	_hold.rotation = Vector3(deg_to_rad((1.6 + 1.7 * g.weight) * _push * (0.4 if s.zoom else 1.0)) - 0.9 * _new * _new - 0.42 * load_part - _soft.y * 1.5, _soft.x * 1.6 + 0.5 * cut, _soft.z + 0.55 * load_part - 0.9 * cut)
