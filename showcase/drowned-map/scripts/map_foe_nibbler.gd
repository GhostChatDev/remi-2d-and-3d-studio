class_name MapFoeNibbler
extends MapFoeMoves
## How a nibbler moves: it trots on the legs of a bird, its quills rise and its mouth opens before it bites, it hops back with its ears flying, it rolls through the air like a ball of burrs
## and lies on its back like one. The old one does it all with more weight, and his teeth stay in the ground.

const YAW: float = 48.0
const GAPES: float = 78.0                  # degrees its mouth opens before a bite
const ON_ITS_BACK: float = 168.0

var _p: Dictionary = {}                    # what this step wants: yaw tip high ahead jaw squash mane ears lid legs side
var _step_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]      # where each foot is in its round: x ahead, y up
var _hangs: bool = false
var _stiff: float = 0.24


func _move(st: String, _state: Dictionary, running: bool) -> void:
	var breath := life * 0.075 + own * 6.0
	_p = {"yaw": YAW, "tip": 2.0 * sin(breath * 0.7), "high": 0.0, "ahead": 0.0, "jaw": 4.0 + 3.0 * sin(breath), "squash": 1.0 + 0.022 * sin(breath), "mane": 0.10 + 0.06 * sin(breath * 0.6), "ears": 0.15 * sin(breath * 0.45),
		"lid": 0.22, "angry": 0.5, "side": 0.0, "turn": 0.0}
	_step_at = [Vector2.ZERO, Vector2.ZERO]
	_hangs = false
	_stiff = 0.24
	face = "calm"
	match st:
		"warn": _winds_up(part(float(foe.pattern.get("warn", 30))))
		"attack": _bites(part(float(foe.pattern.get("active", 14)) - 1.0))
		"recover": _after()
		"roar": _roars(part(float(foe.manner.get("roars", 60))))
		"stun": _hurt()
		"fly": _flies(running)
		"down": _lies()
		"rise": _rises(part(CmbFoe.RISE_STEPS))
		"free": _throws_off(part(CmbFoe.FREE_STEPS))
		"hop": _hops_over(part(CmbFoe.HOP_STEPS))
		"dizzy": _dizzy()
		"dead": _dies(running)
		_: _waits()
	_lay(running)


# --- what it does by itself ------------------------------------------------------------------------------------------------------------------------

func _waits() -> void:
	var fast := absf(foe.vel.x) / foe.hero_px * 60.0
	if fast > 0.25:
		_trots(fast)
	else:                                        # it snaps at nothing, twists an ear, shifts from foot to foot
		var u := fposmod(life + own * 200.0, 170.0) / 170.0
		var snap := maxf(sin(clampf((u - 0.62) / 0.12, 0.0, 1.0) * TAU * 1.5), 0.0)
		_p.jaw += 26.0 * snap
		_p.high += 0.02 * snap
		_p.ears += 0.7 * maxf(sin((u - 0.2) * 40.0), 0.0) * float(u > 0.2 and u < 0.36)
		_p.side = 4.0 * sin(life * 0.05 + own * 9.0)
	if foe.scared > 0:                           # small, ears down, looks behind it
		_p.squash *= 0.86
		_p.mane = -0.25
		_p.ears = -1.0
		_p.lid = -0.1
		_p.angry = -0.6
		_p.jaw = 10.0 + 6.0 * sin(life * 0.9)
		_p.tip += 6.0
	elif foe.brave or foe.leads():
		_p.mane += 0.35
		_p.ears += 0.45
		_p.lid = 0.12
		_p.jaw += 8.0
	if _shy > 0:                                 # a friend fell beside it
		_p.squash *= 0.80
		_p.tip -= 14.0
		_p.ears = -0.9
		_p.lid = -0.1
		_p.angry = -0.5
	if weary > 0.0:
		_p.jaw += weary * (12.0 + 8.0 * sin(life * 0.17))
		_p.squash *= 1.0 - 0.05 * weary
		_p.ears -= 0.5 * weary
		_p.lid += 0.18 * weary


## Its legs trot under it, the heavy head nods after them, one ear flies later than the other.
func _trots(fast: float) -> void:
	var stride: float = foe.manner.get("stride", 0.6)
	var u := foe.paced / (foe.hero_px * stride) + own
	var back := signf(foe.vel.x * foe.facing)
	var hurry := smoothstep(1.2, 3.4, fast)
	var tall: float = foe.manner.get("figure", 0.8)
	var reach := minf(stride / tall * 0.25, 0.20)
	for i in 2:
		var w := fposmod(u + 0.5 * i, 1.0)
		if w < 0.5:
			_step_at[i] = Vector2(lerpf(reach, -reach, w * 2.0) * back, 0.0)
		else:
			var a := (w - 0.5) * 2.0
			_step_at[i] = Vector2(lerpf(-reach, reach, a * a * (3.0 - 2.0 * a)) * back, (0.07 + 0.05 * hurry) * sin(PI * a))
	var beat := sin(TAU * 2.0 * u)
	_p.high += (0.022 + 0.050 * hurry) * beat
	_p.squash += 0.055 * hurry * beat
	_p.tip += (4.0 + 11.0 * hurry) * back + 4.0 * sin(TAU * 2.0 * u + 1.0)
	_p.side += 5.0 * sin(TAU * u)
	_p.jaw += 5.0 + 17.0 * hurry * maxf(sin(TAU * 2.0 * u + 2.2), 0.0)
	_p.ears += -0.45 * hurry + 0.35 * sin(TAU * 2.0 * u + 2.6)
	_p.mane += 0.10 * sin(TAU * 2.0 * u + 2.0)
	_stiff = 0.42


# --- the bite --------------------------------------------------------------------------------------------------------------------------------------

## It sinks back on its legs, all quills go up, the mouth opens as far as it can: a round thing has become a star with a hole. In the last steps it leans into the leap.
func _winds_up(u: float) -> void:
	var k := smoothstep(0.0, 0.36, u)
	var go := smoothstep(0.84, 1.0, u)
	var old := float(foe.leads())
	_p.tip = -(30.0 + 8.0 * old) * k + (40.0 + 6.0 * old) * go
	_p.ahead = -0.13 * k + 0.16 * go
	_p.squash = 1.0 - 0.22 * k * (1.0 - go) + 0.10 * old * smoothstep(0.1, 0.6, u) * (1.0 - go)
	_p.high = -0.030 * k * (1.0 - go)
	_p.jaw = GAPES * k + 2.5 * sin(life * 1.6) * k
	_p.mane = 1.0 * k + 0.05 * sin(life * 1.9) * k
	_p.ears = 1.0 * k - 1.4 * go
	_p.lid = 0.22 - 0.25 * k
	_p.angry = 1.0
	_p.side = 1.6 * sin(life * 1.3) * k
	_stiff = 0.34 if old == 0.0 else 0.20


func _bites(u: float) -> void:
	var shut := u >= MapFoe.SHUT or foe.got_him
	_p.tip = 4.0 + 26.0 * u if not shut else (30.0 + 22.0 * float(foe.leads()))
	_p.ahead = 0.18
	_p.squash = 1.26 if not shut else 0.88
	_p.jaw = GAPES + 4.0 if not shut else -1.0
	_p.mane = 0.5 - 0.9 * u
	_p.ears = -1.0
	_p.lid = 0.05 if not shut else 0.75
	_p.angry = 1.0
	_hangs = u < 0.9
	_step_at = [Vector2(-0.16 - 0.10 * u, 0.0), Vector2(-0.24, 0.05)]
	_stiff = 0.66
	if shut and _k.has("jaw"):                   # from one step to the next
		_k.jaw = [-1.0, 0.0]


## It chews, or finds nothing between its teeth, then hops back. The old one pulls and pulls.
func _after() -> void:
	var t := foe.t
	if foe.stuck:
		var until := float(foe.manner.stuck)
		var pull := sin(t * 0.42) * smoothstep(8.0, 18.0, t)
		if t < until:
			_p.merge({"tip": 50.0 + 7.0 * pull, "ahead": 0.10 - 0.05 * pull, "high": -0.10 + 0.035 * maxf(pull, 0.0), "jaw": -1.0, "squash": 1.0 + 0.12 * pull, "mane": 0.2 + 0.25 * pull, "ears": -0.6 + 0.5 * pull,
				"lid": 0.75 if pull > 0.0 else 0.1, "angry": -0.5, "side": 5.0 * sin(t * 0.21)}, true)
			_step_at = [Vector2(0.10, 0.0), Vector2(-0.05, 0.05 * maxf(sin(t * 0.42 + 2.0), 0.0))]
			_stiff = 0.30
		else:                                    # free: he sits down on his tail
			var u := smoothstep(until, until + 10.0, t)
			_p.merge({"tip": -26.0 * (1.0 - smoothstep(until + 10.0, until + 24.0, t)), "jaw": 30.0 * (1.0 - u), "squash": 0.84 + 0.16 * u, "ears": 0.6, "lid": -0.05, "angry": -0.3}, true)
		return
	var hop := foe.hops_back()
	if hop < 0.0:
		var from := float(foe.manner.get("back_from", 20))
		if t < from or from == 0.0:
			var k := 1.0 - smoothstep(0.0, 1.0, part(from if from > 0.0 else 40.0))
			_p.tip = 12.0 * k
			_p.squash = 0.93
			if foe.got_him:
				_p.jaw = 14.0 * absf(sin(t * 0.55))
				_p.lid = 0.5
			else:                                # nothing in it: it looks, and shakes its head
				_p.jaw = 5.0
				_p.yaw = YAW + 26.0 * sin(t * 0.6) * k
				_p.lid = 0.0
				_p.angry = -0.4
				_p.ears = 0.6 * sin(t * 0.6 + 1.0)
			if from > 0.0 and t > from - 6.0:    # it squats for the hop
				_p.squash = 0.76
				_p.tip = 14.0
		return
	_p.tip = lerpf(-26.0, 14.0, smoothstep(0.0, 1.0, hop))
	_p.squash = 1.12 - 0.30 * smoothstep(0.82, 1.0, hop)
	_p.jaw = 12.0 + 14.0 * sin(PI * hop)
	_p.ears = 1.2 * cos(PI * hop)
	_p.mane = 0.45 * sin(PI * hop)
	_p.lid = 0.1
	_hangs = hop > 0.06 and hop < 0.90
	_step_at = [Vector2(0.14, 0.02), Vector2(0.05, 0.06)]
	_stiff = 0.42


## Up on its toes, the mouth to the sky, every quill stands and shakes.
func _roars(u: float) -> void:
	var k := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.82, 1.0, u))
	var down := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.12, 0.26, u))
	_p.tip = 24.0 * down - 44.0 * k
	_p.squash = 1.0 - 0.20 * down + 0.14 * k
	_p.high = 0.03 * k
	_p.jaw = 82.0 * k + 6.0 * sin(life * 1.4) * k
	_p.mane = 1.1 * k + 0.10 * sin(life * 2.1) * k
	_p.ears = -0.8 * k
	_p.lid = 0.55 * k
	_p.angry = 1.0
	_p.side = 5.0 * sin(life * 0.35) * k
	_stiff = 0.22


# --- being hit -------------------------------------------------------------------------------------------------------------------------------------

## A light blow snaps its head back and opens its mouth; a heavy one folds it and turns it half away, its quills lie flat, and it slides on its heels.
func _hurt() -> void:
	var back := 1.0 - smoothstep(0.15, 1.0, part(foe.stun_len))
	var heavy := foe.hit_weight >= HEAVY
	_p.tip = (-40.0 if heavy else -20.0) * back
	_p.ahead = (-0.13 if heavy else -0.05) * back
	_p.squash = 1.0 - (0.24 if heavy else 0.10) * back
	_p.jaw = (48.0 if heavy else 24.0) * back + 4.0
	_p.yaw = YAW - (46.0 if heavy else 14.0) * back * (1.0 if life % 2 == 0 or heavy else 0.8)
	_p.mane = -0.55 * back
	_p.ears = -1.2 * back
	_p.lid = 0.9 * back if heavy else 0.62 * back
	_p.angry = -0.8
	_p.side = (10.0 if heavy else 3.0) * back
	_step_at = [Vector2(0.13, 0.0) * back, Vector2(-0.03, 0.05 if heavy else 0.0) * back]
	_stiff = 0.62


## Through the air: a ball of burrs that turns over and over, its legs kick, its ears trail behind.
func _flies(running: bool) -> void:
	var fast := foe.vel.length() / foe.hero_px * 60.0
	if running:
		turned += turns_by * (0.55 + 0.45 * smoothstep(2.0, 7.0, fast))
		turns_by *= 0.985
	_p.merge({"turn": turned, "tip": 0.0, "squash": 0.94 + 0.16 * smoothstep(3.0, 9.0, fast), "jaw": 30.0 + 12.0 * sin(life * 0.5), "mane": 0.35, "ears": -1.0 + 0.5 * sin(life * 0.4), "lid": 0.7, "angry": -1.0}, true)
	_hangs = true
	_step_at = [Vector2(0.09 * sin(life * 0.62), 0.03), Vector2(-0.09 * sin(life * 0.62), 0.05)]
	_stiff = 0.5


## On its back, on its own quills, both legs in the air.
func _lies() -> void:
	_settle()
	var bump := maxf(sin(clampf(foe.t / 9.0, 0.0, 1.0) * PI), 0.0)
	_p.merge({"turn": turned, "high": -0.20 + 0.06 * bump, "squash": 0.86 + 0.10 * bump, "tip": 0.0, "jaw": 22.0 + 6.0 * sin(life * 0.12), "mane": -0.5, "ears": -0.7 + 0.2 * sin(life * 0.2), "lid": 1.0, "angry": -1.0}, true)
	_hangs = true
	_step_at = [Vector2(0.05 * sin(life * 0.33), 0.0), Vector2(0.05 * sin(life * 0.33 + 2.0), 0.02)]
	_stiff = 0.5


## The turn runs on to the next time it lies on its back.
func _settle() -> void:
	var whole := roundf((turned - ON_ITS_BACK) / 360.0) * 360.0 + ON_ITS_BACK
	turned = lerpf(turned, whole, 0.34)


## It rocks twice and is on its feet again.
func _rises(u: float) -> void:
	var whole := ceilf((turned + 1.0) / 360.0) * 360.0
	var k := smoothstep(0.25, 0.85, u)
	_p.merge({"turn": lerpf(turned, whole, k) - 16.0 * sin(u * 12.0) * (1.0 - k), "high": -0.20 * (1.0 - k) + 0.16 * sin(PI * smoothstep(0.25, 1.0, u)), "squash": 0.9 + 0.1 * k, "jaw": 16.0, "mane": 0.3 * k, "ears": 0.8 * k,
		"lid": 0.4 * (1.0 - k), "tip": 0.0}, true)
	_hangs = u < 0.8
	_step_at = [Vector2(0.08, 0.0), Vector2(-0.06, 0.0)]
	_stiff = 0.6


## Enough: all quills shoot up at once and it jumps out of the blows.
func _throws_off(u: float) -> void:
	var k := sin(PI * clampf(u * 1.5, 0.0, 1.0))
	_p.merge({"squash": 1.0 + 0.20 * k, "high": 0.14 * k, "mane": 1.25 * (1.0 - smoothstep(0.5, 1.0, u)), "jaw": 60.0 * k, "ears": 1.0, "lid": 0.0, "angry": 1.0, "yaw": YAW + 30.0 * sin(u * 14.0) * (1.0 - u), "tip": -14.0 * k}, true)
	_hangs = k > 0.4
	_step_at = [Vector2(0.10, 0.0), Vector2(-0.12, 0.0)]
	_stiff = 0.6


func _hops_over(u: float) -> void:
	_p.merge({"turn": -360.0 * smoothstep(0.12, 0.88, u), "squash": 1.10 - 0.2 * float(u > 0.9), "jaw": 20.0, "mane": -0.4, "ears": -0.8, "lid": 0.1}, true)
	_hangs = u > 0.05 and u < 0.95
	_step_at = [Vector2(0.03, 0.10), Vector2(-0.03, 0.10)]
	_stiff = 0.6


## It sways round in a ring, its ears hang, one eye after the other falls shut.
func _dizzy() -> void:
	var a := life * 0.085
	_p.merge({"tip": 9.0 * sin(a), "side": 9.0 * cos(a), "yaw": YAW + 20.0 * cos(a * 0.9), "jaw": 24.0 + 6.0 * sin(life * 0.11), "squash": 0.93 + 0.03 * sin(a * 2.0), "mane": -0.45, "ears": -0.75 + 0.2 * sin(a), "lid": 0.55, "angry": -0.8}, true)
	_step_at = [Vector2(0.10, 0.0), Vector2(-0.09, 0.03 * maxf(sin(a * 2.0), 0.0))]


func _dies(running: bool) -> void:
	if not foe.on_floor and foe.t < 30:
		_flies(running)
	else:
		_lies()
	_p.jaw = 34.0


# --- laid on the bones -----------------------------------------------------------------------------------------------------------------------------

func _lay(running: bool) -> void:
	var s := _stiff
	var heavy := 0.72 if foe.leads() else 1.0
	var tip := _to("tip", _p.tip, s * heavy, 0.62, running)
	var yaw := _to("yaw", _p.yaw, 0.20, 0.66, running)
	var jaw := _to("jaw", _p.jaw, maxf(s, 0.34), 0.60, running)
	var squash := _to("squash", _p.squash, maxf(s, 0.32), 0.62, running)
	var ahead := _to("ahead", _p.ahead, s, 0.60, running)
	var high := _to("high", _p.high, 0.46, 0.52, running)
	var side := _to("side", _p.side, 0.26, 0.66, running)
	var mane := _to("mane", _p.mane, 0.30, 0.68, running)
	var lid := _to("lid", _p.lid, 0.45, 0.50, running)
	var angry := _to("angry", _p.angry, 0.3, 0.55, running)
	var fold := _to("fold", 0.0, 0.3, 0.6, running)
	squash = maxf(squash - 0.10 * fold, 0.55)
	var wide := 1.0 / sqrt(maxf(squash, 0.4))
	var heading := PntSolve.heading(yaw)
	var turn: float = _p.turn
	var body := Basis(Vector3.BACK, deg_to_rad(-tip - turn)) * Basis(Vector3.RIGHT, deg_to_rad(side)) * heading
	var turns := {"jaw": rx(maxf(jaw, -1.0)), "mane_0": rx(62.0 * mane), "mane_1": rx(50.0 * mane), "mane_2": rx(44.0 * mane)}
	for one: Array in [["l", 1.0], ["r", -1.0]]:
		var late := _to("ear_" + one[0], _p.ears, 0.20 if one[1] > 0 else 0.15, 0.80, running)
		turns["ear_" + one[0]] = rx(late * 42.0) * rz((-6.0 - 20.0 * absf(minf(late, 0.0))) * one[1])
		var shut := lid + (0.30 * sin(life * 0.03 + one[1]) if foe.st == "dizzy" else 0.0)
		turns["lid_" + one[0]] = rz(15.0 * angry * one[1]) * rx(lerpf(-34.0, 62.0, clampf(shut + _blink(one[1]), 0.0, 1.0)))
	var at := middle + Vector3(ahead, high + (squash - 1.0) * 0.36, 0)
	_set_all(body * Basis.from_scale(Vector3(wide, squash, wide)), at, turns)
	if fig.id.has("thigh_l"):
		_stand(heading, body, high)


func _blink(side: float) -> float:
	return sin(PI * clampf((fposmod(life + own * 300.0 + side * 2.0, 190.0)) / 9.0, 0.0, 1.0))


## Its feet stand on the floor while it leans and breathes over them; in the air they hang from it.
func _stand(heading: Basis, body: Basis, high: float) -> void:
	for i in 2:
		var n := "l" if i == 0 else "r"
		var rest := fig.at[fig.id["foot_" + n]]
		var how: Vector2 = _step_at[i]
		if _hangs:
			var hip := solve.spot[fig.id["thigh_" + n]]
			var hang := hip + body * Vector3((0.03 if i == 0 else -0.03), -0.22 + how.y, -0.06 + how.x)
			_leg(n, hang, body, body * rx(38.0))
			continue
		var goal := heading * Vector3(rest.x, 0, rest.z) + Vector3(how.x, rest.y + how.y, 0)
		_leg(n, goal, heading, heading * rx(clampf(how.y * 420.0, 0.0, 48.0) + maxf(high, 0.0) * 60.0))
