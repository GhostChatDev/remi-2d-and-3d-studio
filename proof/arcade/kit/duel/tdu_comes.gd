class_name TduComes
extends RefCounted
## How somebody comes to the first round: from above, out of leaves, running, walking, and then his own first word with the weapon. A picture only, the rules begin after it.
##   f.comes = TduComes.new(f)      f.comes.step()      in every step until STEPS; done() cuts it short when a player presses something
## Places are counted from where the fight begins: mm away from the other one, mm high.

const STEPS: int = 98
const LANDS: int = 9                       ## steps of the landing
const BY_FEET: Array[String] = ["run", "walk"]
## way: [until step, how, mm out, mm high]; the first entry is where he begins. ash: steps in which he comes out of leaves. blow: [clip, step it begins, step it lands]
## Each matter has its own; the word `comes` in an entry of PEOPLE names another, or is a whole one like these.
const HOW: Dictionary = {
	"ink": {"way": [[0, "", 2700, 5600], [22, "fall", 2300, 0], [31, "land", 2300, 0], [54, "run", 0, 0]], "blow": ["twister", 58, 72]},
	"water": {"way": [[0, "", 900, 5800], [6, "wait", 900, 5800], [34, "fall", 0, 0], [46, "land", 0, 0]], "blow": ["great_round", 50, 70]},
	"coin": {"heavy": true, "way": [[0, "", 1500, 6200], [24, "fall", 1300, 0], [38, "land", 1300, 0], [72, "walk", 0, 0]], "blow": ["tock", 72, 84]},
	"flame": {"way": [[0, "", 1300, 0], [36, "wait", 1300, 0], [68, "walk", 0, 0]], "ash": 38, "blow": ["turn", 66, 82]},
	"bait": {"way": [[0, "", 2800, 3600], [32, "leap", 0, 0], [43, "land", 0, 0]], "blow": ["over", 50, 70]}}

var f: TduFighter
var clock: int = 0
var how: Dictionary
var said: Array[String] = []           ## in this step: "lands", "foot", "blow"
var _gone: float = 0.0                 # px he has walked: his feet go with it
var _foot: int = 0


func _init(of: TduFighter) -> void:
	f = of
	var is_: Variant = f.one.get("comes", f.one.matter)
	how = is_ if is_ is Dictionary else HOW[is_]


## Away from the other one: 1 or -1.
func side() -> float:
	return -1.0 if f.body.x < f.other.x else 1.0


func over() -> bool:
	return clock >= STEPS


func step() -> void:
	said.clear()
	var was := at(clock)
	clock += 1
	var now := at(clock)
	_gone += absf(now.x - was.x) * TduBook.PX
	if kind(clock - 1) == "land" and kind(clock - 2) != "land":          # a step later: then his feet are seen on the ground
		said.append("lands")
	if kind(clock) in BY_FEET:
		var foot := floori(_gone / _stride() * 2.0)
		if foot != _foot:
			_foot = foot
			said.append("foot")
	if clock == int(how.blow[2]):
		said.append("blow")
	if how.has("ash"):
		f.skin_.body.ash(1.0 - smoothstep(0.0, 1.0, clock / float(how.ash)))


## He stands where the fight begins, whole.
func ends() -> void:
	if how.has("ash"):
		f.skin_.body.ash(0.0)


func _part(t: int) -> Array:                   # [the entry before, this one, how far in it]
	var way: Array = how.way
	for i in range(1, way.size()):
		if t <= int(way[i][0]):
			return [way[i - 1], way[i], (t - int(way[i - 1][0])) / float(int(way[i][0]) - int(way[i - 1][0]))]
	return [way[-1], [STEPS, "stands", way[-1][2], way[-1][3]], 0.0]


func kind(t: int) -> String:
	return _part(maxi(t, 0))[1][1]


## mm out, mm high.
func at(t: int) -> Vector2:
	var p := _part(t)
	var k: float = p[2]
	var from := Vector2(p[0][2], p[0][3])
	var to := Vector2(p[1][2], p[1][3])
	match p[1][1]:
		"fall": return Vector2(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k * k))
		"leap": return Vector2(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k) + 4.0 * 1500.0 * k * (1.0 - k))
		"run": return Vector2(lerpf(from.x, to.x, 1.0 - pow(1.0 - k, 1.35)), 0.0)          # at full speed at once, and he brakes
	return from.lerp(to, k)


func place() -> Vector2:
	var here := at(clock)
	return f.at(f.body.x + roundi(here.x * side()), roundi(here.y))


func _stride() -> float:
	return float(f.skin_.strides["run" if kind(clock) == "run" else "walk"])


## In the words of the painted figure (TduFighter._seen).
func seen() -> Dictionary:
	f.pattern = {}
	if clock > int(how.blow[1]) and clock > int(how.way[-1][0]) - 3:
		var wind: int = how.blow[2] - how.blow[1]
		f.pattern = {"warn": wind, "active": 5, "recover": 26}
		var t := clock - int(how.blow[1])
		if t < wind:
			return {"clip": "attack", "attack": how.blow[0], "phase": "startup", "t": t / float(wind)}
		if t < wind + 5:
			return {"clip": "attack", "attack": how.blow[0], "phase": "active", "t": (t - wind) / 5.0}
		return {"clip": "attack", "attack": how.blow[0], "phase": "recovery", "t": clampf((t - wind - 5) / 26.0, 0.0, 1.0)}
	var p := _part(clock)
	match p[1][1]:
		"fall": return {"clip": "fall", "phase": "active", "t": p[2]}
		"leap": return {"clip": "jump" if p[2] < 0.35 else "apex" if p[2] < 0.6 else "fall", "phase": "active", "t": p[2]}
		"land": return {"clip": "land", "phase": "recovery", "t": p[2]}
		"run": return {"clip": "run", "phase": "loop", "t": fposmod(_gone / _stride(), 1.0)}
		"walk": return {"clip": "walk_f", "phase": "loop", "t": fposmod(_gone / _stride(), 1.0)}
	return {"clip": "idle", "phase": "loop", "t": 0.0}


## What one sees and hears of it.
func shows(s: TduStage) -> void:
	var foot := f.position
	var heavy: bool = how.get("heavy", false)
	var matter: String = f.one.matter
	var c := s.fx.matter_of(f)
	for what in said:
		match what:
			"foot":
				f.tell("step", {"foot": _foot % 2, "speed": 6.0 if kind(clock) == "run" else 0.0})
				if heavy:
					ActJuice.shake(0.10)
				s.signs.bits.puff(foot, Vector2(side() * 1.5, -0.5), 0.4, "wood")
			"lands":
				ActJuice.shake(0.7 if heavy else 0.22)
				f._wide = 0.20 if heavy else 0.12
				SndLayers.play("land", {"weight": 4 if heavy else 2, "speed": 14.0 if heavy else 8.0}, foot)
				for way: float in [-1.0, 1.0]:
					s.signs.bits.puff(foot + Vector2(way * 60, 0), Vector2(way * (9.0 if heavy else 4.0), -1.0), 1.5 if heavy else 0.8, "wood")
				if heavy:
					s.fx.slam(foot, 0.7)
				elif matter == "water":
					for k in 6:
						var way := -1.0 if k % 2 == 0 else 1.0
						s.fx.spikes.append({"at": foot + Vector2(way * (56.0 + 30.0 * (k >> 1)), 6.0), "high": 120.0 - 26.0 * (k >> 1), "lean": way * (0.16 + 0.14 * (k >> 1)), "age": -(k >> 1) * 2, "lives": 48, "far": k % 3 != 0})
				elif matter == "bait":
					s.fx.drops(foot, Vector2(0, -9), 24, c[1])
			"blow":
				var chest := foot + Vector2(0, -f.skin_.tall * 0.5)
				SndLayers.play("swing", {"weight": 3}, foot)
				ActJuice.shake(0.18)
				match matter:
					"water": s.fx.shards(chest, Vector2(-side() * 4.0, -7), 16)
					"coin":
						TduEnds._coins(s.fx, foot + Vector2(-side() * 90, 0), Vector2(0, -13), 14)
						SndBox.play("coin", foot, 0.0)
					"flame":
						s.fx._round(chest, 300.0, 0.5, -side(), c[1], 40.0, 24, 0.0)
						SndLayers.play("hit", {"result": "parry", "weight": 2}, chest)
					"bait": s.fx.drops(f.tip(), Vector2(-side() * 4.0, -8), 26, c[0])
					_: s.fx._round(chest, 235.0, 0.42, -side(), c[0], 44.0, 24, 0.0)
