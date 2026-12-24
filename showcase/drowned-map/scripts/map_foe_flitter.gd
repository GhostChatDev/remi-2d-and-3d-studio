class_name MapFoeFlitter
extends MapFoeMoves
## How a flitter moves: it hangs with its point down like a lantern in the wind, stands up in the air before it dives, opens its five leaves so that the light is bare, closes them to a spear on the
## way down, and whirls like the seed of a maple when it is thrown. `light` is how bright it is now, MapFoeSkin shows it.

const STROKE_DOWN: float = 0.38            # part of a wing beat that goes down
const LIES: float = 0.20                   # of its height: its middle over the floor when it lies

var light: float = 1.0
var _beat: float = 0.0
var _p: Dictionary = {}                    # yaw tip turn petals up spread flap quick high floor light side
var _stiff: float = 0.2


func _move(st: String, _state: Dictionary, running: bool) -> void:
	var a := life * 0.05 + own * 9.0
	_p = {"yaw": 42.0, "tip": 48.0 + 9.0 * sin(a), "side": 6.0 * sin(a * 0.7), "turn": 0.0, "petals": 5.0 + 4.0 * sin(life * 0.06), "up": 0.0, "fold": 0.0, "flap": 1.0, "quick": 0.30, "high": 0.0, "floor": 0.0,
		"light": 0.85 + 0.12 * sin(life * 0.11 + own * 5.0) + 0.05 * sin(life * 0.47)}
	_stiff = 0.2
	match st:
		"warn": _winds_up(part(float(foe.pattern.get("warn", 36))))
		"attack": _dives(part(float(foe.pattern.get("steps", 40))))
		"recover": _p.merge({"tip": 10.0, "quick": 0.40, "light": 0.55}, true)
		"stun": _hurt()
		"fly": _whirls(running)
		"down": _lies(0.45)
		"rise": _rises(part(CmbFoe.RISE_STEPS))
		"free": _throws_off(part(CmbFoe.FREE_STEPS))
		"dizzy": _dizzy()
		"dead": _dies(running)
		_: _hangs()
	_lay(running)


func _hangs() -> void:
	var to := foe.vel / foe.hero_px * 60.0 * Vector2(foe.facing, 1.0)
	_p.tip += clampf(to.x * 9.0, -30.0, 26.0) - clampf(to.y * 5.0, -14.0, 20.0)
	_p.quick = 0.28 + 0.05 * clampf(to.length(), 0.0, 3.0)
	if _shy > 0:                                 # its friend fell: it flutters backwards and its light goes small
		_p.merge({"tip": 6.0, "quick": 0.6, "light": 0.35, "petals": 0.0}, true)
	if foe.scared > 0:
		_p.quick = 0.56
		_p.light = 0.45
	if weary > 0.0:
		_p.light *= 1.0 - weary * 0.45 * (0.5 + 0.5 * sin(life * 0.9))
		_p.side += 12.0 * weary * sin(life * 0.13)


## It stands up in the air, all wings straight up, its leaves open, the light bare. Then the point comes down to him.
func _winds_up(u: float) -> void:
	var k := smoothstep(0.0, 0.34, u)
	var go := smoothstep(0.80, 1.0, u)
	_p.tip = lerpf(48.0, -34.0, k) + 74.0 * go
	_p.high = 0.20 * k + 0.06 * go
	_p.petals = 58.0 * k * (1.0 - go) + 3.0 * sin(life * 1.7) * k
	_p.flap = 1.0 - k
	_p.up = (66.0 + 4.0 * sin(life * 1.5)) * k
	_p.light = 0.8 + 1.5 * k
	_p.yaw = 42.0 + 14.0 * k
	_stiff = 0.34


## Along its way, as a spear with folded wings; on the way up it opens them again.
func _dives(u: float) -> void:
	var along := rad_to_deg(atan2(foe.vel.y, maxf(foe.vel.x * foe.facing, 0.01)))
	var out := smoothstep(0.55, 0.95, u)
	_p.merge({"yaw": 72.0 - 20.0 * out, "tip": along, "fold": 0.95 * (1.0 - out), "flap": out, "quick": 0.5, "petals": 14.0 * out if not foe.got_him else 34.0, "light": 1.7 - 0.8 * out, "side": 0.0, "high": 0.10 * (1.0 - u)}, true)
	_stiff = 0.5


func _hurt() -> void:
	var back := 1.0 - smoothstep(0.15, 1.0, part(foe.stun_len))
	var heavy := foe.hit_weight >= HEAVY
	_p.merge({"tip": 30.0 - (84.0 if heavy else 44.0) * back, "yaw": 42.0 - (50.0 if heavy else 16.0) * back, "side": (24.0 if heavy else 9.0) * back, "petals": (52.0 if heavy else 26.0) * back,
		"fold": (0.55 if heavy else 0.2) * back, "quick": 0.6, "light": 0.8 - (0.6 if heavy else 0.3) * back}, true)
	_stiff = 0.6


func _whirls(running: bool) -> void:
	if running:
		turned += turns_by * 1.5
		turns_by *= 0.985
	_p.merge({"tip": 0.0, "turn": turned, "yaw": 42.0, "side": 14.0 * sin(life * 0.5), "petals": 30.0, "flap": 0.0, "up": 26.0 + 14.0 * sin(life * 0.7), "light": 0.45 + 0.35 * float(life % 9 > 3)}, true)
	_stiff = 0.6


## Flat on the floor with its wings beside it, and only a glimmer in it.
func _lies(glim: float) -> void:
	var whole := roundf(turned / 360.0) * 360.0
	turned = lerpf(turned, whole, 0.3)
	_p.merge({"tip": 12.0 - 10.0 * maxf(0.0, sin(minf(foe.t / 8.0, 1.0) * PI)), "turn": turned, "yaw": 34.0, "side": 8.0, "petals": 20.0, "flap": 0.0, "up": -14.0 + 5.0 * sin(life * 0.5), "floor": 1.0,
		"light": glim * (0.6 + 0.4 * sin(life * 0.31))}, true)
	_stiff = 0.45


func _rises(u: float) -> void:
	_p.merge({"floor": 1.0 - smoothstep(0.2, 0.9, u), "quick": 0.75, "tip": lerpf(12.0, 48.0, u), "light": 0.4 + 0.6 * u}, true)
	_stiff = 0.4


func _throws_off(u: float) -> void:
	var k := sin(PI * clampf(u * 1.3, 0.0, 1.0))
	_p.merge({"tip": -20.0 * k, "petals": 62.0 * k, "flap": 0.0, "up": 60.0 - 110.0 * u, "light": 1.0 + 1.4 * k, "high": 0.1 * k}, true)
	_stiff = 0.5


func _dizzy() -> void:
	var a := life * 0.10
	_p.merge({"tip": 46.0 + 20.0 * sin(a), "side": 24.0 * cos(a), "yaw": 42.0 + 30.0 * sin(a * 0.8), "quick": 0.17, "petals": 26.0, "light": 0.35 + 0.3 * float(sin(life * 0.37) > 0.2)}, true)


func _dies(running: bool) -> void:
	if not foe.on_floor and foe.t < 30:
		_whirls(running)
	else:
		_lies(0.2)
	_p.light *= 1.0 - part(34.0)


func _lay(running: bool) -> void:
	var s := _stiff
	var tip := _to("tip", _p.tip, s, 0.64, running)
	var yaw := _to("yaw", _p.yaw, 0.16, 0.70, running)
	var side := _to("side", _p.side, 0.22, 0.70, running)
	var petals := _to("petals", _p.petals, maxf(s, 0.3), 0.62, running)
	var fold := _to("fold", _p.fold, 0.34, 0.55, running)
	var flap := _to("flap", _p.flap, 0.30, 0.55, running)
	var high := _to("high", _p.high, 0.2, 0.66, running)
	var low := _to("floor", _p.floor, 0.3, 0.55, running)
	light = _to("light", _p.light, 0.35, 0.55, running)
	_to("squash", 1.0, 0.3, 0.6, running)            # kick() may push it, nothing hangs on it here
	if running:
		_beat += _p.quick
	# a true stroke: quickly down with the wing wide open, slowly up with its tip hanging behind
	var u := fposmod(_beat / TAU, 1.0)
	var down := u < STROKE_DOWN
	var k := u / STROKE_DOWN if down else (u - STROKE_DOWN) / (1.0 - STROKE_DOWN)
	k = k * k * (3.0 - 2.0 * k)
	var angle := lerpf(66.0, -38.0, k) if down else lerpf(-38.0, 66.0, k)
	var hang := -14.0 * sin(PI * k) if down else 58.0 * sin(PI * minf(k * 1.15, 1.0))
	var lifts := 0.06 * (sin(PI * k) if down else -0.55 * sin(PI * k)) * flap
	var up := lerpf(lerpf(_p.up, angle, flap), -34.0, fold)
	var bend := lerpf(_to("hang", hang * flap, 0.45, 0.6, running), -44.0, fold)
	var late := lerpf(lerpf(float(_p.up) * 0.7, -angle * 0.55 + 12.0, flap), -20.0, fold)
	var feather := _to("feather", (-30.0 if down else 4.0) * flap, 0.3, 0.6, running)
	var body := Basis(Vector3.BACK, deg_to_rad(-tip - float(_p.turn))) * Basis(Vector3.RIGHT, deg_to_rad(side)) * PntSolve.heading(yaw)
	var turns := {"stalk": rx(10.0 * sin(life * 0.09))}
	for i in 5:
		var a := i * TAU / 5.0
		var o := Vector3(sin(a), cos(a), 0)
		turns["petal_%d" % i] = Basis(Vector3.BACK.cross(o).normalized(), deg_to_rad(petals * (1.0 + 0.10 * sin(life * 0.8 + i * 2.0))))
	for w: Array in [["l", 1.0], ["r", -1.0]]:
		turns["wing_" + w[0]] = rz(up * w[1]) * ry(lerpf(10.0 * flap, 62.0, fold) * w[1]) * rx(feather)
		turns["wing_%s_tip" % w[0]] = rz(-bend * w[1])
		turns["low_" + w[0]] = rz(late * w[1]) * ry(lerpf(16.0, 58.0, fold) * w[1])
		turns["low_%s_tip" % w[0]] = rz(-bend * 0.6 * w[1])
	var units := float(foe.manner.get("figure", 0.8)) / float(fig.marks.get("crown", 0.8))
	var sinks := float(foe.manner.get("sinks", 0.2)) / units
	_set_all(body, Vector3(0, lerpf(middle.y - sinks + lifts + high, LIES, clampf(low, 0.0, 1.1)), 0), turns)
