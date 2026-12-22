class_name BlaRank
extends RefCounted
## The marks of a stage: time, damage, foes and style, 25 points each, and one letter for all. Also counts the style while fighting:
## every hit is worth more in the air and with a blow she has not just used; the counter breaks after GAP steps or when she is hurt.

const GAP: int = 100                 # steps without a hit until the counter falls back
const LETTERS: Array[Array] = [[90, "S"], [75, "A"], [58, "B"], [40, "C"], [0, "D"]]
const HEAT_LETTERS: Array[Array] = [[85, "S"], [62, "A"], [40, "B"], [18, "C"], [0, "D"]]
const STYLE_FULL: int = 9000         # style points of a stage that are worth all 25
const HURT_ZERO: int = 40            # damage that leaves nothing of the 25

var hits: int = 0                    # of the counter that runs
var best_hits: int = 0
var style: int = 0
var hurt: int = 0
var heat: float = 0.0                # 0..100, the letter beside the counter
var left: int = 0
var last: Array[String] = []         # the blows used last


func hit(blow: String, in_air: bool, points: int = 0) -> int:
	hits += 1
	best_hits = maxi(best_hits, hits)
	left = GAP
	var again := last.count(blow)
	var worth := maxi(20 - again * 5, 4) + (10 if in_air else 0) + mini(hits, 20)
	last.append(blow)
	if last.size() > 4:
		last.pop_front()
	style += worth + points
	heat = minf(heat + worth * 0.22, 100.0)
	return worth


func was_hurt(damage: int) -> void:
	hurt += damage
	hits = 0
	left = 0
	heat *= 0.4


func step() -> void:
	heat = maxf(heat - (0.05 if left > 0 else 0.22), 0.0)
	if left > 0:
		left -= 1
		if left == 0:
			hits = 0
			last.clear()


func heat_letter() -> String:
	return _of(HEAT_LETTERS, heat)


static func _of(list: Array[Array], value: float) -> String:
	for pair in list:
		if value >= pair[0]:
			return pair[1]
	return "D"


## {"time": 0..25, "damage", "foes", "style", "all": 0..100, "letter"}
func result(seconds: float, par: float, down: int, all: int, falls: int) -> Dictionary:
	var out := {
		"time": clampi(roundi(25.0 * (2.0 - seconds / par)), 0, 25),
		"damage": clampi(roundi(25.0 * (1.0 - float(hurt) / HURT_ZERO)) - falls * 8, 0, 25),
		"foes": roundi(25.0 * down / maxi(all, 1)),
		"style": clampi(roundi(25.0 * style / STYLE_FULL), 0, 25)}
	out["all"] = out.time + out.damage + out.foes + out.style
	out["letter"] = _of(LETTERS, out.all)
	return out


static func better(a: String, b: String) -> String:
	var order := "SABCD"
	if a == "" or b == "":
		return a + b
	return a if order.find(a) <= order.find(b) else b


static func clock(seconds: float) -> String:
	var all := int(seconds * 100.0)
	return "%d:%02d.%02d" % [all / 6000, all / 100 % 60, all % 100]
