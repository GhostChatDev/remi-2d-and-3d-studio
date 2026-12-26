class_name DuelMoves
extends DuelFalls
## How a painted person moves who duels with Remi (CmbDuel): warns, strikes, is repelled and thrown off his balance, wards off, kneels, takes the final stroke, stands up as another.
## It is no row of pictures: it knows the step in which each blow lands, and lays the weapon exactly where it meets the other one (DuelMeets).
##   DuelMoves.wear(foe, "res://game/art/toll_keeper")        -> PntSkin          the poses stand in poses.txt of the figure's folder
## Poses: <blow>.wind .hit .end, stand, spent, ward.<side>, ward.bright, sprung.<side>, flung, flung.b, pinned.<answer>, open.1, open.2, kneel, struck, dark, rise.1, rise.2, yield.1, yield.2;
## with "low_" before stand and spent: those of the second lamp.

const STRIKE: int = 6                      # steps from the end of the warning to the contact
const HEAVY: int = 8                       # of the great ones
const GREAT: Array[String] = ["crash", "thrust", "sweep", "grab", "turn"]
const SPRINGS: float = 7.0                 # steps in which a repelled weapon flies back
const STALK: float = 0.62                  # body heights in one round of his fighting steps
const LIT: Color = Color(1.20, 1.17, 1.14)  # who duels has to be read against any wall
const QUICK: float = 0.0045                # body heights a step; slower he only sets his feet by themselves


static func wear(who: CmbFoe, folder: String, how_tall: float = 0.0) -> PntSkin:
	PntSkin.flash_most = 0.25
	var skin := PntSkin.wear(who, folder, how_tall)
	if skin == null:
		return null
	var m := DuelMoves.new(skin.fig)
	var from: String = CmbDuel.book.duelists[who.duel.name].get("poses", "") if who.duel != null else ""
	if from != "":                              # as the one it learnt from, and over that what it does its own way (its poses.txt)
		m.borrow(folder.get_base_dir().path_join(from))
		if FileAccess.file_exists(folder.path_join("poses.txt")):
			m.borrow(folder)
	m.foe = who
	m.meets = DuelMeets.new(skin.fig, skin.tall)
	skin.moves = m
	skin.bars = false
	skin.watches = false
	skin.modulate = LIT
	who.self_modulate.a = 0.0
	who.warded.connect(m._warded)
	who.repelled_by_hero.connect(func(_f: CmbFoe, _c: int) -> void:
		skin.take = PntTake.new()                  # what still shook him from a stroke before is over: wood stands on wood, and that is the picture
		m._met = true)
	who.moved.connect(m._hears)
	return skin


## A bodyguard moves as the one it learnt from; its own pose file holds only what is other.
func borrow(folder: String) -> void:
	var mine := book.duplicate()
	PntPose.read(FileAccess.get_file_as_string(folder.path_join("poses.txt")), problems, mine)
	book = mine


func _warded(_f: CmbFoe, count: int, bright: bool, at: Vector2) -> void:
	ward_t = 0
	ward_at = at
	ward_side = "bright" if bright else ["middle", "high", "low"][(count - 1) % 3]


func _hears(what: String, how: Dictionary) -> void:
	match what:
		"answered": _what = how.get("what", "")
		"swing": _met = true


# --- one step --------------------------------------------------------------------------------------------------------------------------------------

func step(state: Dictionary, how: Dictionary = {}, running: bool = true) -> PackedFloat32Array:
	var facing: float = how.get("facing", state.get("facing", 1))
	var turned := _facing != 0.0 and facing != _facing
	if turned:
		now = PntPose.mirrored(now)
		_begun = PntPose.mirrored(_begun) if not _begun.is_empty() else _begun
	_facing = facing
	if running:
		life += 1
		_in += 1
		since += 1
		ward_t += 1
		_paces += foe.vel.x * facing / float(foe.size.y) / STALK
	var b := foe.duel.row.now() if foe.st in ["warn", "attack"] else {}
	var key: String = foe.st + (":%s%d" % [b.id, b.i] if not b.is_empty() else "")
	if key == "attack:" + _key.trim_prefix("warn:"):          # the same blow, now it lands
		_key = key
	smear = 0.0
	blow = ""
	clip = "idle"
	face = "calm"
	_lands(b)
	if key != _key:
		_begins(key)
	var goal := _goal(b).duplicate()             # the held contact itself stays as it is
	if _off_left > 0:
		if running:
			_off_left -= 1
		var k := float(_off_left) / _off_long
		k = k * k * (3.0 - 2.0 * k)
		for i in PntPose.size:
			goal[i] += _off[i] * k
	for k: int in [PntPose.FOOT_R + 1, PntPose.FOOT_L + 1]:
		goal[k] = maxf(goal[k], 0.0)
	if not ActStep.spares():                    # a whole solve: only for a step that is shown
		meets.over_ground(goal)
	now = goal
	return now


## In the step of a contact the picture is the contact, whatever he does from now on; the freeze holds it.
func _lands(b: Dictionary) -> void:
	if not b.is_empty() and int(b.at) - foe.duel.row.s >= 0:
		last = b
	if _met and not last.is_empty() and has(last.id + ".hit"):
		since = 0
		held = _contact(last)
	_met = false


func _begins(key: String) -> void:
	_key = key
	_in = 0
	_begun = now.duplicate()
	_fix = []
	var soft := {"move": 14, "sleep": 14, "recover": 0, "ward": 2, "warn": 0, "attack": 0, "stun": 0, "dizzy": 0, "rise": 0, "dead": 0}
	_off_left = 0
	if since > 0 and int(soft.get(foe.st, 8)) > 0:
		_melt(_goal({}), int(soft.get(foe.st, 8)))


func _goal(b: Dictionary) -> PackedFloat32Array:
	match foe.st:
		"warn", "attack":
			if not b.is_empty() and has(b.id + ".hit"):
				return _strikes(b)
			return _stands_open()
		"recover": return _stands_open()
		"ward": return _wards()
		"stun": return _pinned()
		"dizzy": return _reels()
		"rise": return _rises()
		"dead": return _yields()
	return _fights()


func stands() -> bool:
	return clip == "idle"


# --- standing and going ----------------------------------------------------------------------------------------------------------------------------

## Step by step, the front foot first, never crossed: the hips sink with each one and the weapon dips after it.
func _fights() -> PackedFloat32Array:
	var p := stance()
	var speed := absf(foe.vel.x) / float(foe.size.y)
	if speed > QUICK:
		clip = "stalk"
		var on := smoothstep(QUICK, QUICK * 2.2, speed)
		var two := cos(TAU * 2.0 * (_paces - 0.12))
		for one: Array in [[PntPose.FOOT_R, 0.0], [PntPose.FOOT_L, 0.5]]:
			var i: int = one[0]
			var f := foot(_paces + float(one[1]), 0.62, STALK * 0.62, STALK * 0.31, 0.055, 26.0)
			p[i] = lerpf(p[i], p[i] * 0.72 + f.x, on)
			p[i + 1] = f.y * on
			p[i + 3] = lerpf(p[i + 3], maxf(f.z, -10.0) * 0.7, on)
		p[PntPose.HIPS + 1] -= (0.012 + 0.014 * two) * on
		p[PntPose.LEAN] += 4.0 * on * signf(foe.vel.x * _facing)
		p[PntPose.HAND_R + 1] -= 0.010 * cos(TAU * 2.0 * (_paces - 0.24)) * on
		p[PntPose.SIDE] += 3.0 * sin(TAU * _paces) * on
	var u := _sees_a_stroke()
	if u > 0.0:
		p = PntPose.mix(p, _ward_pose("middle" if foe.duel.strokes % 3 == 0 else "high" if foe.duel.strokes % 3 == 1 else "low"), 0.55 * u)
	return p


## Remi begins a stroke before him: his weapon is on its way already.
func _sees_a_stroke() -> float:
	var he := foe.target()
	if not he is CmbHero or he.st != "attack" or foe.duel.far() > 1.7 or he.facing == foe.facing:
		return 0.0
	var a := (he as CmbHero).attack
	return clampf(float(he.t) / maxi(a.startup, 1), 0.0, 1.0) if he.t <= a.startup + 1 else 0.0


# --- his blows -------------------------------------------------------------------------------------------------------------------------------------

func _long(b: Dictionary) -> int:
	return HEAVY if b.id in GREAT else STRIKE


## The way of a blow, 0 warning, 1 contact, 2 end, with the weapon laid on the place where it meets. The smear asks it too.
func way(name: String, u: float) -> PackedFloat32Array:
	var p := super(name, u)
	if not _fix.is_empty():
		var k := smoothstep(0.15, 1.0, u) if u <= 1.0 else 1.0 - smoothstep(1.0, 1.7, u)
		for i in PntPose.size:
			p[i] += _fix[i] * k
	return p


func _contact(b: Dictionary) -> PackedFloat32Array:
	var p := get_pose(b.id + ".hit")
	var at := meets.contact(foe, b)
	_fix = meets.fix(p, at, b.id in ["butt", "tock"], foe) if at != Vector2.INF else PackedFloat32Array()
	if not _fix.is_empty():
		for i in PntPose.size:
			p[i] += _fix[i]
	return p


func _strikes(b: Dictionary) -> PackedFloat32Array:
	blow = b.id
	face = book[b.id + ".hit"].face
	var before := int(b.at) - foe.duel.row.s
	if before <= 0:
		return _after(b)
	var all := maxi(int(b.at) - foe.duel.row.from(b), 1)
	var strike := mini(_long(b), roundi(all * 0.45))
	var ready := all - strike
	var i := all - before
	if before > strike:
		return _gathers(b, i, ready)
	var k := float(strike - before) / strike
	_contact(b)
	smear = maxf(pow(k, 1.5), 0.04)
	var p := _stretched(way(b.id, smear), 0.10 * sin(PI * smear))
	for n in range(PntPose.FOOT_R, PntPose.FOOT_L + 5):             # the front foot is down before the blow goes over it
		p[n] = lerpf(wind(b.id)[n], get_pose(b.id + ".hit")[n], minf(k * 1.7, 1.0))
	return p


## Into the warning, quickly at first; it creeps on, sinks for a moment, and trembles before it breaks loose.
func _gathers(b: Dictionary, i: int, ready: int) -> PackedFloat32Array:
	var w := wind(b.id)
	face = book[b.id + ".wind"].face
	var from := _begun.duplicate()
	PntPose.unwind(from, w)
	var u := clampf(i / maxf(ready, 1.0), 0.0, 1.0)
	var quick := 1.0 - pow(1.0 - minf(u / (0.55 if ready > 20 else 0.85), 1.0), 2.4)
	var p := PntPose.mix(from, w, quick)
	var creeps := smoothstep(0.45, 1.0, u)
	p[PntPose.HAND_R] -= 0.022 * creeps
	p[PntPose.LEAN] -= 3.0 * creeps
	p[PntPose.HIPS + 1] -= 0.014 * creeps
	if b.id == "turn":                            # once round himself while he gathers
		p[PntPose.ROUND] = -360.0 * _ease(clampf(u / 0.9, 0.0, 1.0))
	if ready > 24 and u > 0.7 and not calm:
		p[PntPose.HAND_R + 1] += sin(_in * 2.3) * 0.006 * creeps
		p[PntPose.AIM] += sin(_in * 1.9) * 1.2 * creeps
	return p


## Nothing stopped it: it goes on. A block holds it, a repel throws it back.
func _after(b: Dictionary) -> PackedFloat32Array:
	if b.get("landed", "") == "repel":
		return _springs(b)
	var n := float(-(int(b.at) - foe.duel.row.s)) if foe.st == "attack" else float(since)
	if held.is_empty() or n <= 0.0:
		return held if not held.is_empty() else get_pose(b.id + ".hit")
	var u := 1.0 - pow(1.0 - minf(n / 6.0, 1.0), 2.4)
	if b.get("landed", "") == "block":             # wood stands on wood, then it slips off
		var p := held.duplicate()
		p[PntPose.HAND_R] -= 0.035 * sin(PI * minf(n / 6.0, 1.0))
		p[PntPose.LEAN] -= 4.0 * sin(PI * minf(n / 8.0, 1.0))
		return PntPose.mix(p, get_pose(b.id + ".end"), 0.55 * smoothstep(4.0, 12.0, n))
	if n < 3.0:
		smear = 1.0 + u
	return PntPose.mix(held, get_pose(b.id + ".end"), u)


## Off the pencil: first the weapon, with it the arm, then the body, and the front foot leaves the ground.
func _springs(b: Dictionary) -> PackedFloat32Array:
	var wide: bool = foe.duel.flung or b.get("last", false)
	var to := get_pose("flung" if wide else "sprung." + String(b.side))
	face = "surprised"
	var from := held.duplicate()
	PntPose.unwind(from, to)
	var arm := 1.0 - pow(1.0 - minf(since / SPRINGS, 1.0), 3.0)
	var rest_ := _ease(minf(since / (SPRINGS + 3.0), 1.0))
	var p := from.duplicate()
	for i in PntPose.size:
		p[i] = lerpf(from[i], to[i], arm if i >= PntPose.HAND_R and i < PntPose.FOOT_R else rest_)
	if since < SPRINGS and not calm:              # the wood rings
		p[PntPose.AIM] += 5.0 * sin(since * 2.4) * (1.0 - since / SPRINGS)
	return p


# --- open ------------------------------------------------------------------------------------------------------------------------------------------

func _stands_open() -> PackedFloat32Array:
	if last.is_empty() or held.is_empty():
		return _fights()
	var p := _after(last)
	blow = ""
	smear = 0.0
	var lasts := int(foe.pattern.get("recover", 40)) + (int(foe.duel.n.flung) if foe.duel.flung else 0)
	var breath := 0.5 - 0.5 * cos(TAU * life / 44.0)
	var tired := get_pose(low() + "spent" if has(low() + "spent") else "stand")
	var goes := smoothstep(9.0, 24.0, since)
	if last.get("landed", "") == "repel":
		tired = get_pose("flung.b")
		goes = smoothstep(SPRINGS + 3.0, SPRINGS + 19.0, since)
	PntPose.unwind(p, tired)
	p = PntPose.mix(p, tired, goes)
	face = "hurt" if goes > 0.5 else face
	p[PntPose.CRUNCH] -= 6.0 * breath * goes
	p[PntPose.HIPS + 1] += 0.008 * breath * goes
	var back := smoothstep(float(lasts - 16), float(lasts), foe.t)
	if back > 0.0:
		var s := stance()
		PntPose.unwind(p, s)
		p = PntPose.mix(p, s, back)
	return p


# --- he wards off ----------------------------------------------------------------------------------------------------------------------------------

## Wood on blade, there where the stroke came; his arms give, his weight goes back on the hind foot, and he is up again.
func _wards() -> PackedFloat32Array:
	face = "angry" if ward_side == "bright" else "effort"
	var p := _ward_pose(ward_side)
	if ward_at != Vector2.INF:
		var f := meets.lay_on(p, ward_at, foe)
		for i in PntPose.size:
			p[i] += f[i]
	var gives := sin(PI * minf(ward_t / 9.0, 1.0)) * exp(-ward_t * 0.10)
	p[PntPose.HIPS] -= 0.040 * gives
	p[PntPose.LEAN] -= 7.0 * gives
	p[PntPose.HAND_R] -= 0.045 * gives
	p[PntPose.AIM] += 9.0 * gives
	return p
