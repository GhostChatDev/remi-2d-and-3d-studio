class_name NerinForm
extends Node2D
## Remi and Nerin change places: one button, and the other of them is played. Body, health, mana and jump are the same hero (RemiHero); what changes is the figure, the list of
## blows (data/nerin_moves.json), the 30 skills (SkillBook.who) and who walks along (NerinMate, RemiMate). Her blows are water, and what ends a row is ice.
##   game.form.swaps()        form.leads: she is played        form.shown: she is seen (while people talk Remi stands there, for it is his tale)
## Her strokes wet whom they hit; the blows of FREEZES turn a wet one to ice, and the next blow breaks it (NerinFrost).

signal changed(her: bool)

const LIST: String = "data/nerin_moves.json"
const RESTS: int = 24                      # steps from one change to the next
const NOT_FROM: Array[String] = ["dead", "fallen", "thrown", "beetle", "up", "snatched", "hurt", "tongue", "swing", "ledge", "climb", "climb_up", "guard_hit", "guard_break", "final_stroke", "stand_on", "repel", "dodge"]
const FREEZES: Array[String] = ["great_swing", "cross_out", "great_round", "over_stroke", "full_stop", "pencil_slam"]
const WATER: Array[Color] = [Color("#14708f"), Color("#3cc0d2"), Color("#b9f1f2"), Color("#ffffff")]
const ICE: Array[Color] = [Color("#4a8fc0"), Color("#9adcf2"), Color("#e4faff"), Color("#ffffff")]
const FADES: int = 11                      # steps a stroke stays after it was drawn
const MOST: int = 70                       # drops and splinters
## The skill in which she is a wave herself has three more: [from, to (degrees, 0 ahead, 90 up), how far, middle (ahead, up), how flat, how broad, steps it is drawn in, steps it waits]
const STROKES: Dictionary = {
	"wind_dash": [[-86, 84, 0.58, 0.26, 0.52, 0.95, 0.50, 6, 0], [-75, 75, 0.50, 0.02, 0.52, 0.90, 0.32, 6, 4], [-65, 65, 0.42, -0.22, 0.52, 0.85, 0.24, 6, 8]],
}
const TRAIL: int = 12                      # steps the water stays where the blade went
const FINE: int = 4                        # places between two steps

var game: MapGame
var hero: RemiHero
var leads: bool = false
var shown: bool = false
var skin: PntSkin = null                   # hers, on the hero
var remi: RemiMate = null                  # he walks along while she leads
var _frog: PntFrogSkin
var _rests: int = 0
var _strokes: Array[Dictionary] = []       # {row, ice, age, way, at}
var _bits: Array[Dictionary] = []          # {at, v, age, life, size, ice, turn}
var _blow: String = ""
var _t0: int = -1
var _t: int = 0
var _pack := ActBatch.new()
var _dice := RandomNumberGenerator.new()
var _sword: float = 0.0                    # the blade in her hand: water first, from a half on it is ice
var _path: Array[Dictionary] = []          # where the blade went: {grip, tip, age, cut (a new stroke begins here)}
var _stood: Vector2 = Vector2.INF
var _lance: Dictionary = {}                # of a thrust: {at, way, age}
var _was: Array = []                       # grip and tip of the step before
var _quiet: int = 999                      # steps since her last blow
var _wake: Array[Dictionary] = []          # the water she slides on: {at, age}
var _shell: float = 0.0                    # the shield while she guards
var _ring: float = 0.0                     # and the water of her whirl


static func of(g: MapGame) -> NerinForm:
	var f := NerinForm.new()
	f.name = "form"
	f.game = g
	g.form = f                                     # before anything is asked of it: her list and her skills depend on who leads
	f.hero = g.stage.remi
	f._frog = g.stage.skin
	f.top_level = true
	f.z_index = 13
	f.process_physics_priority = 4
	f._dice.seed = 23
	f.hero.form = f
	f.hero.add_child(f)
	f.hero.repelled.connect(func(_h: Dictionary, _c: int, at: Vector2) -> void:
		if f.leads:
			f.throws(at, 12, true, Vector2(f.hero.facing * 0.02, -0.02)))
	if g.tale.now.get("leads", "remi") == "nerin":
		f.turns(true)
	return f


func may() -> bool:
	return _rests == 0 and is_instance_valid(game.nerin) and not game.is_quiet() and not hero.st in NOT_FROM and hero.skill.now == "" and hero.skill.arts.holds == 0


## The button.
func swaps() -> bool:
	if not may():
		return false
	turns(not leads)
	SndBox.play("duel_splash", hero, 0.05)
	throws(hero.middle(), 26, leads, Vector2(0, -0.012))
	return true


func turns(her: bool) -> void:
	if her == leads:
		return
	leads = her
	_rests = RESTS
	var style: Dictionary = hero.get_meta("snd_style", {})      # what listens to him holds this very book: a new page in it
	if not style.is_empty():
		style.clear()
		style.merge(MapSounds.style("nerin" if her else "remi"))
	SkillBook.who = "nerin" if her else "remi"
	game.tale.now["leads"] = SkillBook.who
	if her and not SkillBook.has(game.tale, SkillBook.book().gift):
		game.tale.now.skills.append(SkillBook.book().gift)
	var hp := hero.hp
	var mana := hero.skill.mana
	if not hero.st in ["stand", "air", "crouch"]:
		hero.go("stand" if hero.on_floor else "air")
	hero.forgets()
	hero.takes(game._list(), MapStage.TALL)
	game.stage.scene.sparks.learn(hero.list, MapStage.TALL)
	game._learned()
	hero.feel.max_hp = game.tale.most_health()
	hero.hp = mini(hp, hero.feel.max_hp)
	hero.skill.mana = minf(mana, hero.skill.most)
	_wears()
	changed.emit(her)


## Who is seen: while people talk or something is shown it is Remi.
func _wears() -> void:
	var talks: bool = game.moments != null and game.moments.runs != "" or game.screens.top != null and game.screens.top.what == "talk"
	var her := leads and not talks
	if her == shown:
		return
	shown = her
	if her and skin == null:
		skin = PntSkin.new()
		skin._who = hero
		skin.fig = PntFigure.open(NerinMate.HOME)
		skin.tall = MapStage.TALL * NerinMate.TALL
		skin._dress()
		skin.modulate = NerinMate.LIT
		skin.fears = false
		hero.add_child(skin)
		hero.moved.connect(skin._told)
		MapStage.plain(skin)
	_frog.name = "skin_away" if her else "skin_"
	if skin != null:
		skin.name = "skin" if her else "skin_nerin"
		skin.visible = her
		skin.process_mode = PROCESS_MODE_INHERIT if her else PROCESS_MODE_DISABLED
	if not her:
		_frog.name = "skin"
	_frog.visible = not her
	_frog.process_mode = PROCESS_MODE_DISABLED if her else PROCESS_MODE_INHERIT
	hero.skin = skin if her else _frog
	hero.wears(hero.skin)
	game.stage.things.visible = not her
	game.stage.feel._skin = null if her else _frog
	game.stage.feel.hers = her
	for c in hero.get_children():
		if c is RemiClash:
			c.skin = null if her else _frog
	var n := game.nerin
	n.led = her
	n.visible = not her
	n.skin.process_mode = PROCESS_MODE_DISABLED if her else PROCESS_MODE_INHERIT
	if not her:
		n.comes()
	if her and remi == null:
		remi = RemiMate.along(game)
	if remi != null:
		remi.visible = her
		remi.process_mode = PROCESS_MODE_INHERIT if her else PROCESS_MODE_DISABLED
		if her:
			remi.comes()


func _exit_tree() -> void:
	SkillBook.who = "remi"


## Where her near hand is.
func hand() -> Vector2:
	if skin == null:
		return hero.middle()
	var p: Vector3 = skin.body.solve.spot[skin.fig.id["fingers_r"]]
	return hero.position + PntSolve.seen(p) * skin.tall * Vector2(skin.body.facing, 1)


## The words of his states in those of her figure.
func tells(s: Dictionary) -> void:
	match hero.st:
		"guard", "guard_hit": s.merge({"clip": "sword_1", "phase": "active", "attack": "shield"}, true)
		"repel": s.merge({"clip": "sword_1", "phase": "active", "attack": "turned"}, true)
		"final_stroke":
			var hit := maxi(int(s.get("contact", 20)), 1)
			var late := float(hero.t - hit) / 30.0
			s.merge({"clip": "sword_final", "attack": "great_swing", "phase": "startup" if hero.t < hit else "recovery", "t": float(hero.t) / hit if hero.t < hit else clampf(late, 0.0, 1.0)}, true)
		"guard_break": s.merge({"clip": "dizzy", "phase": "loop", "attack": ""}, true)
		"fallen", "beetle": s.merge({"clip": "knockdown", "phase": "loop", "attack": ""}, true)
		"up", "stand_on": s.merge({"clip": "land", "phase": "recovery", "attack": ""}, true)
		"thrown", "snatched": s.merge({"clip": "launched", "phase": "stun", "attack": ""}, true)
		"wall": s.clip = "fall"
	if s.clip == "wade":
		s.clip = "walk"


## Whom her blow met: wet, and ice where a row ends.
func hits(blow: String, results: Array[Dictionary]) -> void:
	for r in results:
		var f: Object = (r.box as ActBox).body
		throws(r.at, 6, blow in FREEZES, Vector2(hero.facing * 0.014, -0.014))
		if not f is CmbFoe or (f as CmbFoe).st == "dead" or r.result != "hit":
			continue
		if blow in FREEZES and game.nerin.frost.is_wet(f as CmbFoe):
			game.nerin.frost.freezes(f as CmbFoe)
		else:
			game.nerin.frost.wets(f as CmbFoe)


func throws(at: Vector2, many: int, ice: bool, v: Vector2) -> void:
	var h := float(hero.feel.size.y)
	for i in (many if not ActJuice.calm else many / 3):
		if _bits.size() >= MOST:
			_bits.pop_front()
		_bits.append({"at": at, "v": (v + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(0.004, 0.026)) * h, "age": 0, "life": _dice.randi_range(16, 34), "size": h * _dice.randf_range(0.008, 0.026), "ice": ice, "turn": _dice.randf() * TAU})


func _physics_process(_delta: float) -> void:
	if game.stage == null or not is_instance_valid(game.nerin):
		return
	_wears()
	if not ActStep.running():
		return
	_t += 1
	_rests = maxi(_rests - 1, 0)
	if _t > 420 and _t % 60 == 0 and not "swap_told" in game.tale.now.flags and not game.is_quiet() and not game.is_fighting():
		game.tale.set_flag("swap_told", true)
		game.whisper.says("nerin", "glad", game.tale.book.t("map_ui.swap_touch") if TchPad.on() else game.tale.book.t("map_ui.swap_new", {"key": game.screens.button_name(MapKeys.SWAP)}))
	var h := float(hero.feel.size.y)
	if shown:
		_light()
		_begins()
	_carries(h)
	_shell = move_toward(_shell, 1.0 if shown and hero.st in ["guard", "guard_hit", "repel"] else 0.0, 0.18)
	_ring = move_toward(_ring, 1.0 if shown and hero.st == "spin" else 0.0, 0.10)
	for s in _strokes:
		s.age += 1
		if s.age < int(s.row[7]) + 3:
			s.at = hero.position
			var u := _head(s)
			if s.age > 0 and u < 1.0:
				throws(_on(s, u, 1.0, h), 1, s.ice, Vector2.ZERO)
	_strokes = _strokes.filter(func(s: Dictionary) -> bool: return s.age < int(s.row[7]) + FADES)
	for b in _bits:
		b.age += 1
		b.at += b.v
		b.v = b.v * 0.97 + Vector2(0, 0.0016 * h)
		b.turn += 0.12
	for w in _wake:
		w.age += 1
	_wake = _wake.filter(func(w: Dictionary) -> bool: return w.age < 26)
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


const THRUSTS: Array[String] = ["eraser_end", "dart", "air_dart", "wind_dash"]
const LONG: float = 0.42                   # body heights of the blade
const KEEPS: int = 80                      # steps after a blow until it melts


## Water runs into her hand and freezes; it goes where the stroke goes, and when it is quiet again it melts.
func _carries(h: float) -> void:
	var strikes: bool = shown and hero.st == "attack"
	_quiet = 0 if strikes else _quiet + 1
	var has_ := shown and (strikes or _quiet < KEEPS) and not hero.st in ["guard", "guard_hit", "repel", "spin", "thrown", "beetle", "fallen", "dead"]
	var before := _sword
	_sword = move_toward(_sword, 1.0 if has_ else 0.0, 0.22 if has_ else 0.07)
	if before >= 1.0 and _sword < 1.0:
		for i in 5:
			throws(grip().lerp(tip(h), i / 5.0), 2, false, Vector2(0, 0.006))
	var way := float(hero.facing)
	if shown and hero.st == "roll" and hero.on_floor:
		_wake.append({"at": hero.position, "age": 0})
		if _t % 2 == 0:
			throws(hero.position + Vector2(-way * 0.2, -0.03) * h, 2, false, Vector2(-way * 0.012, -0.016))
	if skin != null:
		skin.body.solve.wields = smoothstep(0.0, 0.5, _sword)
		skin.moves.ready = move_toward(skin.moves.ready, 1.0 if has_ else 0.0, 0.07)
	_follows(h, strikes)


## The water is drawn where the blade truly went: between two steps grip and point go on along a bow, not along a line.
func _follows(h: float, strikes: bool) -> void:
	var went := hero.position - _stood if _stood != Vector2.INF else Vector2.ZERO      # it goes along with her, or a fall would draw it out into stripes
	_stood = hero.position
	went = went.limit_length(0.2 * h) * Vector2(0.55, 0.92)
	for p in _path:
		p.age += 1
		p.grip += went
		p.tip += went
	if not _was.is_empty():
		_was[0] += went
		_was[1] += went
	_path = _path.filter(func(p: Dictionary) -> bool: return p.age < TRAIL)
	var a := hero.attack
	if not _lance.is_empty():
		_lance.age += 1
		if _lance.age < 5 and strikes and skin != null:
			_lance.at = tip(h)
		if _lance.age > 13:
			_lance = {}
	if strikes and a != null and a.name in THRUSTS and hero.t == a.startup - 1 and skin != null:
		_lance = {"at": tip(h), "way": (tip(h) - grip()).normalized() if tip(h) != grip() else Vector2(hero.facing, 0), "age": 0}
		throws(tip(h), 8, true, Vector2(hero.facing * 0.020, 0))
	var cuts: bool = _sword > 0.3 and strikes and a != null and not a.name in THRUSTS and a != null and hero.t >= a.startup - 4 and hero.t <= a.startup + mini(a.active, 9) + 2
	if not cuts:
		_was = []
		return
	var now := [grip(), tip(h)]
	if _was.is_empty() or hero.t < int(_was[2]):
		_path.append({"grip": now[0], "tip": now[1], "age": 0, "cut": true})
	else:
		var from: Vector2 = _was[1] - _was[0]
		var to: Vector2 = now[1] - now[0]
		var turn := from.angle_to(to)
		if absf(turn) < 0.05 and (to - from).length() < 0.05 * h and (now[0] as Vector2).distance_to(_was[0]) < 0.05 * h:      # the swing is over
			_was = [now[0], now[1], hero.t]
			return
		for i in range(1, FINE + 1):
			var u := float(i) / FINE
			var g: Vector2 = (_was[0] as Vector2).lerp(now[0], u)
			_path.append({"grip": g, "tip": g + from.rotated(turn * u).normalized() * lerpf(from.length(), to.length(), u), "age": 0 if i == FINE else 1, "cut": false})
		if (now[1] as Vector2).distance_to(_was[1]) > 0.10 * h:
			throws(now[1], 1, a.name in FREEZES or _t % 2 == 0, (now[1] - _was[1]).normalized() * 0.012)
	_was = [now[0], now[1], hero.t]


## Where the blade lies in her fist, and its point. It points where her pose says, towards us and away from us it is shorter.
func grip() -> Vector2:
	if skin == null:
		return hero.middle()
	return hero.position + skin.position + PntSolve.seen(skin.body.solve.grip_at()) * skin.tall * Vector2(skin.body.facing, 1)


func tip(h: float) -> Vector2:
	var d := PntSolve.seen(skin.body.solve.weapon_way) * Vector2(skin.body.facing, 1)
	return grip() + d * h * LONG * smoothstep(0.0, 0.7, _sword)


## The blade: a thin leaf of ice with a clear ridge. While it comes it is still water, and it freezes from her hand to its point.
func _paints_sword(h: float) -> void:
	var at := grip()
	var full := tip(h) - at
	var long := full.length()
	if long < 3.0:
		return
	var d := full / long
	var o := d.orthogonal()
	var ice := smoothstep(0.45, 1.0, _sword)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 9:
		var v := i / 8.0
		var wide := h * 0.030 * (0.55 + 0.75 * sin(PI * minf(v * 1.25 + 0.12, 1.0))) * (1.0 - pow(v, 5.0))
		var sway := sin(v * 9.0 - _t * 0.7) * h * 0.020 * (1.0 - ice) * v
		left.append(at + d * long * v + o * (wide + sway))
		right.append(at + d * long * v - o * (wide * 0.72 - sway))
	for i in 8:
		var frozen := smoothstep(0.0, 0.2, ice * 1.2 - i / 8.0)
		_pack.poly(PackedVector2Array([left[i], left[i + 1], right[i + 1], right[i]]), _tone(WATER[1].lerp(ICE[1], frozen), 0.92))
		_pack.poly(PackedVector2Array([left[i], left[i + 1], (left[i + 1] + right[i + 1]) * 0.5, (left[i] + right[i]) * 0.5]), _tone(WATER[2].lerp(ICE[2], frozen), 0.95))
		_pack.line(left[i], left[i + 1], _tone(ICE[3], 0.95), h * 0.007)
	_pack.line(at - o * h * 0.050, at + o * h * 0.055, _tone(ICE[2], 0.95 * ice), h * 0.022)          # a little crystal for a guard
	_pack.line(at, at - d * h * 0.075, _tone(ICE[0], ice), h * 0.022)


## The path of the blade: water where it was a while ago, ice right behind the blade; its outer edge is foam and then light on ice.
func _paints_path(h: float) -> void:
	var from := 0
	for i in range(1, _path.size() + 1):
		if i == _path.size() or _path[i].cut:
			if i - from > 3:
				_paints_cut(from, i, h)
			from = i
	if not _lance.is_empty():
		_paints_lance(h)


## One stroke of it. Its rims are stroked smooth, so that steps are not seen as corners; at its old end it runs out to a point.
func _paints_cut(first: int, last: int, h: float) -> void:
	var n := last - first
	var out := PackedVector2Array()
	var inn := PackedVector2Array()
	var u := PackedFloat32Array()
	for i in n:
		var p: Dictionary = _path[first + i]
		var fresh := 1.0 - float(p.age) / TRAIL
		var along: Vector2 = p.tip - p.grip
		var v := float(i) / (n - 1)
		var broad := 0.88 * pow(clampf(fresh, 0.0, 1.0), 0.7) * smoothstep(0.0, 0.42, v)
		u.append(fresh)
		out.append(p.tip + along * 0.05)
		inn.append(p.tip + along * (0.05 - broad))
	for pass_ in 4:
		out = _stroked(out)
		inn = _stroked(inn)
	for i in n:                                                         # water is never quite still, ice has edges
		var frozen := smoothstep(0.45, 0.80, u[i])
		out[i] += (out[i] - inn[i]) * (0.05 * sin((first + i) * 0.55 + _t * 0.30) * (1.0 - frozen) + (0.035 if i % 5 == 0 else 0.0) * frozen)
	for i in range(1, n):
		var frozen := smoothstep(0.45, 0.80, u[i])
		var fade := smoothstep(0.0, 0.35, u[i])
		for k in 3:
			var from: float = [0.0, 0.26, 0.58][k]
			var to: float = [0.26, 0.58, 1.0][k]
			var tone_: Color = WATER[[2, 1, 0][k]].lerp(ICE[[2, 1, 0][k]], frozen)
			_pack.poly(PackedVector2Array([out[i - 1].lerp(inn[i - 1], from), out[i].lerp(inn[i], from), out[i].lerp(inn[i], to), out[i - 1].lerp(inn[i - 1], to)]), _tone(tone_, [0.92, 0.78, 0.40][k] * fade))
		_pack.line(out[i - 1], out[i], _tone(WATER[3], 0.98 * fade), h * (0.007 + 0.020 * u[i]) * smoothstep(0.0, 0.3, float(i) / n))
		if frozen > 0.5 and i % 5 == 0:
			_pack.line(out[i], out[i].lerp(inn[i], 0.8), _tone(ICE[3], 0.55 * fade), h * 0.006)
		elif frozen < 0.4 and i % 4 == 1:
			_pack.round(out[i] + (out[i] - inn[i]) * 0.08, h * 0.012 * u[i] + 1.5, _tone(WATER[3], 0.85 * fade))


static func _stroked(rim: PackedVector2Array) -> PackedVector2Array:
	var was := rim.duplicate()
	for i in range(1, rim.size() - 1):
		rim[i] = was[i - 1] * 0.25 + was[i] * 0.5 + was[i + 1] * 0.25
	return rim


## A thrust has no path to paint: the water shoots out along the blade, a lance with a collar that opens where it breaks through.
func _paints_lance(h: float) -> void:
	var o := _lance
	var u := float(o.age) / 13.0
	var d: Vector2 = o.way
	var side := d.orthogonal()
	var tip_: Vector2 = o.at + d * h * 0.10 * u
	var long := h * lerpf(0.62, 0.30, u * u)
	var wide := h * 0.085 * (1.0 - u) * smoothstep(-0.2, 0.15, u)
	var fade := 1.0 - smoothstep(0.5, 1.0, u)
	for k in 3:
		var w: float = wide * [1.0, 0.62, 0.28][k]
		var c: Color = [WATER[1], ICE[1], ICE[3]][k]
		_pack.poly(PackedVector2Array([tip_ + d * h * 0.10, tip_ - d * long * 0.28 + side * w, tip_ - d * long * 0.62 + side * w * 0.72, tip_ - d * long, tip_ - d * long * 0.62 - side * w * 0.72, tip_ - d * long * 0.28 - side * w]), _tone(c, [0.75, 0.85, 0.95][k] * fade))
	for ring: Array in [[0.14, 0.20], [0.34, 0.13]]:
		var at := tip_ - d * h * (float(ring[0]) + 0.10 * u)
		var r: float = h * float(ring[1]) * (0.45 + 0.75 * u)
		var last := Vector2.INF
		for i in 15:
			var a := TAU * i / 14.0
			var p := at + side * cos(a) * r + d * sin(a) * r * 0.30
			if last != Vector2.INF:
				_pack.line(last, p, _tone(WATER[3] if sin(a) > 0.0 else WATER[2], 0.85 * fade), h * 0.016 * (1.0 - u) + 1.0)
			last = p


## The sheet of water under her slide, and what is left of it behind her.
func _paints_wake(h: float) -> void:
	var n := _wake.size()
	if n < 3:
		return
	var tops := PackedVector2Array()
	var lows := PackedVector2Array()
	var fades := PackedFloat32Array()
	for i in n:
		var p: Vector2 = _wake[i].at
		var y := 0.0
		for k in range(-3, 4):                                       # the ground goes in small steps, water does not
			y += (_wake[clampi(i + k, 0, n - 1)].at as Vector2).y / 7.0
		var fade := 1.0 - float(_wake[i].age) / 26.0
		var ends := smoothstep(0.0, 3.0, float(i)) * smoothstep(0.0, 2.0, float(n - 1 - i) + 0.6)
		fades.append(fade)
		lows.append(Vector2(p.x, y + 6.0))
		tops.append(Vector2(p.x, y + 5.0 - h * 0.13 * fade * ends * (0.75 + 0.35 * sin(p.x * 0.045 + _t * 0.22))))
	for i in n - 1:
		if absf(tops[i + 1].x - tops[i].x) > h * 0.4:
			continue
		var mid_a := tops[i].lerp(lows[i], 0.45)
		var mid_b := tops[i + 1].lerp(lows[i + 1], 0.45)
		_pack.poly(PackedVector2Array([tops[i], tops[i + 1], mid_b, mid_a]), _tone(WATER[2], 0.80 * fades[i]))
		_pack.poly(PackedVector2Array([mid_a, mid_b, lows[i + 1], lows[i]]), _tone(WATER[1], 0.70 * fades[i]))
		_pack.line(tops[i], tops[i + 1], _tone(WATER[3], 0.95 * fades[i]), h * 0.014)
		if i % 2 == 0:
			_pack.round(tops[i], h * 0.012 * fades[i], _tone(WATER[3], 0.9 * fades[i]))


func _light() -> void:
	if _t % 5 == 0:
		var l := game.stage.place.light_at(hero.position + Vector2(0, -120))
		skin.light(l.key, l.rim, l.way, l.shade)


## A blow of hers begins to hit: its strokes are drawn, three steps ahead of the first that counts.
func _begins() -> void:
	if hero.st != "attack" or hero.attack == null:
		_blow = ""
		return
	var name_: String = hero.attack.name
	if name_ != _blow or hero.t < _t0:
		_blow = name_
		_t0 = -1
	if _t0 < 0 and hero.t >= hero.attack.startup - 3:
		_t0 = hero.t
		var rows: Array = STROKES.get(name_, [])
		for row: Variant in rows:
			if row is Array:
				_strokes.append({"row": row, "ice": rows.has("ice"), "age": -int(row[8]), "way": float(hero.facing), "at": hero.position, "seed": _dice.randf() * 9.0})
		if rows.has("ice"):                                        # her water is in the swing itself now (data/sounds.json)
			SndBox.play("duel_ice", hero, 0.10)
	if name_ in ["full_stop", "pencil_slam"] and _t0 >= 0 and not hero.on_floor and _t % 2 == 0:
		throws(hero.position + Vector2(_dice.randf_range(-0.2, 0.2), -0.1) * float(hero.feel.size.y), 3, true, Vector2(0, -0.03))


func _head(s: Dictionary) -> float:
	return 1.0 - pow(1.0 - clampf(float(s.age) / float(s.row[7]), 0.0, 1.0), 1.7)


func _on(s: Dictionary, u: float, r: float, h: float) -> Vector2:
	var row: Array = s.row
	var a := deg_to_rad(lerpf(float(row[0]), float(row[1]), u))
	return s.at + Vector2(s.way * (float(row[3]) + cos(a) * float(row[2]) * r), -float(row[4]) - sin(a) * float(row[2]) * r * float(row[5])) * h


func _tone(c: Color, a: float) -> Color:
	var t: Color = hero.skill._light(c).lerp(c, 0.72)
	return Color(t, a)


func _draw() -> void:
	var h := float(hero.feel.size.y)
	_paints_wake(h)
	_paints_path(h)
	for s in _strokes:
		if s.age > 0:
			_stroke(s, h)
	if _sword > 0.02 and shown:
		_paints_sword(h)
	if _ring > 0.02:
		_whirl(h)
	if _shell > 0.02:
		_shield(h)
	for b in _bits:
		var fade := 1.0 - float(b.age) / float(b.life)
		if b.ice:
			var w := Vector2.from_angle(b.turn) * float(b.size) * 1.5
			var o := w.orthogonal() * 0.42
			_pack.poly(PackedVector2Array([b.at - w, b.at + o, b.at + w, b.at - o]), _tone(ICE[2], 0.95 * minf(fade * 2.0, 1.0)))
		else:
			_pack.round(b.at, b.size * (0.5 + 0.5 * fade), _tone(WATER[2], 0.85 * minf(fade * 2.0, 1.0)))
	_pack.flush(self)


## One stroke: broad at its head and thin where it began, three depths of water, foam on its outer edge. Ice has corners instead of waves.
func _stroke(s: Dictionary, h: float) -> void:
	var row: Array = s.row
	var head: float = _head(s)
	var late: float = clampf((float(s.age) - float(row[7]) * 0.55) / float(FADES + float(row[7]) * 0.45), 0.0, 1.0)
	var tail: float = head * pow(late, 0.8)
	var fade: float = 1.0 - smoothstep(0.55, 1.0, late)
	if head - tail < 0.02:
		return
	var n := maxi(int(absf(float(row[1]) - float(row[0])) / 11.0), 6)
	var broad: float = row[6]
	var turns := 0.30 if s.ice else 0.62                              # from here on to its head it is ice already
	var rims: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for i in n + 1:
		var v := float(i) / n
		var u := lerpf(tail, head, v)
		var thick := broad * pow(sin(PI * clampf(v * 0.86 + 0.02, 0.0, 1.0)), 0.75) * (0.35 + 0.65 * v) * (1.0 - 0.45 * late)
		var frozen := smoothstep(turns - 0.12, turns + 0.12, v)
		var water := 0.030 * sin(u * 21.0 + float(s.seed) + s.age * 0.35) + 0.018 * sin(u * 37.0 - s.age * 0.5)
		var out := 1.0 + lerpf(water, 0.045 if i % 3 == 0 else -0.012, frozen) * minf(thick * 6.0, 1.0)
		for k in 4:
			rims[k].append(_on(s, u, out - thick * [0.0, 0.30, 0.66, 1.0][k] / float(row[2]) * 1.05, h))
	for i in n:
		var v := (i + 0.5) / n
		var frozen := smoothstep(turns - 0.12, turns + 0.12, v)
		for k in 3:
			var tone_: Color = WATER[[2, 1, 0][k]].lerp(ICE[[2, 1, 0][k]], frozen)
			_pack.poly(PackedVector2Array([rims[k][i], rims[k][i + 1], rims[k + 1][i + 1], rims[k + 1][i]]), _tone(tone_, [0.90, 0.82, 0.55][k] * fade))
		_pack.line(rims[0][i], rims[0][i + 1], _tone(WATER[3], 0.98 * fade), h * (0.008 + 0.022 * v))
		if frozen > 0.5 and i % 3 == 0:                                 # its edges
			_pack.line(rims[0][i], rims[3][i], _tone(ICE[3], 0.60 * fade), h * 0.006)
		elif frozen < 0.5 and i % 3 == 1:                               # foam
			var p := rims[0][i].lerp(rims[0][i] * 2.0 - rims[1][i], 0.5)
			_pack.round(p, h * (0.008 + 0.012 * absf(sin(i * 3.7 + float(s.seed)))), _tone(WATER[3], 0.85 * fade))


## Her whirl: three rings of water that go round her, behind her and before her.
func _whirl(h: float) -> void:
	for k in 3:
		var last := Vector2.INF
		for i in 27:
			var v := i / 26.0
			var a := -_t * 0.34 + k * 2.1 + v * 4.2
			var p := hero.position + Vector2(cos(a) * 0.80, -0.28 - 0.30 * k - sin(a) * 0.17) * h * Vector2(_ring, 1)
			if last != Vector2.INF:
				_pack.line(last, p, _tone(WATER[1], 0.70 * v * _ring), h * 0.075 * v)
				_pack.line(last + Vector2(0, -h * 0.022), p + Vector2(0, -h * 0.022), _tone(WATER[3], 0.85 * v * _ring), h * 0.016 * v)
			last = p


## What she guards with: a pane of ice before her palms.
func _shield(h: float) -> void:
	var at := hero.position + Vector2(hero.facing * 0.42, -0.66) * h
	var edge := PackedVector2Array()
	for i in 7:
		var a := TAU * i / 6.0 + PI / 6.0
		edge.append(at + Vector2(cos(a) * 0.15, sin(a) * 0.46) * h * (0.6 + 0.4 * _shell))
	var pane := edge.slice(0, 6)
	_pack.poly(pane, _tone(ICE[1], 0.42 * _shell))
	for i in 6:
		_pack.line(edge[i], edge[i + 1], _tone(ICE[3], 0.9 * _shell), h * 0.014)
		_pack.line(edge[i], at + Vector2(0.02, -0.05) * h, _tone(ICE[2], 0.45 * _shell), h * 0.006)
