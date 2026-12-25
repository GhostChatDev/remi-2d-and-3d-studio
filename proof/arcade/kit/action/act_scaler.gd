class_name ActScaler
extends Node
## Draws a smooth picture (ActPixelView from 540 lines on) smaller and shows it large and crisp again, as far as the machine needs it. For phones.
##   var s := ActScaler.on(view)                 by itself: looks how long the pictures take, and goes down or up a level
##   s.choose("fine")                            "auto", "fine", "middle", "fast": what a player sets
##   s.changed.connect(func(level) -> void: ...)   0 the whole picture ... 3 the smallest; whoever draws more than he has to can save too
## The world inside keeps its size: a hero stands where he stood, only with fewer dots.

signal changed(level: int)

const PARTS: Array[float] = [1.0, 0.82, 0.67, 0.5]        # of each side of the picture
const CHOICES: Dictionary = {"auto": -1, "fine": 0, "middle": 1, "fast": 3}
const LOOKS: int = 50                      # pictures that are timed together
const SLOW: float = 1.0 / 50.0             # seconds for one of them that are too long: a level down
const QUICK: float = 1.0 / 57.0            # and so quick that the level above is tried
const WAITS: int = 14                      # looks in a row that were quick before that
const PAUSE: float = 0.25                  # seconds: a room was loaded, that says nothing
const UPSCALE: Shader = preload("act_upscale.gdshader")

var view: ActPixelView
var choice: String = "auto"
var level: int = 0
var fps: float = 60.0
var _took: float = 0.0
var _n: int = -30                          # the first pictures are always slow
var _quick: int = 0
var _worst: int = 0                        # a level that was tried and was too slow is not tried again
var _goal: float = 1.0                     # one more: how much of the machine's time a picture may take when the player wants only 30 a second


static func on(of: ActPixelView) -> ActScaler:
	var s := ActScaler.new()
	s.view = of
	of.add_child(s)
	s.level = -1
	s.choose("auto")
	return s


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func choose(word: String) -> void:
	choice = word if CHOICES.has(word) else "auto"
	_n = -30
	_took = 0.0
	_quick = 0
	_worst = 0
	_goes(CHOICES[choice] if choice != "auto" else 2 if is_phone() else 0)


## 30 pictures a second: half the work, for the battery.
func thirty(yes: bool) -> void:
	Engine.max_fps = 30 if yes else 0
	_goal = 2.0 if yes else 1.0
	_n = -30


func _goes(to: int) -> void:
	to = clampi(to, 0, PARTS.size() - 1)
	if to == level:
		return
	level = to
	view.part = PARTS[level]
	changed.emit(level)


func _process(delta: float) -> void:
	if delta <= 0.0 or delta > PAUSE:
		return
	fps = lerpf(fps, 1.0 / delta, 0.05)
	if choice == "auto":
		times(delta)


## One picture that took so long. Tests call it by hand.
func times(delta: float) -> void:
	_n += 1
	if _n <= 0:
		return
	_took += delta
	if _n < LOOKS:
		return
	var each := _took / _n
	_n = 0
	_took = 0.0
	if each > SLOW * _goal and level < PARTS.size() - 1:
		_worst = maxi(_worst, level + 1)
		_quick = 0
		_n = -10
		_goes(level + 1)
	elif each < QUICK * _goal:
		_quick += 1
		if _quick >= WAITS and level > _worst:
			_quick = 0
			_n = -10
			_goes(level - 1)
	else:
		_quick = 0
