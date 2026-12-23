class_name PntMoves
extends RefCounted
## Which pose a painted person has in this step. Standing, walking, running, jumping, rolling are reckoned smooth; blows go through their drawn poses
## (wind, hit, end) with anticipation, overshoot and settling. Knows no screen.
##   var m := PntMoves.new(figure);  var p := m.step(state, {"steps": 8, "facing": 1.0})        state: ActHero.state() and its relatives
##   m.face, m.smear (0 no, else how far through the stroke), m.blow

const SENTENCE: int = 150                  # steps from one sentence to the next, the rest after it included
const HABIT: int = 620                     # steps from one time to the next in which he does what only he does while he waits: pose "habit"
const STRIDE: float = 2.05                 # body heights in one round of the run (two steps); the ground decides how fast it turns
const REACH: float = 0.50                  # body heights a foot stays on the ground while running
const WALK_STRIDE: float = 0.92
const BREATH: int = 170                    # steps
const ROUNDS: Dictionary = {"wheel": 360.0, "whirl": 360.0, "undertow": 360.0}      # degrees she turns round herself while it hits
const HELD: Array[String] = ["stone"]      # its contact pose holds until the ground comes
## picture words of a blow -> its poses, for actors who have no list of blows
const CLIPS: Dictionary = {"sword_1": "reed_1", "sword_2": "reed_2", "sword_3": "reed_3", "sword_final": "ferry", "sword_up": "rise", "sword_air": "wing_1", "sword_air_2": "wing_2",
	"sword_air_3": "wing_3", "sword_down": "stone", "sweep": "undertow", "spin": "spin"}
const SOFT: Dictionary = {"hurt": 3, "blow": 0, "roll": 5, "jump": 5, "land": 7, "ko": 5, "launched": 5}      # steps in which one move melts into the next; else:
const SOFT_USUAL: int = 9
const SOFT_ROUND: int = 26                 # and this many to bring the weapon round again
const TURN_STEPS: int = 8
const TO_US: float = 13.0                  # degrees his face is turned further to who looks on, while he stands or gathers himself for a blow
const LONG_WARNING: int = 24               # steps; a longer one creeps on and trembles before it breaks loose
const TREMBLE: int = 8                     # steps before that in which he trembles
const SPRING: Vector2 = Vector2(5, 9)      # steps she is one long line after leaving the ground, and steps until her legs are drawn up
const AIR: Array[String] = ["jump", "apex", "fall", "wall_slide", "climb"]
const TRAILS: Array[String] = ["run", "dash", "backdash"]                        # in these the weapon hangs behind him, and it stays there for a while
const QUIET: int = 26                      # quiet steps until he brings it round before him again
const HARD: int = 24                       # steps of falling after which a landing is the heaviest there is

static var _books: Dictionary = {}

var fig: PntFigure
var book: Dictionary = {}
var problems: Array[String] = []
var now: PackedFloat32Array
var face: String = "calm"
var smear: float = 0.0
var blow: String = ""
var clip: String = ""
var calm: bool = false                     # less sway, no trembling
var life: int = 0                          # steps he has been there: breath
var beats: PntBeats = PntBeats.new()       # landing and brake, and the weight of the weapon
var behind: bool = false                   # the weapon is on his shoulder or trails, else it points ahead
var _from: PackedFloat32Array
var _off: PackedFloat32Array
var _off_left: int = 0
var _off_long: int = 1
var _in: int = 0                           # steps in this move
var _facing: float = 0.0
var _phase: String = ""
var _quiet: int = 0
var _fell: int = 0                         # steps he has been falling
var _ran: int = 0
var _thrown: int = 0
static var _count: int = 0                 # two of a kind don't breathe together


## Poses of the kit for what he holds, and over them  poses.txt  in his own folder.
func _init(of: PntFigure) -> void:
	fig = of
	var holds: String = of.marks.get("holds", "oar" if of.id.has("weapon") else "none")
	var key := of.folder + holds
	if not _books.has(key):
		var b := {}
		var here := (get_script() as Script).resource_path.get_base_dir()
		for file: String in [here + "/poses/hero.txt", here + "/poses/%s.txt" % holds, of.folder.path_join("poses.txt")]:
			if FileAccess.file_exists(file):
				PntPose.read(FileAccess.get_file_as_string(file), problems, b)
		_books[key] = b
	book = _books[key]
	life = (hash(of.folder) + _count * 37) % BREATH
	_count += 1
	now = get_pose("stand")
	_from = now
	_off = now


static func forget() -> void:
	_books.clear()


func get_pose(name: String) -> PackedFloat32Array:
	return book[name].p.duplicate() if book.has(name) else PntPose.rest()


func has(name: String) -> bool:
	return book.has(name)


## The poses of this blow, or "" when it is none.
func blow_of(state: Dictionary) -> String:
	var a: String = state.get("attack", "")
	if has(a + ".hit"):
		return a
	if state.get("phase", "") in ["startup", "active", "recovery"]:
		if state.clip in ["land", "jump", "apex", "fall", "roll", "dash", "backdash", "block_high"]:
			return ""
		if has("blow.hit"):
			return "blow"
		return CLIPS.get(state.clip, "reed_1")
	return ""


## how: steps = length of this phase, facing, spin = steps of the spin or -1, over = its end is shown, went = body heights a step ahead
func step(state: Dictionary, how: Dictionary = {}, running: bool = true) -> PackedFloat32Array:
	var facing: float = how.get("facing", state.get("facing", 1))
	if running:
		life += 1
		_in += 1
	var name := blow_of(state)
	var c: String = state.clip
	var phase: String = state.get("phase", "")
	if int(how.get("spin", -1)) >= 0:
		name = "spin"
		phase = "loop"
	elif how.get("over", false):
		name = "spin"
		phase = "over"
	if name != "":
		c = "blow"
	var turned := _facing != 0.0 and facing != _facing
	if turned:
		now = PntPose.mirrored(now)
		_from = PntPose.mirrored(_from)
	_facing = facing
	_before(c, name, facing, turned, running)
	var fresh := c != clip or name != blow or (name != "" and phase == "startup" and _phase in ["active", "recovery"])
	if fresh:
		_from = now
		_in = 0
	clip = c
	blow = name
	_phase = phase
	smear = 0.0
	face = "calm"
	var goal := _blow(name, phase, state.t, int(how.get("steps", 8)), int(how.get("spin", -1))) if name != "" else _go(c, state.t, how)
	if (fresh or turned) and not (name != "" and phase in ["startup", "loop"] and fresh):
		var soft: int = SOFT.get(c, SOFT_USUAL)
		if turned:
			soft = maxi(soft, TURN_STEPS)
		_melt(goal, soft)
	elif fresh:
		_off_left = 0
	if _off_left > 0:
		if running:
			_off_left -= 1
		var k := float(_off_left) / _off_long
		k = k * k * (3.0 - 2.0 * k)
		for i in PntPose.size:
			goal[i] += _off[i] * (k if i < PntPose.FOOT_R or i > PntPose.FOOT_L + 4 or not c in ["run", "walk", "walk_f"] else k * k * k)      # feet find the ground sooner
	if not c in AIR:                              # what goes over its goal does not go through the floor
		for k: int in [PntPose.FOOT_R + 1, PntPose.FOOT_L + 1]:
			goal[k] = maxf(goal[k], 0.0)
	now = goal
	if name != "":
		beats.drop()
		beats.struck(now)
	else:
		beats.lay(now, c in TRAILS or c in AIR or c == "roll", not c in TRAILS and not c in AIR and c != "roll" and not c.begins_with("walk"), running)
		if fig.id.has("weapon"):
			beats.carry(now, PntBeats.TURN_ROLL if c == "roll" else (PntBeats.TURN_LAZY if _quiet > QUIET else PntBeats.TURN), turned, running)
	return now


## What this step begins or ends besides the move itself: landings, the brake, and where the weapon is carried.
func _before(c: String, name: String, _way: float, turned: bool, running: bool) -> void:
	var air := c in AIR
	var landed := clip in AIR and not air and name == "" and not c in ["roll", "hurt", "hit_mid", "ko"]
	if landed:
		var hard := clampf(0.42 + float(_fell) / HARD * 0.58, 0.42, 1.0)
		if c == "run":
			hard *= 0.45
		beats.begin(get_pose("land"), hard, Vector3i(3, roundi(5.0 * hard), roundi(8.0 + 6.0 * hard)))
	elif clip == "run" and _ran > 14 and not turned and name == "" and c in ["idle", "crouch"] and has("brake"):
		beats.begin(get_pose("brake"), 1.0, Vector3i(3, 4, 13))
	if running:
		_fell = _fell + 1 if c == "fall" else (_fell if air and c != "jump" else 0)
		_ran = _ran + 1 if c == "run" and not turned else 0
		_quiet = _quiet + 1 if c in ["idle", "aim_f"] and not beats.plays() else 0
		_thrown = _thrown if c == "ko" else 0
	if c in TRAILS:
		behind = true
	elif behind and _quiet == QUIET + 1:
		behind = false
		_from = now
		_melt(PntPose.mix(now, _idle(), 1.0), SOFT_ROUND)


## What he does now goes over into the next thing in so many steps.
func _melt(goal: PackedFloat32Array, soft: int) -> void:
	var was := now.duplicate()
	PntPose.unwind(was, goal)
	for i in PntPose.size:
		_off[i] = was[i] - goal[i]
	_off_left = soft
	_off_long = maxi(soft, 1)


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## The way of a blow between two poses, for the painter of the smear: 0 wind-up, 1 contact, 2 end.
func way(name: String, u: float) -> PackedFloat32Array:
	var a := wind(name)
	var b := get_pose(name + ".hit")
	if u <= 1.0:
		return PntPose.mix(a, b, u)
	var p := PntPose.mix(b, get_pose(name + ".end"), u - 1.0)
	p[PntPose.ROUND] += float(ROUNDS.get(name, 0.0)) * (u - 1.0)
	return p


## The wind-up as it is seen, with his face turned to us.
func wind(name: String) -> PackedFloat32Array:
	var p := get_pose(name + ".wind")
	if p[PntPose.LOOK] < 60.0:
		p[PntPose.LOOK] = minf(p[PntPose.LOOK] + TO_US, 60.0)
	return p


## True: in this part of the blow the weapon goes round on our side or behind him, not up or down.
func sweeps(name: String, after: bool) -> bool:
	var a := get_pose(name + (".hit" if after else ".wind"))
	var b := get_pose(name + (".end" if after else ".hit"))
	return absf(b[PntPose.DEEP] - a[PntPose.DEEP]) > 90.0


func _blow(name: String, phase: String, t: float, steps: int, spin: int) -> PackedFloat32Array:
	face = book[name + ".hit"].face
	match phase:
		"startup":
			var strike := clampf(steps * 0.36, 1.1, 4.0)
			var i := t * steps
			var ready := steps - strike
			var long := steps > LONG_WARNING
			if i <= ready:
				var w := wind(name)
				face = book[name + ".wind"].face
				var from := _from.duplicate()
				PntPose.unwind(from, w)
				var u := i / maxf(ready, 0.5)
				var quick := 1.0 - pow(1.0 - minf(u / (0.45 if long else 0.6), 1.0), 2.2)
				var p := PntPose.mix(from, w, quick + 0.07 * maxf(u - 0.6, 0.0) / 0.4)      # it creeps on: nobody stands quite still before a blow
				if long:                                                                    # pulled back a little further, then he trembles
					p[PntPose.HAND_R] -= 0.030 * smoothstep(0.4, 1.0, u)
					p[PntPose.LEAN] -= 3.0 * smoothstep(0.4, 1.0, u)
					var last := clampf(1.0 - (ready - i) / TREMBLE, 0.0, 1.0)
					if last > 0.0 and not calm:
						p[PntPose.HAND_R + 1] += sin(_in * 2.3) * 0.011 * last
						p[PntPose.LEAN] += sin(_in * 1.9) * 1.6 * last
				return p
			var k := clampf((i - ready) / strike, 0.0, 1.0)
			smear = maxf(pow(k, 1.35), 0.05)
			var on := _stretched(way(name, smear), 0.30 * sin(PI * minf(smear * 0.9, 1.0)))
			if long:                                      # the raised foot comes down first, then the blow goes over it
				var feet := PntPose.mix(wind(name), get_pose(name + ".hit"), minf(k * 2.0, 1.0))
				for n in range(PntPose.FOOT_R, PntPose.FOOT_L + 5):
					on[n] = feet[n]
			return on
		"active":
			if name in HELD:
				var h := get_pose(name + ".hit")
				h[PntPose.FOOT_R] += sin(_in * 0.7) * 0.01
				return h
			var s := t * maxi(steps - 1, 1)
			var u := t if ROUNDS.has(name) else 1.0 - pow(1.0 - minf(s / minf(maxf(steps - 1, 1), 5.0), 1.0), 2.4)
			if s < 2.6 or ROUNDS.has(name) and t < 1.0:
				smear = 1.0 + u
			return _stretched(way(name, 1.0 + u), 0.12 if s > 0.0 and s < 1.6 else 0.0)
		"recovery":
			var hit := get_pose(name + ".hit")
			var end := get_pose(name + ".end")
			if name in HELD:
				hit = end
			face = book[name + ".end"].face if t < 0.6 else "calm"
			var over := 1.0 + 0.10 * sin(minf(t / 0.36, 1.0) * PI)
			var p := PntPose.mix(hit, end, over)
			if t < 0.2:                               # the weapon goes on where it is nearer: over the shoulder or before him
				behind = PntPose.way(end[PntPose.AIM], end[PntPose.DEEP]).x < 0.05 and has("carry")
			var guard := _idle()
			PntPose.unwind(p, guard)
			return PntPose.mix(p, guard, _ease(clampf((t - 0.34) / 0.66, 0.0, 1.0)))
		"over":
			var end := get_pose("spin.end")
			face = "glad"
			var guard := _idle()
			PntPose.unwind(end, guard)
			return PntPose.mix(end, guard, _ease(clampf((t - 0.4) / 0.6, 0.0, 1.0)))
	# the spin: down into it, then round and round
	var wind := get_pose("spin.wind")
	if spin < 5:
		var from := _from.duplicate()
		PntPose.unwind(from, wind)
		return PntPose.mix(from, wind, 1.0 - pow(1.0 - (spin + 1) / 5.0, 2.0))
	var r := spin - 5
	var p := PntPose.mix(wind, get_pose("spin.hit"), _ease(minf(r / 6.0, 1.0)))
	p[PntPose.ROUND] = -(r * 27.0 * minf(0.5 + r / 24.0, 1.0))
	p[PntPose.HIPS + 1] += 0.012 * sin(r * 0.5)
	p[PntPose.HAND_R + 1] += 0.05 * sin(r * 0.19)
	p[PntPose.AIM] += 9.0 * sin(r * 0.19 + 0.7)
	smear = 1.5
	return p


## True: both feet have to do with the floor and he does not walk, so a foot that stands has to stay where it is (PntFeet).
func stands() -> bool:
	if blow != "":
		return not ROUNDS.has(blow) and blow != "spin" and not blow in HELD
	return clip in ["idle", "talk", "land", "crouch", "hurt", "hit_mid", "dizzy", "block_high", "parry", "aim_f", "crouch_aim"]


func _stretched(p: PackedFloat32Array, by: float) -> PackedFloat32Array:
	p[PntPose.LONG] += by
	return p


func _idle() -> PackedFloat32Array:
	var k := 0.5 - 0.5 * cos(TAU * life / BREATH)
	var on := "carry" if behind and has("carry") else "stand"
	var p := get_pose(on)
	var other := get_pose("stand_b") if on == "stand" else p.duplicate()
	if on == "carry":
		other[PntPose.BEND] += 3.0
		other[PntPose.HAND_R + 1] -= 0.012
	p = PntPose.mix(p, other, k)
	var still := 0.4 if calm else 1.0
	p[PntPose.AIM] += 1.2 * sin(TAU * life / BREATH - 0.9)
	p[PntPose.CRUNCH] -= 4.0 * k * still          # the chest fills
	p[PntPose.HIPS + 1] += 0.004 * k * still
	# now and then the weight goes to the other leg, and once in a while he looks aside
	var lean := smoothstep(-0.25, 0.25, sin(TAU * life / 420.0)) * 2.0 - 1.0
	p[PntPose.HIPS] += 0.013 * lean * still
	p[PntPose.SIDE] += 2.6 * lean * still
	p[PntPose.TIP] -= 2.2 * lean * still
	p[PntPose.TILT] += 2.0 * lean * still
	var aside := fposmod(life + 130.0, 640.0)
	var far := smoothstep(0.0, 14.0, aside) * (1.0 - smoothstep(64.0, 86.0, aside)) if aside < 90.0 else 0.0
	p[PntPose.LOOK] += TO_US + (5.0 * sin(life * 0.011) + 30.0 * far) * still
	p[PntPose.NOD] -= 4.0 * far * still
	if has("habit") and on == "stand" and clip == "idle":
		var h := fposmod(life + 200.0, HABIT)
		var does := _ease(clampf(h / 26.0, 0.0, 1.0)) * (1.0 - _ease(clampf((h - 130.0) / 30.0, 0.0, 1.0)))
		var own := get_pose("habit")
		own[PntPose.HAND_R + 1] += 0.012 * sin(h * 0.17)
		p = PntPose.mix(p, own, does)
	return p


func _go(c: String, t: float, how: Dictionary) -> PackedFloat32Array:
	match c:
		"idle", "aim_f", "crouch_aim", "aim_up", "aim_down": return _idle()
		"talk": return _talk()
		"run": return _run(t)
		"walk", "walk_f", "walk_b": return _walk(t)
		"dash", "backdash":
			var p := _run(0.30 if c == "dash" else 0.62)
			p[PntPose.LEAN] += 14.0 if c == "dash" else -34.0
			p[PntPose.HIPS + 1] -= 0.05
			face = "effort"
			return p
		"jump":
			var up := PntPose.mix(get_pose("jump"), get_pose("apex"), t * t * 0.8)
			if has("spring"):
				up = PntPose.mix(get_pose("spring"), up, _ease(clampf((_in - SPRING.x) / SPRING.y, 0.0, 1.0)))
			return _held(up, 24.0 + 10.0 * t)
		"apex": return _held(PntPose.mix(get_pose("apex"), get_pose("fall"), maxf(t - 0.5, 0.0) * 0.6), 40.0)
		"fall":
			var p := PntPose.mix(get_pose("apex"), get_pose("fall"), _ease(minf(_in / 12.0, 1.0)))
			p[PntPose.HAND_L + 1] += 0.015 * sin(life * 0.45)
			return _held(p, 40.0 + 16.0 * minf(_in / 18.0, 1.0))
		"land":
			if beats.plays():                         # it does the crouch, and longer than this clip lasts
				return _idle()
			return PntPose.mix(_held(get_pose("land"), 8.0), _idle(), _ease(clampf((t - 0.15) / 0.85, 0.0, 1.0)))
		"crouch": return _held(get_pose("land"), 8.0)
		"roll":
			face = "effort"
			return _roll(t)
		"hurt", "hit_mid", "hit_high", "hit_low":
			face = "hurt"
			var p := PntPose.mix(get_pose("hurt"), get_pose("hurt_b"), _ease(clampf((t - 0.15) / 0.5, 0.0, 1.0)))
			return PntPose.mix(_held(p, 58.0 - 26.0 * t), _idle(), _ease(clampf((t - 0.65) / 0.35, 0.0, 1.0)))
		"launched":
			face = "hurt"
			var p := get_pose("hurt")
			p[PntPose.LEAN] = -52.0 - 34.0 * t
			p[PntPose.FOOT_R] = 0.26
			p[PntPose.FOOT_R + 1] = 0.36
			p[PntPose.FOOT_L] = 0.38
			p[PntPose.FOOT_L + 1] = 0.22 + 0.05 * sin(life * 0.3)
			p[PntPose.HAND_R] = 0.0
			p[PntPose.HAND_R + 1] = 0.24
			p[PntPose.HAND_L + 1] = 0.26
			p[PntPose.AIM] = 70.0 + 18.0 * sin(life * 0.21)
			return p
		"knockdown":
			face = "hurt"
			return get_pose("lies")
		"ko":
			face = "hurt" if t < 0.7 else "sleep"
			if how.get("air", false):                 # thrown: it is over before he is down
				_thrown = 1
				return _go("launched", minf(_in / 20.0, 1.0), how)
			if _thrown > 0:                           # down on his back, once up again, and still
				_thrown += 1
				var up := 0.55 * sin(PI * minf((_thrown - 1) / 13.0, 1.0)) if _thrown > 3 else 0.0
				var q := PntPose.mix(_go("launched", 1.0, how), get_pose("lies"), _ease(minf(_thrown / 9.0, 1.0)))
				q[PntPose.HIPS + 1] += 0.11 * up
				q[PntPose.REST] = 1.0 - up
				return q
			if t < 0.35:
				return PntPose.mix(get_pose("hurt"), get_pose("knees"), _ease(t / 0.35))
			return PntPose.mix(get_pose("knees"), get_pose("lies"), _ease(clampf((t - 0.45) / 0.4, 0.0, 1.0)))
		"dizzy":
			face = "worried"
			var p := PntPose.mix(get_pose("hurt_b"), get_pose("knees"), 0.25)
			p[PntPose.LEAN] += 9.0 * sin(life * 0.075)
			p[PntPose.TILT] += 14.0 * sin(life * 0.075 + 0.9)
			p[PntPose.NOD] += 8.0 * cos(life * 0.15)
			return p
		"block_high", "parry":
			var p := get_pose("stand")
			p[PntPose.HAND_R] = 0.20
			p[PntPose.HAND_R + 1] = 0.0
			p[PntPose.AIM] = 104.0
			p[PntPose.HIPS + 1] -= 0.03
			face = "effort"
			return p
		"wall_slide", "climb": return get_pose("fall")
	return _idle()


## Air, roll and hurt know the weapon behind him; who had it before him keeps it there, at this angle.
func _held(p: PackedFloat32Array, aim: float) -> PackedFloat32Array:
	if behind or not fig.id.has("weapon"):
		return p
	p[PntPose.AIM] = aim
	p[PntPose.DEEP] = 14.0
	p[PntPose.HAND_R] = maxf(p[PntPose.HAND_R], 0.09)
	p[PntPose.HAND_R + 1] = clampf(p[PntPose.HAND_R + 1], -0.18, -0.06)
	return p


## Over the shoulder: hand down, back on the floor, up over one foot. The weapon keeps lying in the world while he turns.
func _roll(t: float) -> PackedFloat32Array:
	var at: Array = [[0.0, "roll_in", 0.0], [0.16, "roll_in", 52.0], [0.44, "tuck", 178.0], [0.70, "tuck", 292.0], [0.86, "roll_out", 352.0], [1.0, "roll_out", 360.0]]
	var i := 0
	while i < at.size() - 2 and t > float(at[i + 1][0]):
		i += 1
	var u := clampf((t - float(at[i][0])) / (float(at[i + 1][0]) - float(at[i][0])), 0.0, 1.0)
	var p := PntPose.mix(get_pose(at[i][1]), get_pose(at[i + 1][1]), _ease(u))
	p[PntPose.TUMBLE] = lerpf(at[i][2], at[i + 1][2], u)
	p[PntPose.REST] = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.90, 1.0, t))
	p[PntPose.AIM] = (182.0 if behind else -2.0) + p[PntPose.TUMBLE]
	p[PntPose.DEEP] = 10.0
	return p


## Sentences with rests between them: a hand goes up with the first word, marks one or two more, and goes back to where it belongs.
func _talk() -> PackedFloat32Array:
	face = "talking"
	var nth := floori(life / float(SENTENCE))
	var u := fposmod(life, SENTENCE) / float(SENTENCE)
	var one := "talk_b" if nth % 3 == 1 else "talk_a"
	var says := _ease(clampf(u / 0.13, 0.0, 1.0)) * (1.0 - _ease(clampf((u - 0.62) / 0.18, 0.0, 1.0)))
	var other := _ease(clampf((u - 0.30) / 0.14, 0.0, 1.0)) if nth % 3 == 2 else 0.0        # a long one: both hands after one another
	var goal := PntPose.mix(get_pose(one), get_pose("talk_b"), other)
	var p := PntPose.mix(_idle(), goal, says)
	var word := pow(maxf(sin(life * 0.155), 0.0), 3.0) * says                             # the beat of the words
	p[PntPose.HAND_R + 1] -= 0.022 * word
	p[PntPose.HAND_L + 1] -= 0.014 * word
	p[PntPose.NOD] += 4.0 * word
	return p


## One foot of a run or a walk: on the ground it goes back exactly as fast as the ground, so nothing slides. -> [ahead, up, heel]
static func foot(ph: float, stay: float, reach: float, front: float, lift: float, fold: float) -> Vector3:
	ph = fposmod(ph, 1.0)
	if ph < stay:
		var u := ph / stay
		return Vector3(front - reach * u, 0.0, lerpf(-14.0, 0.0, minf(u / 0.18, 1.0)) + 46.0 * smoothstep(0.55, 1.0, u))
	var u := (ph - stay) / (1.0 - stay)
	# behind it folds up, then the knee brings it to the front
	var x := front - reach + reach * _ease(clampf(u * 1.06 - 0.06, 0.0, 1.0)) - 0.07 * sin(PI * minf(u / 0.45, 1.0)) + 0.05 * sin(PI * clampf((u - 0.5) / 0.5, 0.0, 1.0))
	var y := lift * pow(sin(PI * pow(u, 0.72)), 1.25)
	var heel := lerpf(46.0, fold, smoothstep(0.0, 0.35, u)) if u < 0.4 else lerpf(fold, -14.0, smoothstep(0.4, 0.95, u))
	return Vector3(x, y, heel)


func _run(ph: float) -> PackedFloat32Array:
	var p := get_pose("run") if has("run") else get_pose("stand")
	var stay := REACH / STRIDE
	var r := foot(ph, stay, REACH, 0.24, 0.27, 96.0)
	var l := foot(ph + 0.5, stay, REACH, 0.24, 0.27, 96.0)
	var sw := cos(TAU * (ph - 0.02))              # 1: the near leg is ahead
	var two := cos(TAU * 2.0 * (ph - stay * 0.5))  # 1: in the middle of a step on the ground
	p[PntPose.HIPS] = 0.0
	p[PntPose.HIPS + 1] = 0.492 - 0.026 * two
	p[PntPose.YAW] = 34.0 + 11.0 * sw
	p[PntPose.TWIST] = -20.0 * sw + 6.0
	p[PntPose.LEAN] = 17.0
	p[PntPose.BEND] = 8.0 + 2.0 * two
	p[PntPose.SIDE] = 4.0 * sin(TAU * ph)
	p[PntPose.LOOK] = 14.0
	p[PntPose.NOD] = -13.0
	PntPose.put(p, PntPose.FOOT_R, Vector3(r.x, r.y, 0.055))
	p[PntPose.FOOT_R + 3] = r.z
	p[PntPose.FOOT_R + 4] = 16.0
	PntPose.put(p, PntPose.FOOT_L, Vector3(l.x, l.y, -0.045))
	p[PntPose.FOOT_L + 3] = l.z
	p[PntPose.FOOT_L + 4] = 6.0
	# the long blade trails behind, the free arm swings with the far... against the near leg
	p[PntPose.BOTH] = 0.0
	PntPose.put(p, PntPose.HAND_R, Vector3(-0.10 - 0.05 * sw, -0.19 + 0.015 * two, 0.20))
	p[PntPose.AIM] = 190.0 + 4.0 * two + 3.0 * sw
	p[PntPose.DEEP] = 10.0
	p[PntPose.GRIP] = -0.17
	PntPose.put(p, PntPose.HAND_L, Vector3(0.05 + 0.19 * sw, -0.17 + 0.09 * absf(sw) * (1.0 if sw > 0.0 else 0.35), -0.13))
	PntPose.put(p, PntPose.ELBOW_L, Vector3(-1.0, -0.45, -0.35))
	PntPose.put(p, PntPose.ELBOW_R, Vector3(-0.7, -0.2, 0.9))
	p[PntPose.FIST_L] = 0.7
	return p


func _walk(ph: float) -> PackedFloat32Array:
	var p := _idle()
	var stay := 0.62
	var reach := WALK_STRIDE * stay
	var r := foot(ph, stay, reach, 0.27, 0.07, 52.0)
	var l := foot(ph + 0.5, stay, reach, 0.27, 0.07, 52.0)
	var sw := cos(TAU * (ph - 0.03))
	var two := cos(TAU * 2.0 * (ph - 0.06))
	p[PntPose.HIPS] = 0.0
	p[PntPose.HIPS + 1] = minf(p[PntPose.HIPS + 1], 0.482) - 0.012 * two
	p[PntPose.YAW] += 8.0 * sw
	p[PntPose.TWIST] += -13.0 * sw
	p[PntPose.LEAN] += 4.0
	p[PntPose.SIDE] += 2.5 * sin(TAU * ph)
	PntPose.put(p, PntPose.FOOT_R, Vector3(r.x, r.y, 0.06))
	p[PntPose.FOOT_R + 3] = r.z
	p[PntPose.FOOT_R + 4] = 28.0
	PntPose.put(p, PntPose.FOOT_L, Vector3(l.x, l.y, -0.045))
	p[PntPose.FOOT_L + 3] = l.z
	p[PntPose.FOOT_L + 4] = 10.0
	if not fig.id.has("weapon"):
		p[PntPose.HAND_R] += -0.13 * sw
		p[PntPose.HAND_L] += 0.13 * sw
	else:
		p[PntPose.HAND_R + 1] -= 0.008 * two
	return p
