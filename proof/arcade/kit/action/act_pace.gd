class_name ActPace
extends Node
## Keeps a smooth game (ActPixelView from 540 lines on) at its speed on weak machines: phones, browsers.
##   ActPace.on(view, func(level: int) -> void: ...)       the game gets the level at once and whenever it changes: 0 everything .. 3 the least. It leaves out what it can spare
##   ActPace.choice = "auto"                               "high", "medium", "low" stay where they are put; "auto" looks how long the pictures take
##   ActPace.most = 60                                     or 30: half the work, and it never stutters
##   ActPace.shows = true                                  a line in the corner: pictures a second, how long the script works, how large the picture is
## What it saves by itself is dots: the picture is drawn smaller and shown as large as before. It remembers its level for the next room (static).
## A step that comes late is not made up for without end (STEPS): the game goes slower for a moment, but fingers are still heard.

const PARTS: Array[float] = [1.0, 0.78, 0.62, 0.48]     # of each side of the picture
const LEVELS: Dictionary = {"high": 0, "medium": 1, "low": 3}
const CHOICES: Array[String] = ["auto", "high", "medium", "low"]
const PHONE: int = 2                       # where "auto" begins on a phone
const LOOK: int = 40                       # pictures that are timed together
const REST: int = 45                       # pictures after a start or a change that say nothing
const LATE: float = 1.12                   # so much longer than it should take is late
const GOOD: int = 12                       # looks in a row on time before one level more is tried, once
const STEPS: int = 3                       # physics steps for one picture at most
const STALL: float = 0.25                  # seconds: something was loaded, that says nothing
const ROOM: int = 3                        # a limit of exactly 30 leaves out every picture that comes a hair early

static var choice: String = "auto"
static var most: int = 60
static var shows: bool = false
static var level: int = -1                 # -1: nobody has looked yet
static var tight: int = -1                 # this level was tried and is too much for this machine
static var tired: bool = false             # even the least is too much for 60: an even 30

var view: ActPixelView
var tell: Callable
var fps: float = 60.0
var script_ms: float = 0.0
var _n: int = -REST
var _took: float = 0.0
var _late: int = 0
var _good: int = 0
var _begin: int = 0
var _line: Label


static func on(of: ActPixelView, says: Callable) -> ActPace:
	var p := ActPace.new()
	p.view = of
	p.tell = says
	of.add_child(p)
	return p


static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("web") and DisplayServer.is_touchscreen_available()


## What the next room should be built for, before there is a picture.
static func now() -> int:
	if choice != "auto":
		return LEVELS.get(choice, 0)
	return level if level >= 0 else PHONE if is_phone() else 0


## The player has set something: forget what was found out.
static func again() -> void:
	level = -1
	tight = -1
	tired = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_tree().physics_frame.connect(_begins)
	get_tree().process_frame.connect(_begins)
	RenderingServer.frame_pre_draw.connect(_ends)
	use()


## Takes what is set, at once.
func use() -> void:
	Engine.max_physics_steps_per_frame = STEPS
	level = now()
	view.part = PARTS[level]
	_paces()
	_rests()
	tell.call(level)
	if shows and _line == null:
		var over := CanvasLayer.new()
		over.layer = 90
		add_child(over)
		_line = Label.new()
		_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6)
		_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_line.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_line.add_theme_font_size_override("font_size", 20)
		_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		_line.add_theme_constant_override("outline_size", 6)
		over.add_child(_line)
	if _line != null:
		_line.visible = shows


static func goal() -> int:
	return 30 if tired or most == 30 else 60


func _paces() -> void:
	Engine.max_fps = 30 + ROOM if goal() == 30 else 0


func _rests() -> void:
	_n = -REST
	_took = 0.0
	_late = 0
	_good = 0


func _begins() -> void:
	if _begin == 0:
		_begin = Time.get_ticks_usec()


func _ends() -> void:
	if _begin > 0:
		script_ms = lerpf(script_ms, (Time.get_ticks_usec() - _begin) / 1000.0, 0.05)
		_begin = 0


func _exit_tree() -> void:
	Engine.max_fps = 0


func _process(delta: float) -> void:
	if delta <= 0.0 or delta > STALL:
		return
	fps = lerpf(fps, 1.0 / delta, 0.05)
	if _line != null and shows and Engine.get_process_frames() % 20 == 0:
		_line.text = "%d FPS   script %.1f ms   picture %d%%" % [roundi(fps), script_ms, roundi(view.part * 100)]
	if choice == "auto":
		times(delta)


## One picture that took so long. Tests call it by hand.
func times(delta: float) -> void:
	_n += 1
	if _n <= 0:
		return
	_took += delta
	if _n < LOOK:
		return
	var each := _took / _n * goal()
	_n = 0
	_took = 0.0
	if each > LATE:
		_good = 0
		_late += 1
		if _late < 2 and each < LATE * 1.5:             # one look can be bad luck, twice as slow is none
			return
		if level < PARTS.size() - 1:
			tight = level
			_goes(level + 1)
		elif not tired and most != 30:
			tired = true
			_paces()
			_rests()
	else:
		_late = 0
		_good += 1
		if _good >= GOOD and level > 0 and level - 1 > tight and not tired:
			_goes(level - 1)


func _goes(to: int) -> void:
	level = to
	view.part = PARTS[level]
	_rests()
	tell.call(level)
