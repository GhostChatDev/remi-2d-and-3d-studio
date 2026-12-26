class_name ActScaler
extends Node
## Draws a smooth picture (ActPixelView from 540 lines on) smaller and shows it large and crisp again, as far as the machine needs it. For phones.
##   var s := ActScaler.on(view)                 by itself: looks how long the pictures take, and goes down or up a level
##   s.choose("fine")                            "auto", "low", "medium", "high", "ultra": what a player sets (or "fine", "middle", "fast")
##   s.changed.connect(func(level) -> void: ...)   0 the whole picture ... 3 the smallest; whoever draws more than he has to can save too
## The world inside keeps its size: a hero stands where he stood, only with fewer dots.

signal changed(level: int)

const PARTS: Array[float] = [1.0, 0.82, 0.67, 0.5]        # of each side of the picture
const CHOICES: Dictionary = {"auto": -1, "fine": 0, "middle": 1, "fast": 3, "ultra": 0, "high": 1, "medium": 2, "low": 3}
const LOOKS: int = 50                      # pictures that are timed together
const HITCH: float = 1.0 / 20.0            # one picture counts no longer than this: a single stutter says nothing about the machine
const SETTLES: int = 120                   # pictures after a new room that say nothing: its pictures are made and its shaders built then
const SLOW: float = 1.0 / 55.0             # seconds for one of them that are too long: a level down
const QUICK: float = 1.0 / 58.0            # and so quick that the level above is tried
const WAITS: int = 14                      # looks in a row that were quick before that
const PAUSE: float = 0.25                  # seconds: a room was loaded, that says nothing
const UPSCALE: Shader = preload("act_upscale.gdshader")
const LIGHT: Shader = preload("act_upscale_light.gdshader")          # the same with half the samples, from LIGHT_FROM on
const LIGHT_FROM: float = 0.7              # parts below it
const HALF: int = 33                       # 30 pictures a second on a screen of 60: with exactly 30 a picture that is a hair early would be left out
const WHOLE: int = 65                      # on a phone: a screen of 120 gets every second picture, always; one of 60 gets all

var view: ActPixelView
var choice: String = "auto"
var level: int = 0
var fps: float = 60.0
var _took: float = 0.0
var _n: int = -30                          # the first pictures are always slow
var _quick: int = 0
var _worst: int = 0                        # a level that was tried and was too slow is not tried again
var whole: int = WHOLE if is_phone() else 0           # pictures a second at most when nothing is halved, 0: as many as the screen shows
var steady: bool = false                   # as small as it goes and still too slow: then an even 30, that looks better than 45 with gaps
var _slow: int = 0                         # looks in a row that were too slow on the smallest level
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
	if steady:
		thirty(false)
	_goes(CHOICES[choice] if choice != "auto" else 2 if is_phone() else 0)


## What a player sets: 30, 60, or 0 for as many as his screen shows.
func paces(most: int) -> void:
	whole = WHOLE if most == 60 else 0
	thirty(most == 30)


## A new room, or anything else that took long: the next pictures say nothing, and a steady 30 gets another chance at more. A level
## that was too slow stays tried (_worst): only the number of pictures a second is tried again.
func settles() -> void:
	if steady:
		thirty(false)
	_n = -SETTLES
	_took = 0.0
	_quick = 0
	_slow = 0


## 30 pictures a second: half the work, for the battery.
func thirty(yes: bool) -> void:
	steady = false
	_slow = 0
	_paces(yes)


func _paces(half: bool) -> void:
	Engine.max_fps = HALF if half else whole
	_goal = 2.0 if half else 1.0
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
	_took += minf(delta, HITCH)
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
	elif each > SLOW * _goal and _goal == 1.0:
		_slow += 1
		if _slow >= 3:
			steady = true
			_paces(true)
	elif each < QUICK * _goal:
		_quick += 1
		if _quick >= WAITS and level > _worst:
			_quick = 0
			_n = -10
			_goes(level - 1)
	else:
		_quick = 0
