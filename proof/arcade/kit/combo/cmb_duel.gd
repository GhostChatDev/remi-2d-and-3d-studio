class_name CmbDuel
extends RefCounted
## How ONE foe thinks that can duel: it strikes in rows with a rhythm, wards off strokes and answers them at once, warns of a thrust, a sweep and a grab,
## and falls by its balance, not by its health. Every number stands in a duel file ("duelists"), in body heights and steps.
##   CmbDuel.learn("res://data/duel.json")                     once; CmbScene.make(world, map, {"duel": "res://data/duel.json"}) does it too
##   var foe := scene.duelist("toll_keeper", Vector2(1800, 900))        or CmbDuel.give(foe, "toll_keeper") for a CmbFoe of your own, once it has its size
##   foe.duel.danger ("thrust", "sweep", "grab" or "")   foe.duel.balance.part()   foe.duel.lamps   foe.duel.coming()
## Signals are on the foe: danger_shown, warded, repelled_by_hero, opened, lamp_out. Without a duel file no foe duels and nothing changes.
##
## For the picture, state() of the foe says in "warn", "attack" and "recover":  blow (its name), side ("high", "middle", "low"), phase and t of THIS blow,
##   danger, bright (0 to 1 while it wards: its answer comes), springs (1 to 0 after a repel: weapon and body fly back), flung (true: the weapon arm hangs wide)

signal taught                          # a teacher has heard `teaches` repels in a row and stops; again() goes on

const NUMBERS: Dictionary = {
	"lamps": 1, "keeps": 1.0, "waits_at": 1.55, "rest": [44, 84], "wards": [2, 3], "ward_steps": 13, "lets": 3, "kneels": 120, "up_with": 0.5, "flung": 26, "pinned": 54, "step": 0.40, "teaches": 3, "room": 0.95, "gives": 0.03, "rises": 16, "yields": false, "bows": false,
	"takes": {"repel": [0, 12, 16, 22, 26], "ward": 0.22, "hit": 0.5, "thrust": 40, "sweep": 34, "grab": 26},
	"balance": {"most": 160, "back": 14, "waits": 50, "low": 0.15},
}
const TURNS_UNTIL: int = 9             # steps before the contact it still turns to him; then the blow stands
const STEPS_IN: int = 7                # steps before the contact in which it comes to him

static var book: Dictionary = {}

var foe: CmbFoe
var name: String = ""
var n: Dictionary = {}
var balance: CmbBalance
var lamps: int = 1
var part: int = 0                      # how many of its lamps are out: each one brings other rows
var row := CmbRow.new()                # the blows that run
var danger: String = ""
var springs: int = 0
var flung: bool = false
var stop: bool = false                 # it only stands there: talk, a teacher who has seen enough
var rung: int = 0                      # repels in a row, over the pauses between its rows too; one blow that lands or is blocked ends it
var strokes: int = 0                   # warded off in a row
var bright: bool = false
var _ward_left: int = 0
var _until: int = 2
var _lets: int = 0                     # hits taken since it stands open
var _last: Array[String] = []
var _warned: bool = false              # the last row held a thrust, a sweep or a grab
var _near: bool = false                # he was in reach when the grab began
var _dice := RandomNumberGenerator.new()


## The whole file, or what is wrong with it told as an error. The balance of small foes and the guard of the hero stand in it too.
static func learn(path: String) -> Dictionary:
	var read := CmbReader.file(path)
	if read.broken != "":
		push_error("CmbDuel: " + read.broken)
	book = read.data
	return book


static func forget() -> void:
	book = {}


static func knows(which: String) -> bool:
	return (book.get("duelists", {}) as Dictionary).has(which)


## Is a duel going on into which nobody else should strike?
static func busy(but: CmbFoe) -> bool:
	return CmbFoe.all.any(func(f: CmbFoe) -> bool: return f != but and f.duel != null and f.st in ["warn", "attack"])


static func body_of(which: String) -> Dictionary:
	return (book.get("duelists", {}).get(which, {}) as Dictionary).get("body", {})


static func give(to: CmbFoe, which: String, of_seed: int = 5) -> CmbDuel:
	if not knows(which):
		push_error("CmbDuel: there is no duelist \"%s\", only %s" % [which, ", ".join((book.get("duelists", {}) as Dictionary).keys())])
		return null
	var d := CmbDuel.new()
	d.foe = to
	d.name = which
	d.n = NUMBERS.duplicate(true)
	var own: Dictionary = book.duelists[which]
	for word: String in own:
		if d.n.get(word) is Dictionary:
			(d.n[word] as Dictionary).merge(own[word], true)
		else:
			d.n[word] = own[word]
	d.balance = CmbBalance.make(d.n.balance)
	d.lamps = int(d.n.lamps)
	d._dice.seed = of_seed
	d._until = d._between("wards")
	to.duel = d
	to.data.touch = false
	return d


# --- what it does by itself ------------------------------------------------------------------------------------------------------------------------

## One step. False: the kit does this one (sleep, stun, fly, dead).
func thinks() -> bool:
	springs = maxi(springs - 1, 0)
	_ward_left = maxi(_ward_left - 1, 0)
	if _ward_left == 0 and foe.st != "ward":
		strokes = 0
	balance.step(float(foe.hp) / int(foe.data.hp), 1.0 if foe.st in ["move", "ward", "sleep"] else 0.4)
	match foe.st:
		"move": _goes()
		"warn", "attack": _strikes()
		"recover": _stands_open()
		"ward": _wards()
		"dizzy":
			if foe.t >= foe.stun_len:
				balance.mend(float(n.up_with))
				foe.rest_left = 20
				foe.go("move")
				return true
			return false
		"rise":
			_throws_back()
			return false
		_: return false
	return true


## He stands up as another, and who is too near has to give way: the second part begins with room between them.
func _throws_back() -> void:
	var he := foe.target()
	if foe.rise_steps > CmbFoe.RISE_STEPS and foe.t > foe.rise_steps * 0.45 and he is ActBody and he.on_floor and far() < 1.35:
		(he as ActBody).pushed(Vector2i(roundi(signf(he.position.x - foe.position.x) * 0.022 * foe.hero_px), 0))


func _between(word: String) -> int:
	return _dice.randi_range(int(n[word][0]), int(n[word][1]))


func far() -> float:
	return absf(foe.target_feet().x - foe.position.x) / foe.hero_px


func _goes() -> void:
	var he := foe.target()
	var ready: bool = he != null and not stop and foe.rest_left <= 0 and he.get("st") not in ["fallen", "final_stroke", "beetle"]
	foe.face_target()
	var want := float(n.keeps) if ready else float(n.waits_at)
	var way := far() - want
	var speed: float = foe.data.speed * (2.0 if far() > 3.0 else 1.0)
	var wish := clampf(way * 5.0, -0.7, 1.0) * speed * foe.facing if he != null and not stop and absf(way) > 0.06 else 0.0
	foe.vel.x = move_toward(foe.vel.x, wish, float(foe.data.speed) * 0.16)
	_keeps_ground()
	foe.fall_and_move()
	if ready and foe.on_floor and foe.on_picture() and _may() and absf(foe.target_feet().y - foe.position.y) < 1.4 * foe.hero_px:
		var next := CmbRow.choose(_rows("rows"), n.blows, far(), _last, _warned, _dice)
		if not next.is_empty():
			begin(next)


## Among others it waits for its turn as they do.
func _may() -> bool:
	return CmbCrowd.current == null or foe.turn or not CmbFoe.all.any(func(f: CmbFoe) -> bool: return f != foe and f.st != "dead")


## Blades need room: who comes nearer than `room` makes it give way, never faster than `gives` body heights a step. It never steps off its ground.
func _keeps_ground() -> void:
	if foe.target() != null and foe.on_floor and far() < float(n.room):
		var off := -signf(foe.target_feet().x - foe.position.x)
		var give := minf(float(n.room) - far(), float(n.gives)) * foe.hero_px
		foe.vel.x = off * maxf(foe.vel.x * off, give)
		var he := foe.target()
		if (foe.wall_near(int(off), 2) or not foe.ground_ahead(int(off), foe.px(3))) and he is ActBody and he.on_floor and he.st != "roll":        # its back is at a wall or an edge: he gives way
			(he as ActBody).pushed(Vector2i(roundi(-off * give), 0))
		elif foe.st == "ward" and he is ActBody and he.on_floor:        # wood on wood throws both apart
			(he as ActBody).pushed(Vector2i(roundi(-off * give), 0))
	var to := signi(roundi(signf(foe.vel.x)))
	if to != 0 and (foe.wall_near(to, 2) or not foe.ground_ahead(to, foe.px(3))):
		foe.vel.x = 0.0


## Rows of the lamp that burns now.
func _rows(word: String) -> Array:
	return CmbRow.of_part(n.get(word, []), part)


func begin(r: Dictionary) -> void:
	row.starts(r, n.blows, CmbGuard.by_way("pace"))
	flung = false
	bright = false
	_lets = 0
	strokes = 0
	_until = _between("wards")
	_warned = CmbRow.warns(r, n.blows)
	_last.append(r.id)
	if _last.size() > 2:
		_last.pop_front()
	var first := row.blows[0]
	foe.pattern = {"type": "duel", "warn": first.at, "recover": int(r.get("open", 44)), "clip": first.get("clip", "hook"), "active": 6}
	foe.mem = {"done": {}, "at": foe.position, "goal": foe.target_feet()}
	foe.face_target()
	foe.go("warn")
	foe.warned.emit("duel")
	_shows(first, first.at)


## What everybody can see and hear of the blow that comes.
func _shows(b: Dictionary, steps: int) -> void:
	danger = b.get("answer", "")
	_near = far() < 1.8
	foe.tell("warn", {"type": "duel", "blow": b.id, "side": b.side, "danger": danger, "startup": steps, "i": b.i})
	if danger != "":
		foe.danger_shown.emit(foe, danger, steps)


## The blow that comes, for bots, a picture, a teacher: see CmbRow.coming(). Empty: none.
func coming() -> Dictionary:
	return row.coming() if foe.st in ["warn", "attack"] else {}


func _strikes() -> void:
	row.s += 1
	if foe.st == "warn" and not foe.on_picture():        # never from nowhere
		foe.rest_left = 20
		foe.go("move")
		return
	var b := row.now()
	if b.is_empty() or stop:
		return _opens()
	var before := int(b.at) - row.s
	if foe.st == "warn" and before <= 0:
		foe.go("attack")
		foe.attacked.emit("duel")
	if before > TURNS_UNTIL and foe.target() != null:
		foe.face_target()
	_comes(b, before)
	if before == 0:
		foe.tell("swing", {"type": "duel", "blow": b.id, "side": b.side, "danger": b.get("answer", ""), "weight": ActWeight.of(b.get("weight", "mid"))})
	if before <= 0:
		_hits(b)
		if foe.st == "attack" and row.s == int(b.at) + int(b.get("active", 4)) - 1:
			_after(b)


## In the last steps it comes to him, as far as the blow may; it stops where the blow reaches him.
func _comes(b: Dictionary, before: int) -> void:
	foe.vel.x = move_toward(foe.vel.x, 0.0, 0.004 * foe.hero_px)
	if before > 0 and before <= STEPS_IN:
		var room := (foe.target_feet().x - foe.position.x) * foe.facing / foe.hero_px - float(b.box[2]) * 0.72
		var most := float(b.get("comes", n.step)) / STEPS_IN
		foe.vel.x = foe.facing * clampf(room / before, -0.4 * most, most) * foe.hero_px
	_keeps_ground()
	foe.fall_and_move()


func _hits(b: Dictionary) -> void:
	var w := ActWeight.of(b.get("weight", "mid"))
	var what: String = b.get("answer", "")
	var r := ActAttack.turned(CmbAttack.box_of([b.box[0], b.box[2]], [b.box[1], b.box[3]], foe.hero_px), foe.position, foe.facing)
	var got := ActBox.strike(foe.hurt.team, r, {"name": b.id, "damage": int(b.damage), "dir": foe.facing, "kind": "blow", "from": foe, "weight": w, "freeze": ActWeight.freeze(w), "danger": what,
		"side": b.side, "last": b.last, "pierces_guard": what in ["sweep", "grab"], "spares": n.get("teacher", false)}, b.done)
	if not got.is_empty():
		b["landed"] = got[0].result
		rung = rung if got[0].result == "repel" else 0


## This blow is over: the next one is announced, or a grab that caught nobody makes it stumble.
func _after(b: Dictionary) -> void:
	if b.get("answer", "") == "grab" and not b.has("landed") and _near:
		was_answered("grab")
		return
	if b.i + 1 < row.blows.size():
		var next := row.blows[b.i + 1]
		foe.pattern.clip = next.get("clip", "hook")
		_shows(next, int(next.at) - row.s)


func _opens() -> void:
	danger = ""
	foe.rest_left = 0
	_lets = 0
	foe.go("recover")


func _stands_open() -> void:
	foe.vel.x = move_toward(foe.vel.x, 0.0, 0.003 * foe.hero_px)
	_keeps_ground()
	foe.fall_and_move()
	if foe.t >= int(foe.pattern.get("recover", 40)) + (int(n.flung) if flung else 0):
		_rests()


func _rests() -> void:
	flung = false
	foe.rest_left = roundi(_between("rest") * CmbGuard.by_way("pace"))
	foe.go("move")


# --- his strokes -----------------------------------------------------------------------------------------------------------------------------------

func is_kneeling() -> bool:
	return balance.is_broken and foe.st == "dizzy"


func takes(hit: Dictionary) -> String:
	if foe.st in ["dead", "rise"]:
		return "miss"
	foe.last_hit = hit
	var much := float(hit.get("damage", 1))
	var in_front := int(hit.get("dir", 1)) != foe.facing
	if foe.st in ["move", "ward"] and foe.on_floor and in_front or stop:
		return _wards_off(hit, much)
	foe._lose(hit, mini(int(much), foe.hp - 1))        # its health never ends it
	foe.struck.emit(foe, hit, false)
	balance.add(much * float(n.takes.hit))
	if balance.is_broken and foe.st != "dizzy":
		_breaks()
	elif foe.st == "recover" or foe.st == "stun":
		_lets += 1
		foe.vel.x = float(hit.get("knock", 0.0)) * 0.3 * float(foe.data.weight)
		if _lets >= int(n.lets):                # enough: it is on its guard again
			_lets = 0
			flung = false
			strokes = 0
			foe.rest_left = 16
			foe.go("move")
	elif foe.st in ["move", "sleep"]:           # from behind
		foe.face_target()
	return "hit"


## Wood on blade. After two or three it is seen and heard that its answer comes.
func _wards_off(hit: Dictionary, much: float) -> String:
	strokes += 1
	_ward_left = 46
	bright = strokes >= _until and not stop
	foe._flash = 0
	foe.face_target()
	foe.go("ward")
	foe.vel.x = -foe.facing * 0.012 * foe.hero_px
	foe.was_hit.emit(0, "block")
	foe.struck.emit(foe, hit, true)
	foe.warded.emit(foe, strokes, bright, hit.get("at", foe.middle()))
	foe.tell("ward", {"at": hit.get("at", foe.middle()), "bright": bright, "count": strokes})
	balance.add(much * float(n.takes.ward) * float(hit.get("cracks", 1.0)))
	if balance.is_broken:
		_breaks()
	return "block"


func _wards() -> void:
	foe.vel.x = move_toward(foe.vel.x, 0.0, 0.002 * foe.hero_px)
	_keeps_ground()
	foe.fall_and_move()
	if bright and foe.t >= 3:
		var all := _rows("answers")
		if not all.is_empty():
			return begin(all[_dice.randi() % all.size()])
	if foe.t >= int(n.ward_steps):
		foe.rest_left = mini(foe.rest_left, 24)
		foe.go("move")


# --- his guard -------------------------------------------------------------------------------------------------------------------------------------

## A blow of it sprang off his pencil.
func sprung(hit: Dictionary, chain: int) -> void:
	springs = 12
	foe.vel.x = -foe.facing * 0.02 * foe.hero_px
	foe.repelled_by_hero.emit(foe, chain)
	foe.tell("sprung", {"chain": chain, "last": hit.get("last", false)})
	flung = hit.get("last", false)
	rung += 1
	if n.get("teacher", false) and rung >= int(n.teaches) and not stop:
		stop = true
		balance.is_broken = n.bows              # he goes down of his own will: one tap, and it is over
		taught.emit()
		if n.bows:
			return _breaks()
	if balance.add(float(n.takes.repel[ActWeight.of(hit.get("weight", 1))])):
		_breaks()


## The teacher begins once more.
func again() -> void:
	rung = 0
	stop = false


## The right answer to a warning: he stands on the weapon, kicked off the head, or was not there.
func was_answered(what: String) -> void:
	danger = ""
	springs = 12
	foe.tell("answered", {"what": what})
	if balance.add(float(n.takes.get(what, 20))):
		return _breaks()
	_lets = 0
	flung = true
	foe.stun_len = int(n.pinned)
	foe.vel.x = 0.0
	foe.go("stun")


## In the sweep, and as long as it stands low after it.
func sweeps() -> bool:
	return not row.blows.is_empty() and row.blows[-1].get("answer", "") == "sweep" and row.s >= int(row.blows[-1].at) - 6 and (foe.st in ["attack", "warn"] or foe.st == "recover" and foe.t < 16)


func _breaks() -> void:
	danger = ""
	row.blows.clear()
	flung = false
	foe.stagger(int(n.kneels))
	foe.vel.x = -foe.facing * 0.02 * foe.hero_px
	ActStep.freeze(8)
	ActJuice.shake(0.5)
	foe.tell("open", {"at": foe.middle()})
	foe.opened.emit(foe)


## The final stroke: one lamp is out. With the last one it falls.
func ended_by(hero: CmbHero) -> void:
	lamps -= int(not n.bows)
	var hit := {"name": "final_stroke", "damage": foe.hp, "dir": hero.facing, "weight": ActWeight.FINISHER, "knock": 0.05 * foe.hero_px * hero.facing, "at": foe.middle(), "from": hero}
	foe.struck.emit(foe, hit, false)
	if lamps <= 0:
		foe._lose(hit, foe.hp)
		foe.lamp_out.emit(foe, 0)
		foe._last_blow(hit)
		if n.yields:                             # it kneels there and does not go to ash
			foe.data.dead_steps = 1 << 30
			foe.vel = Vector2.ZERO
		return
	part += int(not n.bows)
	foe.hp = int(foe.data.hp)
	balance.mend()
	_last.clear()
	foe.rise_steps = int(n.rises)
	foe.hurt.safe = maxi(70, foe.rise_steps + 8)
	foe.go("rise")
	if not n.bows:
		foe.lamp_out.emit(foe, lamps)


# --- for the picture -------------------------------------------------------------------------------------------------------------------------------

func shown(st: Dictionary) -> void:
	st.merge({"balance": balance.part(), "danger": danger, "springs": springs / 12.0, "flung": flung, "bright": 0.0, "blow": "", "side": "middle"}, true)
	match foe.st:
		"ward": st.merge({"clip": "block_high", "phase": "active", "t": clampf(float(foe.t) / int(n.ward_steps), 0.0, 1.0), "bright": float(bright)}, true)
		"dizzy":
			st["kneels"] = is_kneeling()
		"warn", "attack": row.shown(st)
		"recover":
			if not row.blows.is_empty():
				st.merge({"blow": row.blows[-1].id, "side": row.blows[-1].side}, true)
