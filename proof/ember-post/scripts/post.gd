class_name EmberPost
extends Node2D
## The game: carry every ember to the last lamp. Lamps on the way save the place. Falling, brambles
## and sweepers send the fox back to the last lamp; nothing collected is lost.

enum State { TITLE, PLAYING, WON }

const T: float = Fox.T
const BASE_Y: float = 14.0 * T          # px, the y of ground height 0
const RESPAWN: float = 0.5              # s
const SWEEP: float = 2.0 * T            # px a sweeper goes to each side
const SWEEP_SPEED: float = 1.6          # turns of the sine per 2 pi seconds
const LOOK_AHEAD: float = 3.0 * T       # px
const LIFT_TOP: float = 9.0 * T         # px above height 0 where rising air ends
const KEYS: Dictionary = {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE, KEY_W, KEY_UP]}
const PAD: Dictionary = {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "jump": JOY_BUTTON_A}
const TEXT: Dictionary = {
	"en": ["EMBER POST", "Run  A D / stick / arrows     Jump  Space / A\nPress jump", "Five embers, one night. Somebody is waiting for each of them.",
		"The last lamp catches. Down in the yard, a man counts to a hundred.", "%d / %d embers", "The lamp needs every ember.", "%.1f s. Falls: %d. Press jump to run again."],
	"fr": ["EMBER POST", "Courir  A D / stick / flèches     Sauter  Espace / A\nAppuyez sur saut", "Cinq braises, une nuit. Quelqu'un attend chacune d'elles.",
		"La dernière lampe prend. En bas, dans la cour, un homme compte jusqu'à cent.", "%d / %d braises", "La lampe a besoin de toutes les braises.", "%.1f s. Chutes : %d. Appuyez sur saut pour recommencer."]}

var state: State = State.TITLE
var fox: Fox
var camera: Camera2D
var view: Scenery
var start: Vector2
var saved_at: Vector2
var embers: Array[Dictionary] = []      # {pos, taken}
var lamps: Array[Dictionary] = []       # {pos, lit}
var brambles: Array[Vector2] = []
var sweepers: Array[Vector2] = []
var lifts: Dictionary = {}              # column -> true
var goal: Vector2
var clock: float = 0.0
var falls: int = 0
var down: float = 0.0                   # s until the fox is back
var big: Label
var small: Label
var counter: Label
var words: Array = TEXT.en
var played: Dictionary = {}


func _ready() -> void:
	words = TEXT.get(OS.get_locale_language(), TEXT.en)
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
			for key: Key in KEYS[action]:
				var k := InputEventKey.new()
				k.physical_keycode = key
				InputMap.action_add_event(action, k)
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = PAD[action]
			InputMap.action_add_event(action, b)
			if action != "jump":
				var a := InputEventJoypadMotion.new()
				a.device = -1
				a.axis = JOY_AXIS_LEFT_X
				a.axis_value = -1.0 if action == "left" else 1.0
				InputMap.action_add_event(action, a)
	_read_level()
	view = Scenery.new(self)
	add_child(view)
	fox = Fox.new()
	fox.z_index = 2
	fox.jumped.connect(play_sound.bind("jump"))
	fox.landed.connect(play_sound.bind("land"))
	add_child(fox)
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = int(Level.land().length() * T)
	camera.limit_bottom = int(BASE_Y + 2.0 * T)
	add_child(camera)
	var hud := CanvasLayer.new()
	add_child(hud)
	big = _label(hud, 72, 150.0)
	small = _label(hud, 28, 270.0)
	counter = _label(hud, 26, 24.0)
	_touch(hud)
	if DisplayServer.get_name() != "headless":
		var music := AudioStreamPlayer.new()
		music.stream = load("res://sound/music.wav")
		music.volume_db = -16.0
		music.finished.connect(music.play)
		add_child(music)
		music.play()
	new_run()
	state = State.TITLE
	_say(words[0], words[1])
	fox.frozen = true


func _label(parent: Node, size: int, y: float) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position.y = y
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#fff0d0"))
	l.add_theme_color_override("font_outline_color", Color("#2a1430"))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


## Three big touch buttons, only on a touch screen. They press the same actions as the keys.
func _touch(hud: CanvasLayer) -> void:
	if not DisplayServer.is_touchscreen_available():
		return
	var i := 0
	for action: String in KEYS:
		var b := Button.new()
		b.text = ["<", ">", "^"][i]
		b.focus_mode = Control.FOCUS_NONE
		b.modulate.a = 0.6
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if action == "jump" else Control.PRESET_BOTTOM_LEFT)
		b.offset_left = -170.0 if action == "jump" else 30.0 + i * 140.0
		b.offset_right = b.offset_left + 120.0
		b.offset_top = -150.0
		b.offset_bottom = -30.0
		b.button_down.connect(func() -> void: Input.action_press(action))
		b.button_up.connect(func() -> void: Input.action_release(action))
		hud.add_child(b)
		i += 1


static func ground_y(column: int) -> float:
	var l := Level.land()
	return BASE_Y + 9.0 * T if column < 0 or column >= l.length() or l[column] == "." else BASE_Y - int(l[column]) * T


func _read_level() -> void:
	var land := Level.land()
	var things := Level.things()
	var from := 0
	for x in land.length() + 1:   # one solid box per flat stretch, so there are no seams to trip on
		if x == land.length() or land[x] != land[from]:
			if land[from] != ".":
				_solid(Rect2(from * T, ground_y(from), (x - from) * T, 12.0 * T))
			from = x
	_solid(Rect2(-T, -20.0 * T, T, 60.0 * T))
	_solid(Rect2(land.length() * T, -20.0 * T, T, 60.0 * T))
	for x in things.length():
		var at := Vector2((x + 0.5) * T, ground_y(x))
		match things[x]:
			"s": start = at - Vector2(0, Fox.SIZE.y * 0.5 + 1.0)
			"o": embers.append({"pos": at - Vector2(0, 0.9 * T), "taken": false})
			"O": embers.append({"pos": at - Vector2(0, 3.2 * T), "taken": false})
			"^": brambles.append(at)
			"L": lamps.append({"pos": at, "lit": false})
			"m": sweepers.append(at)
			"u": lifts[x] = true
			"G": goal = at


func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func sweeper_x(i: int) -> float:
	return sweepers[i].x + SWEEP * sin(clock * SWEEP_SPEED + i)


func taken() -> int:
	return embers.filter(func(e: Dictionary) -> bool: return e.taken).size()


func new_run() -> void:
	state = State.PLAYING
	clock = 0.0
	falls = 0
	down = 0.0
	for e in embers:
		e.taken = false
	for l in lamps:
		l.lit = false
	saved_at = start
	fox.position = start
	fox.velocity = Vector2.ZERO
	fox.deaf = 0.05
	fox.frozen = false
	camera.position = fox.position
	_say("", words[2])


func _say(title: String, line: String) -> void:
	big.text = title
	big.add_theme_font_size_override("font_size", 72 if title == words[0] else 36)
	small.text = line


func play_sound(id: String) -> void:
	played[id] = played.get(id, 0) + 1
	if DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer.new()
	p.stream = load("res://sound/%s.wav" % id)
	p.volume_db = -10.0
	p.pitch_scale = randf_range(0.94, 1.06)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func hurt() -> void:
	if down > 0.0:
		return
	falls += 1
	down = RESPAWN
	fox.frozen = true
	play_sound("hit")


func _physics_process(delta: float) -> void:
	counter.text = words[4] % [taken(), embers.size()] if state == State.PLAYING else ""
	if state != State.PLAYING:
		if Input.is_action_just_pressed("jump"):
			new_run()
		return
	clock += delta
	if clock > 5.0 and small.text == words[2]:
		_say("", "")
	if down > 0.0:
		down -= delta
		if down <= 0.0:
			fox.position = saved_at
			fox.frozen = false
		return
	var p := fox.position
	var column := int(p.x / T)
	fox.in_updraft = lifts.has(column) and p.y > BASE_Y - LIFT_TOP
	for e in embers:
		if not e.taken and p.distance_to(e.pos) < 1.0 * T:
			e.taken = true
			play_sound("key")
	for l in lamps:
		if not l.lit and absf(p.x - l.pos.x) < 0.8 * T:
			l.lit = true
			saved_at = l.pos - Vector2(0, Fox.SIZE.y * 0.5 + 1.0)
			play_sound("lamp")
	var feet := p.y + Fox.SIZE.y * 0.5
	for b in brambles:
		if absf(p.x - b.x) < 0.75 * T and feet > b.y - 0.55 * T:
			hurt()
	for i in sweepers.size():
		if absf(p.x - sweeper_x(i)) < 0.9 * T and feet > sweepers[i].y - 0.8 * T:
			hurt()
	if p.y > BASE_Y + 3.0 * T:
		hurt()
	if absf(p.x - goal.x) < 0.9 * T:
		if taken() == embers.size():
			state = State.WON
			fox.frozen = true
			play_sound("lamp")
			_say(words[3], words[6] % [clock, falls])
		else:
			_say("", words[5])


func _process(delta: float) -> void:
	var want := fox.position + Vector2(fox.facing * LOOK_AHEAD, -2.0 * T)
	camera.position = camera.position.lerp(want, 1.0 - exp(-5.0 * delta))
