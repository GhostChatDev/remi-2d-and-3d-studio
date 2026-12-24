class_name CityBudget
extends Node
## Keeps a street smooth on every machine: three settings, and a watcher that measures how long a picture takes and gives way softly.
##   var b := CityBudget.new(); add_child(b)
##   b.traffic = traffic; b.walkers = walkers; b.sun = sun; b.mirror = mirror; b.view = get_viewport()      (each may be left out)
##   b.use("light")                       # "light" (phones, 4 GB), "middle" (6 GB), "high"; b.use() guesses
##   b.changed.connect(func(now: Dictionary) -> void: ...)      # for things of your own: now["busy"], now["shadow_m"] ...
## When pictures take too long it goes down one step; up again only after a long good time, and later each time that was wrong.

signal changed(now: Dictionary)

## people, cars: how many there are at most. bodies: which row of the tables REACH counts. shadow_m: metres the sun's shadow reaches,
## shadow_dots: width of its picture, shadow_parts: 1 or 2. mirror_dots: width of the picture in the wet road, 0 = none.
## smooth: 0, 2 or 4 looks for every dot at the edges of things. scale: share of the width and height in which the world is drawn.
## shadow_lift: how far the shadow is pushed off a surface, in dots of the shadow (too little = stripes on cars and coats).
## detail_px: how many dots a shape may be off when far shapes get simpler. small: share of steam, leaves and birds.
const SETTINGS: Dictionary = {
	"light": {"people": 14, "cars": 8, "bodies": "light", "shadow_m": 22.0, "shadow_dots": 1024, "shadow_parts": 1, "shadow_lift": 2.6, "mirror_dots": 256, "smooth": 2, "scale": 0.9, "detail_px": 4.5, "small": 0.5, "goal_ms": 33.3},
	"middle": {"people": 28, "cars": 13, "bodies": "middle", "shadow_m": 34.0, "shadow_dots": 2048, "shadow_parts": 1, "shadow_lift": 1.8, "mirror_dots": 384, "smooth": 2, "scale": 1.0, "detail_px": 2.0, "small": 1.0, "goal_ms": 16.7},
	"high": {"people": 40, "cars": 17, "bodies": "high", "shadow_m": 50.0, "shadow_dots": 4096, "shadow_parts": 2, "shadow_lift": 1.2, "mirror_dots": 640, "smooth": 4, "scale": 1.0, "detail_px": 1.0, "small": 1.0, "goal_ms": 16.7}}
## What is taken away, one after the other: shares of the setting. First what nobody misses.
const STEPS: Array[Dictionary] = [
	{"scale": 1.0, "busy": 1.0, "shadow": 1.0, "mirror": 1.0, "small": 1.0},
	{"scale": 0.88, "busy": 1.0, "shadow": 1.0, "mirror": 1.0, "small": 1.0},
	{"scale": 0.88, "busy": 0.75, "shadow": 0.75, "mirror": 1.0, "small": 0.5},
	{"scale": 0.77, "busy": 0.75, "shadow": 0.75, "mirror": 0.5, "small": 0.5},
	{"scale": 0.70, "busy": 0.5, "shadow": 0.5, "mirror": 0.5, "small": 0.0},
	{"scale": 0.62, "busy": 0.35, "shadow": 0.0, "mirror": 0.0, "small": 0.0}]
const TOO_SLOW: float = 1.22           ## times the goal: above that a second counts as slow
const FINE: float = 1.07               ## times the goal: below that a second counts as good
const SLOW_S: int = 4                  ## slow seconds in a row until it goes down
const REST_S: float = 2.0              ## seconds after a change that are not judged
const GOOD_S: float = 25.0             ## good seconds until it tries to go up
const GOOD_MOST_S: float = 800.0       ## the longest it waits, after it was wrong several times
const REGRET_S: float = 30.0           ## going down again within this time after going up = that was wrong
const HICCUP_MS: float = 250.0         ## a picture that takes longer is loading or a hidden window: not judged

var traffic: Node3D
var walkers: Node3D
var sun: DirectionalLight3D
var mirror: SubViewport
var view: Viewport
var small: Array[Node] = []            ## anything with a number "much" from 0 to 1 (CityDrift, CityBirds)
var watching: bool = true
var setting: String = "middle"
var step: int = 0                      ## how far down it is now, 0 = nothing taken away
var second_ms: float = 0.0             ## how long a picture took in the last second, on average

var _sum: float = 0.0
var _n: int = 0
var _slow: int = 0
var _good: float = 0.0
var _rest: float = REST_S
var _need: float = GOOD_S
var _since_up: float = 1e9


## Which setting fits this machine? Asks for its memory; a phone and a web page never get more than "light" and "middle".
static func guess() -> String:
	var gb := float(OS.get_memory_info().get("physical", -1)) / 1073741824.0
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return "light"
	if OS.has_feature("web") or gb <= 0.0:
		return "middle"
	return "light" if gb < 5.0 else ("middle" if gb < 10.0 else "high")


func use(which: String = "") -> void:
	setting = which if SETTINGS.has(which) else guess()
	step = 0
	_need = GOOD_S
	_begin()
	apply()


## All numbers as they are now: the setting with the steps taken off.
func now() -> Dictionary:
	var s: Dictionary = SETTINGS[setting].duplicate()
	var t := STEPS[step]
	s["setting"] = setting
	s["step"] = step
	s["scale"] *= t["scale"]
	s["busy"] = t["busy"]
	s["shadow_m"] *= t["shadow"]
	s["mirror_dots"] = roundi(s["mirror_dots"] * t["mirror"])
	s["small"] *= t["small"]
	return s


## Hands the numbers to everything it knows.
func apply() -> void:
	var n := now()
	if traffic != null:
		traffic.set("machine", n["bodies"])
		traffic.set("busy", minf(1.0, n["cars"] * float(n["busy"]) / maxf(1.0, (traffic.get("cars") as Array).size())))
		traffic.set("shadow_reach", n["shadow_m"])
	if walkers != null:
		walkers.set("machine", n["bodies"])
		walkers.set("busy", minf(1.0, n["people"] * float(n["busy"]) / maxf(1.0, (walkers.get("walkers") as Array).size())))
		walkers.set("shadow_reach", n["shadow_m"] * 0.8)
	if sun != null:
		if not sun.has_meta("shadow"):
			sun.set_meta("shadow", sun.shadow_enabled)       # a sun without shadow (the moon) stays without
		sun.shadow_enabled = sun.get_meta("shadow") and n["shadow_m"] > 0.0
		sun.directional_shadow_max_distance = maxf(1.0, n["shadow_m"])
		sun.shadow_normal_bias = n["shadow_lift"]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if n["shadow_parts"] == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
		RenderingServer.directional_shadow_atlas_set_size(n["shadow_dots"], true)
	if mirror != null:
		var w := maxi(16, n["mirror_dots"])
		if mirror.size.x != w:
			mirror.size = Vector2i(w, w * 9 / 16)
		mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if n["mirror_dots"] > 0 else SubViewport.UPDATE_DISABLED
	if view != null:
		view.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}[n["smooth"]]
		view.scaling_3d_scale = n["scale"]
		view.mesh_lod_threshold = n["detail_px"]
	for o in small:
		o.set("much", n["small"])
	changed.emit(n)


func _process(dt: float) -> void:
	if watching:
		tell(dt * 1000.0)


## One picture took so many milliseconds. Returns true if that changed the step. Can be fed by hand, for tests.
func tell(ms: float) -> bool:
	if ms > HICCUP_MS or ms <= 0.0:
		_begin()
		return false
	_rest -= ms / 1000.0
	if _rest > 0.0:
		return false
	_sum += ms
	_n += 1
	if _sum < 1000.0:
		return false
	second_ms = _sum / _n                                   # one long picture among sixty hardly counts
	var share := second_ms / float(SETTINGS[setting]["goal_ms"])
	_since_up += _sum / 1000.0
	_sum = 0.0
	_n = 0
	_slow = _slow + 1 if share > TOO_SLOW else 0
	_good = _good + 1.0 if share < FINE else (0.0 if share > TOO_SLOW else _good)
	if _slow >= SLOW_S and step < STEPS.size() - 1:
		if _since_up < REGRET_S:
			_need = minf(_need * 2.0, GOOD_MOST_S)           # going up was wrong: wait twice as long the next time
		_go(step + 1)
		return true
	if _good >= _need and step > 0:
		_go(step - 1)
		_since_up = 0.0
		return true
	return false


func _begin() -> void:
	_sum = 0.0
	_n = 0
	_slow = 0
	_rest = REST_S


func _go(to: int) -> void:
	step = to
	_good = 0.0
	_begin()
	apply()
