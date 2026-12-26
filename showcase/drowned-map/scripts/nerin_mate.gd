class_name NerinMate
extends Node2D
## Nerin beside Remi. She walks the way he walked (so she never stands where one can't stand), comes nearer when he is far, and over water a bubble carries her. In a fight she throws
## her water by herself; her button calls the skill he chose. Nobody bites her. Numbers: data/nerin.json, ice and wetness: NerinFrost.
##   var nerin := NerinMate.of(game)        nerin.uses("frost_breath")        nerin.calls()  the chosen one        nerin.meter

signal used(id: String)

const FILE: String = "res://game/data/nerin.json"
const HOME: String = "res://game/art/nerin"
const TALL: float = 1.38
const RECORD: int = 900                    # steps of his way she knows
const TOO_FAR: float = 8.0                 # body heights: then she is simply there again
const HURRIES: float = 3.3                 # from here she takes two steps for one
const LIT := Color(1.13, 1.12, 1.12)       # she has to be read beside him, also at night
const BUBBLE: int = 22                     # steps without a floor until the bubble is round her
const STANDS_BACK: float = 1.7             # body heights behind him while he duels: the two who fight are seen alone
const WATER := [Color("#1b6f88"), Color("#45bccd"), Color("#c8f3f5")]
const CASTS: Dictionary = {"wave": ["wave", 17], "frost_breath": ["frost", 13], "ice_needles": ["ball", 8], "ice_step": ["frost", 9], "soft_rain": ["wave", 17], "water_coat": ["ball", 8], "ice_mirror": ["frost", 13], "frozen_river": ["frost", 13]}       # act, and the step in which it leaves her hand

static var _book: Dictionary = {}
static var _tale: TalGame = null           # whose story it is: from it she knows what she remembers already

var game: MapGame
var hero: RemiHero
var skin: PntSkin
var frost: NerinFrost
var arts: NerinArts
var facing: float = 1.0
var on_floor: bool = true
var vel: Vector2 = Vector2.ZERO
var meter: float = 60.0
var chosen: String = "wave"
var together: int = 0                      # foes that broke in her ice, for this room
var led: bool = false                      # she is the one who is played: this node only keeps her water
var _trail: Array = []                     # [place, floor under him]
var _going: bool = false
var _steps_aside: float = 0.0              # which way she makes room for him
var _air: int = 0
var _t: int = 0
var _wait: int = 60                        # until the next ball
var _casts: String = ""
var _left: int = 0
var _asked: int = 0                        # steps in which she still remembers that he called
var _balls: Array[Dictionary] = []         # {at, v, age, foe}
var _waves: Array[Dictionary] = []         # {at, way, age, y, done}
var _breath: Dictionary = {}               # {age, way, done}
var _drops: Array[Dictionary] = []         # what trails behind a ball, and the mist
var _pack := ActBatch.new()
var _over := Node2D.new()
var _dice := RandomNumberGenerator.new()
var _bubble: float = 0.0
var _hand: Vector2 = Vector2.ZERO
var _floats: Vector2 = Vector2.INF         # where her water is


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _book


static func of(g: MapGame) -> NerinMate:
	return dressed(NerinMate.new(), g, "nerin", HOME, TALL)


## n comes along in this figure.
static func dressed(n: NerinMate, g: MapGame, name_: String, home: String, tall: float) -> NerinMate:
	n.name = name_
	n.game = g
	n.hero = g.stage.remi
	_tale = g.tale
	n.z_index = -1
	n.process_physics_priority = 3
	n._dice.seed = 41
	g.view.world.add_child(n)
	n.frost = NerinFrost.new()
	n.frost.hero = n.hero
	n.frost.numbers = book().duplicate(true)
	n._remembers()
	n.frost.broke.connect(func(f: CmbFoe) -> void:
		n.together += 1
		if g.stage != null and g.stage.signs != null and g.stage.signs.numbers != null:
			g.stage.signs.numbers.say(g.tale.book.t("map_ui.ice"), f.middle() - Vector2(0, 130), 2, Vector2.ZERO, "gift"))
	g.view.world.add_child(n.frost)
	n.arts = NerinArts.new()
	n.arts.mate = n
	n.arts.z_index = 7
	g.view.world.add_child(n.arts)
	n._over.z_index = 10
	n._over.top_level = true
	n._over.draw.connect(n._paint)
	n.add_child(n._over)
	n.meter = float(g.tale.now.get("nerin_meter", book().meter.starts))
	n.chosen = str(g.tale.now.get("nerin_skill", "wave"))
	n.comes()
	PntSkin.wear(n, home, MapStage.TALL * tall)
	MapStage.plain(n.skin)
	n.hero.connected_hit.connect(n._hit)
	return n


## Beside him at once, on the side he came from, if there is ground.
func comes() -> void:
	_trail.clear()
	_going = false
	on_floor = true
	for back: float in [1.35, 0.9, 0.5, 0.0]:
		var at := game.stage.stands(clampf(hero.position.x - hero.facing * back * MapStage.TALL, 90.0, game.stage.wide() - 90.0))
		if absf(at.y - hero.position.y) < 70.0 and not game.stage.is_wet(at.x):
			position = at
			break
		position = hero.position
	facing = float(hero.facing)


# --- what PntSkin asks -----------------------------------------------------------------------------------------------------------------------------

func set_skin(s: PntSkin) -> void:
	skin = s
	s.watches = true
	s.fears = false
	s.modulate = LIT
	add_child(s)


func state() -> Dictionary:
	var s := {"clip": "idle", "phase": "loop", "t": 0.0, "facing": facing, "state": "stand", "attack": "", "vel": vel}
	if _air > 2:
		s.merge({"clip": "jump" if vel.y < -2.0 else "fall" if vel.y > 2.0 else "apex", "state": "air"}, true)
	elif absf(vel.x) > 0.6:
		s.clip = "run" if absf(vel.x) > 5.4 else "walk"
		if skin != null:
			s.t = fposmod(position.x * facing / float(skin.strides[s.clip]), 1.0)
	return s


# --- her way ---------------------------------------------------------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(hero) or game.stage == null:
		return
	if led:
		_is_led()
		return
	if ActStep.running():
		_t += 1
		_records()
		var tall := float(hero.feel.size.y)
		var runs := absf(vel.x) > 3.0 and _casts == "" or _air > 2          # then it flies behind her shoulder, else over her hand
		var to := position + Vector2(-facing * 0.46, -1.20) * tall if runs else _hand + Vector2(facing * 0.02, -0.155) * tall
		_floats = to if _floats == Vector2.INF or _floats.distance_to(to) > 2.0 * tall else _floats.lerp(to, 0.16 if runs else 0.42) + (vel * 0.86 if runs else Vector2.ZERO)
		if _t % 40 == 0 and not game.is_quiet() and not game.is_fighting():
			for id in _remembers():
				game.whisper.says("nerin", "glad", game.tale.book.t("map_ui.nerin_new", {"what": game.tale.book.t("nerin." + id)}))
		_walks()
		_fights()
		_moves_water()
	if skin != null:
		_light_her()
		skin.show_state(state())
		_hand = _hand_at()
	_over.queue_redraw()


## She stands where the hero stands, for she is the hero.
func _is_led() -> void:
	position = hero.position
	facing = float(hero.facing)
	vel = hero.vel
	on_floor = hero.on_floor
	_air = 0
	_bubble = 0.0
	if ActStep.running():
		_t += 1
		_hand = game.form.hand()
		var tall := float(hero.feel.size.y)
		var to := position + Vector2(-facing * 0.46, -1.20) * tall
		_floats = to if _floats == Vector2.INF or _floats.distance_to(to) > 2.0 * tall else _floats.lerp(to, 0.16) + vel * 0.80
		if nearest() != null:
			meter = minf(meter + float(book().meter.fills), float(book().meter.most))
		_casts = ""
		_moves_water()
	_over.queue_redraw()


func _records() -> void:
	var p := hero.position
	if hero.st == "dead":
		return
	if p.distance_to(position) > TOO_FAR * MapStage.TALL:
		splash(position + Vector2(0, -110), 8)
		comes()
		splash(position + Vector2(0, -110), 8)
		return
	if _trail.is_empty() or (_trail[-1][0] as Vector2).distance_to(p) > 2.0:
		_trail.append([p, hero.on_floor])
		if _trail.size() > RECORD:
			_trail = _trail.slice(200)
	if _t % 6 == 0 and hero.on_floor and _trail.size() > 40:        # he came back to where he was before: she need not walk the round
		for j in range(0, _trail.size() - 30, 3):
			if _trail[j][1] and (_trail[j][0] as Vector2).distance_to(p) < 34.0:
				_trail.resize(j + 1)
				break


func _walks() -> void:
	var near: Array = book().near
	var h := float(hero.feel.size.y)
	var far := position.distance_to(hero.position) / h
	if _casts != "" and on_floor:
		_going = false
	elif far > float(near[1]):
		_going = true
	elif far < float(near[0]) and on_floor:
		_going = false
	var before := position
	var duels := _duelist() if on_floor and hero.on_floor and _casts == "" else null
	if duels != null and _steps_back(duels, h):
		_going = false
	elif (_going or not on_floor) and not _trail.is_empty():
		for k in (2 if far > HURRIES else 1):
			if _trail.is_empty():
				break
			var next: Array = _trail.pop_front()
			position = next[0]
			on_floor = next[1]
	elif _trail.is_empty() and not on_floor:                       # he hangs in the air, and so does she
		on_floor = hero.on_floor
	if on_floor and not _going and duels == null:
		_makes_room(h)
	vel = position - before
	if vel.length() > h * 0.5:                                     # a short cut through his round: no picture runs that fast
		vel = Vector2.ZERO
	_air = 0 if on_floor else _air + 1
	_bubble = move_toward(_bubble, 1.0 if _air > BUBBLE else 0.0, 0.08)
	if absf(vel.x) > 0.6:
		facing = signf(vel.x)
	elif _casts == "":
		var f := nearest()
		facing = signf((f.position.x if f != null else hero.position.x + hero.facing * 0.1) - position.x) if f != null or far > 0.3 else float(hero.facing)
		if facing == 0.0:
			facing = 1.0


## Somebody who duels with him, near.
func _duelist() -> CmbFoe:
	for f: CmbFoe in CmbFoe.all:
		if f.duel != null and f.st != "dead" and not f.duel.stop and f.position.distance_to(hero.position) < 6.0 * float(hero.feel.size.y):
			return f
	return null


## While they duel she waits behind him, as far as the ground goes. False: no way there, she goes on as before.
func _steps_back(from: CmbFoe, h: float) -> bool:
	var want := hero.position.x - signf(from.position.x - hero.position.x) * STANDS_BACK * h
	var off := want - position.x
	if absf(off) < 6.0:
		_trail.clear()
		return true
	var next := position.x + clampf(off, -4.5, 4.5)
	if not _has_floor(next):
		return false
	var y := game.stage.stands_from(next, position.y - 40.0)
	position = Vector2(next, y if absf(y - position.y) < 40.0 else position.y)
	_trail.clear()
	_trail.append([hero.position, true])
	return true


## She came down where he stands: a few steps aside, behind him first, as long as there is ground. On a narrow plank they stand close.
func _makes_room(h: float) -> void:
	var off := position.x - hero.position.x
	if absf(off) > 0.62 * h or absf(position.y - hero.position.y) > 0.5 * h or not hero.on_floor or _casts != "":
		_steps_aside = 0.0
		return
	if _steps_aside == 0.0:
		_steps_aside = signf(off) if absf(off) > 0.15 * h else -float(hero.facing)
		if not _has_floor(position.x + _steps_aside * 0.5 * h):
			_steps_aside = -_steps_aside
	var next := position.x + _steps_aside * 3.4
	if _has_floor(next + _steps_aside * 26.0):
		var y := game.stage.stands_from(next, position.y - 40.0)
		position = Vector2(next, y if absf(y - position.y) < 40.0 else position.y)          # with half a foot over an edge she keeps her height
		_trail.clear()                                             # from here on she follows him anew
		_trail.append([hero.position, true])


func _has_floor(x: float) -> bool:
	return x > 80.0 and x < game.stage.wide() - 80.0 and absf(game.stage.stands_from(x, position.y - 40.0) - position.y) < 40.0 and not game.stage.is_wet(x) and not game.play.way.is_barred(position.x, x)


func nearest(far: float = -1.0) -> CmbFoe:
	var best: CmbFoe = null
	var most := (float(book().sees) if far < 0.0 else far) * float(hero.feel.size.y)
	for f: CmbFoe in CmbFoe.all:
		if f.st != "dead" and not frost.is_ice(f) and f.hurt.on and f.position.distance_to(position) < most:
			most = f.position.distance_to(position)
			best = f
	return best


# --- what she does ---------------------------------------------------------------------------------------------------------------------------------

static func row(id: String) -> Dictionary:
	return book().skills.get(id, {})


static func can(id: String) -> bool:
	return row(id).get("ready", false) and (not row(id).has("from") or _tale != null and is_instance_valid(_tale) and TalAsk.yes(row(id).from, _tale))


func _hit(_name: String, results: Variant) -> void:
	meter = minf(meter + float(book().meter.hit) * (results.size() if results is Array else 1), float(book().meter.most))


## He wants the skill he chose: now, or as soon as she stands and her hands are free. False: her water is not cold enough for it.
func calls() -> bool:
	if led:                                        # her own hands: it comes at once
		if not can(chosen) or meter < float(row(chosen).cost):
			SndBox.play("duel_no_mana", self, 0.0)
			return false
		meter -= float(row(chosen).cost)
		_lets_go(chosen)
		used.emit(chosen)
		return true
	if not can(chosen) or meter < float(row(chosen).cost):
		SndBox.play("duel_no_mana", self, 0.0)
		return false
	if not uses(chosen):
		_asked = 45
	return true


## What she knows by now; cold hands make her ice last. -> what is new since the last time
func _remembers() -> Array[String]:
	var out: Array[String] = []
	var known: Array = game.tale.now.get_or_add("nerin_knows", [])
	for id: String in book().skills:
		if can(id) and not id in known:
			known.append(id)
			if row(id).has("from"):
				out.append(id)
	if can("cold_hands"):
		for word: String in ["wet", "dry", "leader"]:
			frost.numbers.ice[word] = roundi(float(book().ice[word]) * float(book().arts.cold_hands))
	return out


func uses(id: String) -> bool:
	if not can(id) or not CASTS.has(id) or not _casts in ["", "ball"] or not on_floor or game.is_quiet():
		return false
	if meter < float(row(id).cost):
		SndBox.play("duel_no_mana", self, 0.0)
		return false
	meter -= float(row(id).cost)
	var f := nearest()
	if f != null:
		facing = signf(f.position.x - position.x) if f.position.x != position.x else facing
	_casts = id
	_left = 0
	skin.play(CASTS[id][0])
	used.emit(id)
	return true


func _fights() -> void:
	var b := book()
	var foe := nearest()
	if foe != null:
		meter = minf(meter + float(b.meter.fills), float(b.meter.most))
	_wait -= 1
	_asked = maxi(_asked - 1, 0)
	if _asked > 0 and uses(chosen):
		_asked = 0
		return
	if _casts != "":
		_left += 1
		var at := int(CASTS[_casts][1]) if CASTS.has(_casts) else 8
		if _left == at:
			_lets_go(_casts)
		elif _left > at + (34 if _casts == "frost_breath" else 16):
			_casts = ""
		return
	if foe == null or not on_floor or _going or game.is_quiet():
		return
	if meter >= float(b.meter.most) and _around(3.0) >= int(b.alone) and chosen != "ice_step" and uses(chosen):
		return
	if _wait <= 0:
		_wait = int(b.ball.every) + _dice.randi_range(-12, 16)
		_casts = "ball"
		_left = 0
		skin.play("ball")


func _around(far: float) -> int:
	return CmbFoe.all.filter(func(f: CmbFoe) -> bool: return f.st != "dead" and f.position.distance_to(position) < far * MapStage.TALL).size()


func _lets_go(id: String) -> void:
	var h := float(hero.feel.size.y)
	match id:
		"ball":
			var foe := nearest()
			var from := _hand + Vector2(facing * 0.10, -0.04) * h
			var to := foe.middle() if foe != null else from + Vector2(facing * 300.0, 0)
			_balls.append({"at": from, "v": from.direction_to(to) * float(book().ball.fast) * h, "age": 0, "foe": foe})
			SndBox.play("duel_water", self, 0.08)
		"wave":
			_waves.append({"at": Vector2(position.x + facing * 0.2 * h, position.y), "way": facing, "age": 0, "y": position.y, "done": {}})
			SndBox.play("duel_wave", self, 0.05)
		"frost_breath":
			_breath = {"age": 0, "way": facing, "done": {}}
			SndBox.play("duel_frost", self, 0.04)
		_: arts.begins(id)


func _blow(name_: String, damage: float, way: float, more: Dictionary = {}) -> Dictionary:
	var h := float(hero.feel.size.y)
	var hit := {"name": name_, "damage": int(damage), "knock": way * 0.2 * h / 60.0, "lifts": 0.0, "pop": 0.0, "stun": 12, "freeze": 0, "weight": ActWeight.LIGHT, "cost": 0.0, "from": hero, "dir": int(way), "kind": "blow", "soft": true}
	hit.merge(more, true)
	return hit


func _moves_water() -> void:
	var h := float(hero.feel.size.y)
	var b := book()
	for o in _balls:
		o.age += 1
		if is_instance_valid(o.foe) and o.foe.st != "dead":
			o.v = (o.v as Vector2).lerp((o.at as Vector2).direction_to(o.foe.middle()) * float(b.ball.fast) * h, 0.12)
		o.at += o.v
		if o.age % 3 == 0:
			_drop(o.at, -(o.v as Vector2) * 0.12, 0.022)
		for f: CmbFoe in CmbFoe.all:
			if f.st != "dead" and f.hurt.on and Rect2(f.box()).grow(0.07 * h).has_point(o.at):
				ActBox.strike(ActBox.HERO, Rect2i(int(o.at.x - 6), int(o.at.y - 6), 12, 12).merge(f.box()), _blow("nerin_ball", b.ball.damage, signf(o.v.x)), {})
				frost.wets(f, int(b.ball.wets))
				frost.splash(o.at, 10, false)
				SndBox.play("duel_splash", self, 0.10)
				o.age = 999
				break
	_balls = _balls.filter(func(o: Dictionary) -> bool: return o.age < 90)
	for o in _waves:
		o.age += 1
		o.at.x += float(o.way) * float(b.wave.fast) * h * (1.0 - smoothstep(float(b.wave.long) - 24.0, float(b.wave.long), o.age))
		var strong := 1.0 - smoothstep(float(b.wave.long) - 16.0, float(b.wave.long), o.age)
		if strong > 0.2:
			var r := Rect2i(int(o.at.x - (0.9 if o.way > 0 else 0.3) * h), int(o.y - 1.1 * h), int(1.2 * h), int(1.25 * h))
			for f: CmbFoe in CmbFoe.all:
				if f.st != "dead" and Rect2i(f.box()).intersects(r):
					frost.wets(f, int(b.wave.wets))
			ActBox.strike(ActBox.HERO, r, _blow("nerin_wave", b.wave.damage, o.way, {"knock": o.way * float(b.wave.knock) * h / 60.0, "lifts": 0.30 * h, "pop": 0.25 * h, "stun": 30, "weight": ActWeight.MID, "soft": false, "cost": 0.4}), o.done)
			if o.age % 3 == 0:
				_drop(Vector2(o.at.x, RemiSkill.floor_under(Vector2(o.at.x, o.y)) - float(b.wave.high) * 0.8 * h), Vector2(o.way * 0.05, -0.03) * h * 0.4, 0.024)
	_waves = _waves.filter(func(o: Dictionary) -> bool: return o.age < int(b.wave.long))
	if not _breath.is_empty():
		_breathes(h)
	for d in _drops:
		d.age += 1
		d.at += d.v
		d.v.y += 0.0011 * h if not d.mist else 0.0
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.age < d.life)


func _breathes(h: float) -> void:
	var b := book()
	_breath.age += 1
	var way: float = _breath.way
	var out := minf(_breath.age / 22.0, 1.0) * float(b.frost.far)
	if _breath.age < int(b.frost.steps) - 8:
		for i in 3:
			var a := _dice.randf_range(-0.12, 0.24)
			_drops.append({"at": _hand + Vector2(way * 0.08 * h, 0), "v": Vector2(way, 0).rotated(a * way) * h * _dice.randf_range(0.10, 0.19), "age": 0, "life": _dice.randi_range(20, 30), "size": h * _dice.randf_range(0.05, 0.13), "mist": true})
	for f: CmbFoe in CmbFoe.all.duplicate():
		var far := (f.position.x - position.x) * way / h
		if f.st == "dead" or _breath.done.has(f) or not f.hurt.on or far < -0.1 or far > out or absf(f.middle().y - (position.y - 0.45 * h)) > 1.1 * h:
			continue
		_breath.done[f] = true
		ActBox.strike(ActBox.HERO, f.box(), _blow("nerin_frost", b.frost.damage, way), {})
		if is_instance_valid(f):
			frost.freezes(f)
	if _breath.age >= int(b.frost.steps):
		_breath = {}


func _drop(at: Vector2, v: Vector2, size: float) -> void:
	if _drops.size() < 90:
		_drops.append({"at": at, "v": v + Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.4, 0.4)), "age": 0, "life": 22, "size": size * float(hero.feel.size.y), "mist": false})


func splash(at: Vector2, many: int) -> void:
	frost.splash(at, many, false)


# --- pictures --------------------------------------------------------------------------------------------------------------------------------------

func _light_her() -> void:
	if _t % 5 == 0:
		var l := game.stage.place.light_at(position + Vector2(0, -120))
		skin.light(l.key, l.rim, l.way, l.shade)


func _hand_at() -> Vector2:
	var solve := skin.body.solve
	var p: Vector3 = solve.spot[skin.fig.id["fingers_r"]]
	return position + PntSolve.seen(p) * skin.tall * Vector2(skin.body.facing, 1)


func _tone(c: Color) -> Color:
	return hero.skill._light(c).lerp(c, 0.45)                       # her water has a little light of its own


func _paint() -> void:
	if skin == null or not is_instance_valid(hero) or not visible and not led:
		return
	var h := float(hero.feel.size.y)
	var full := meter / float(book().meter.most)
	if _floats != Vector2.INF and (_casts != "ball" or _left < 13):       # before her first step there is no water yet
		var gathers := 1.25 if _casts == "wave" else 1.0
		_ball(_floats + Vector2(0, 0.012 * sin(_t * 0.07)) * h, h * (0.070 + 0.030 * full) * gathers * (smoothstep(0.0, 30.0, float(int(book().ball.every) - _wait)) if _wait > 0 else 1.0), full)
	for o in _balls:
		_ball(o.at, h * 0.075, 0.3)
	for o in _waves:
		var n := book().wave as Dictionary
		var fade := smoothstep(0.0, 7.0, o.age) * (1.0 - smoothstep(float(n.long) - 18.0, float(n.long), o.age))
		WaterSwell.paint(_pack, {"at": o.at, "way": o.way, "tall": h, "high": float(n.high) * smoothstep(0.0, 12.0, o.age), "long": 2.7, "deep": 0.7, "age": o.age, "y": o.y, "tone": _tone, "many": 26, "colour": Color(0.40, 0.76, 0.84)}, 1.0, fade, 0.6)
	for d in _drops:
		var u: float = float(d.age) / d.life
		if d.mist:
			var r: float = d.size * (0.6 + 1.6 * u)
			var c := _tone(Color(0.86, 0.96, 1.0, 0.34 * minf(u * 5.0, 1.0) * (1.0 - u)))
			_pack.round(d.at, r, c)
			for k in 3:                                             # a small star of ice in every breath of it
				var w := Vector2.from_angle(PI * k / 3.0 + float(d.size)) * r * 0.55
				_pack.line(d.at - w, d.at + w, _tone(Color(1, 1, 1, 0.75 * (1.0 - u))), 2.2)
		else:
			_pack.round(d.at, d.size * (1.0 - 0.6 * u), _tone(Color(0.66, 0.90, 0.95, 0.85 * (1.0 - u))))
	if _bubble > 0.0:
		_draws_bubble(h)
	_pack.flush(_over)


## A ball of water: it never keeps quite still. The colder it is the more edges it has, and full it is a crystal.
func _ball(at: Vector2, r: float, cold: float) -> void:
	if r < 2.0:
		return
	var ice := smoothstep(0.86, 1.0, cold)
	for part: Array in [[1.0, WATER[0], 0.70, Vector2.ZERO], [0.86, WATER[1], 0.86, Vector2(-0.04, -0.05)], [0.52, WATER[2], 0.62, Vector2(-0.20, -0.24)]]:
		var edge := PackedVector2Array()
		for i in 18:
			var a := TAU * i / 18.0
			var wobble := 1.0 + (0.055 * sin(a * 3.0 + _t * 0.11) + 0.035 * sin(a * 2.0 - _t * 0.07)) * (1.0 - ice)
			var facet := 1.0 / maxf(cos(fposmod(a + 0.3, TAU / 6.0) - TAU / 12.0), 0.5) * 0.93
			edge.append(at + (part[3] as Vector2) * r + Vector2.from_angle(a) * r * float(part[0]) * lerpf(wobble, facet, ice))
		_pack.poly(edge, _tone(Color(part[1], part[2])))
	_pack.round(at + Vector2(-0.34, -0.40) * r, r * 0.15, Color(1, 1, 1, 0.95))
	_pack.line(at + Vector2(0.55, 0.30) * r, at + Vector2(0.25, 0.62) * r, Color(1, 1, 1, 0.55), r * 0.09)
	if ice > 0.0:
		for k in 3:
			var w := Vector2.from_angle(PI * k / 3.0 + 0.3) * r * 0.62
			_pack.line(at - w, at + w, Color(1, 1, 1, 0.8 * ice), r * 0.07)
	for k in 3:                                                      # drops that go round it
		var a := _t * 0.045 + TAU * k / 3.0
		var q := at + Vector2(cos(a) * 1.55, sin(a) * 0.55 + 0.15 * sin(a * 2.0)) * r
		_pack.round(q, r * (0.13 + 0.04 * sin(a)), _tone(Color(WATER[2], 0.9)))


func _draws_bubble(h: float) -> void:
	var mid := position + Vector2(0, -0.58 * h)
	var r := 0.80 * h * _bubble
	var last := Vector2.INF
	for i in 33:
		var a := TAU * i / 32.0
		var p := mid + Vector2.from_angle(a) * r * (1.0 + 0.02 * sin(a * 3.0 + _t * 0.12))
		if last != Vector2.INF:
			_pack.line(last, p, _tone(Color(0.80, 0.95, 0.98, (0.45 + 0.4 * absf(sin(a * 0.5 + 0.6))) * _bubble)), 5.0)
		last = p
	_pack.round(mid, r, _tone(Color(0.62, 0.88, 0.94, 0.13 * _bubble)))
	_pack.line(mid + Vector2(-0.62, -0.50) * r, mid + Vector2(-0.38, -0.74) * r, Color(1, 1, 1, 0.75 * _bubble), 9.0)
