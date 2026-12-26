class_name MapWaves
extends RefCounted
## The fights of a room: first it is quiet and something growls in the grass, then they come from both sides, nobody bites in the first moment, and he stays inside until the last one lies there.
##   waves.calls(row)        waves.step()        waves.fights        waves.is_coming()        waves.over.connect(...)

signal over()

const AROUND: float = 1240.0              # px from him: there a wave comes in, beside the picture
const EDGE: float = 110.0                 # px from the end of the fight that he can't pass
const PUSHES: float = 10.0                # px a step at most, to keep him inside
const PAST: float = 400.0                 # px beyond the far end from where he is still brought back
const LOST: int = 200                     # steps a foe may be far out of sight before it comes back into the fight
const ROOF: float = 200.0                 # px over him: from there a foe that cannot fly comes down
const DOWN: int = 100                     # steps it stays up there
const TIRED: int = 420                    # steps in which only flying ones are left
const LOW: float = 0.55                   # body heights over his feet: there they hang then
const NEAR: float = 0.95                  # and so far from him
const LEAVES: int = 260                   # steps in which those who fly are gone
const NOBODY: int = -9                    # so few may strike while somebody speaks, also beside one that leads
const GRACE: int = 90                     # steps after they have come in which nobody strikes
const QUIET: float = 1.0                  # seconds before a wave, when its row does not say how many
const RUSTLES: int = 26                   # steps between two times the grass moves
const GROWLS: Array[float] = [0.86, 0.30]           # parts of the quiet that are left when it growls

const MOST_AT_ONCE: int = 8                # foes on the picture in one fight
const FEWEST: int = 2                      # so many places are free before more come

var _still: Array = []                     # names that are still to come
var play: MapPlay
var stage: MapStage
var fights: bool = false
var lock: Vector2 = Vector2.ZERO          # the two ends of the fight
var turns: int = 2
var speaks: bool = false                  # somebody speaks: they wait
var grace: int = 0
var ride: MapRide = null                  # those over the water of the ditch
var _wave: Dictionary = {}                # comes when the quiet is over
var _left: int = 0
var _long: int = 1
var _far: Dictionary = {}
var _high: Dictionary = {}
var _alone: int = 0
var _gone: Dictionary = {}                # who flies away -> steps until nobody sees it any more


static func of(p: MapPlay) -> MapWaves:
	var w := MapWaves.new()
	w.play = p
	w.stage = p.stage
	w.stage.scene.crowd.beaten.connect(w._beaten)
	if w.stage.scene.crowd.has_signal("born"):
		w.stage.scene.crowd.connect("born", w._welcomes)
	return w


## Whoever comes into a fight: as hard as was chosen, heard, and worth something when he is beaten.
func _welcomes(f: CmbFoe, id: String) -> void:
	var weak := MapSettings.is_on("easy")
	if weak:
		f.data = f.data.duplicate()
		f.data.damage = maxi(1, roundi(float(f.data.damage) * MapSettings.EASY_HURT))
		f.data.hp = maxi(1, roundi(float(f.data.hp) * MapSettings.EASY_HP))
		f.hp = int(f.data.hp)
	MapHard.welcomes(f, play.tale)
	if f.duel != null:
		f.set_meta("bite", MapHard.bite(play.tale) * (MapRank.HARDER.y if MapRank.is_harder(play.tale) and play.tale.now.has("again") else 1.0))
		f.duel.balance.most *= MapHard.helps(play.tale)
	if MapRank.is_harder(play.tale) and play.tale.now.has("again"):
		f.data = f.data.duplicate()
		f.data.damage = roundi(float(f.data.damage) * MapRank.HARDER.y)
		f.data.hp = roundi(float(f.data.hp) * MapRank.HARDER.x)
		f.hp = int(f.data.hp)
	f.died.connect(func(_f: ActFoe) -> void:
		if is_instance_valid(play):
			var xp: int = play.tale.book.foes[id].xp
			var loot := play.tale.beat(id)
			MapLoot.burst(stage.scene.world, _f.middle(), loot, play.tale, _f.position.y)
			MapDeeds.counts(play.tale, "foes")
			var more := roundi(xp * (float(SkillBook.sums(play.tale).get("xp", 0.0)) + MapHard.PAY[MapHard.of(play.tale) - 1] - 1.0))
			play.tale.levels.add(more)
			stage.remi.skill.gain(float(SkillBook.book().mana.beaten))
			if stage.signs != null and stage.signs.numbers != null:
				stage.signs.numbers.say("+%d XP" % (xp + more), _f.middle() - Vector2(0, 90), 1, Vector2.ZERO, "gift")
			play.beats.moves_on())
	play.game.hears(f)


func calls(row: Dictionary) -> void:
	_wave = row
	_long = maxi(roundi(float(row.get("quiet", QUIET if row.do == "wave" else 0.0)) * 60.0), 1)
	_left = _long


func is_coming() -> bool:
	return not _wave.is_empty()


func step() -> void:
	if ride != null:
		ride.step()
	if is_coming():
		_waits()
	if fights or play.duel != null and play.duel.fights or is_coming() and _wave.do == "wave":
		_holds()
	if fights:
		grace = maxi(grace - 1, 0)
		_brings_back()
		if not _still.is_empty():
			var here := stage.scene.crowd.alive().size()
			if here <= MOST_AT_ONCE - FEWEST:
				_follow_up(MOST_AT_ONCE - here)
		_keeps_in()
		_go_off()
	strikes()


## How many may strike in this step.
func strikes() -> void:
	stage.scene.crowd.set("usual_turns", NOBODY if speaks or grace > 0 else turns)
	for f in stage.scene.crowd.alive():         # who duels strikes without a turn when he is the last one
		if f.duel != null and (play.duel == null or f != play.duel.keeper.foe):
			f.duel.stop = speaks or grace > 0


## The quiet before them: it growls beside the picture, and the grass there moves nearer.
func _waits() -> void:
	_left -= 1
	if _wave.do == "wave":
		for part in GROWLS:
			if _left == roundi(_long * part):
				MapSounds.play("growl", _side(1.0 if part > 0.5 else -1.0))
		if _left % RUSTLES == 0:
			var near := lerpf(520.0, 900.0, float(_left) / _long)
			for way: float in [-1.0, 1.0]:
				var x := clampf(stage.remi.position.x + way * near, 40.0, stage.wide() - 40.0)
				if not stage.is_wet(x):
					stage.place.life.push(stage.floor_at(x), 230.0, -way * 2.4)
			MapSounds.play("rustle", _side(1.0 if (_left / RUSTLES) % 2 == 0 else -1.0), 0.12)
	if _left <= 0:
		_come(_wave)
		_wave = {}


func _side(way: float) -> Vector2:
	return stage.remi.position + Vector2(way * 700.0, 0)


func _come(row: Dictionary) -> void:
	fights = row.do == "wave"
	if fights:
		stage.remi.skill.fight_begins()
		if stage.remi.st == "stand" and stage.remi.on_floor and stage.skin.moves.act == "" and (stage.remi.form == null or not stage.remi.form.leads):
			stage.skin.play("staff")                     # as they come he spins his pencil once and stands ready
			MapSounds.play("twirl", stage.remi.position)
		grace = GRACE
		_send_off()
	turns = MapHard.turns(int(row.get("turns", 2)), play.tale)
	var places: Array = []
	if row.has("from"):
		for x: float in row.from:
			places.append(Vector2(x, stage.water_at(x) - 330.0))
	else:
		places = _beside()
	var names: Array = MapHard.more(row.foes, play.tale) if fights else row.foes
	_still = names.slice(MOST_AT_ONCE) if fights else []
	var foes := _calls_in(names.slice(0, MOST_AT_ONCE) if fights else names, places)
	if row.do == "fly":
		ride = MapRide.over(stage, foes)
		turns = NOBODY                            # over the water they only wait for his rotor


func _calls_in(names: Array, places: Array) -> Array:
	var foes := stage.call_foes(names, places, {})
	for i in foes.size():
		var f: CmbFoe = foes[i]
		_welcomes(f, names[i])
		if fights:
			_stands_inside(f, i)
	return foes


## The rest of a big wave comes as room is made: a phone draws no more than a handful at a time.
func _follow_up(room_for: int) -> void:
	var names := _still.slice(0, room_for)
	_still = _still.slice(room_for)
	grace = maxi(grace, 24)
	_calls_in(names, _beside())


## A long row reaches beyond the end of the fight, or into the water: the last ones stand closer together.
func _stands_inside(f: CmbFoe, i: int) -> void:
	var from := lock.x + EDGE
	var end := lock.y - EDGE
	if lock.y > 0.0 and (f.position.x < from or f.position.x > end):
		var near := from if f.position.x < from else end
		f.place(stage.floor_at(near + signf((from + end) * 0.5 - near) * float((i * 67) % 240)))


## Those who hung over the water stay with the water: with a crowd on the ground below them a beginner would not reach them, and they would bite him down.
func _send_off() -> void:
	ride = null
	for f in stage.scene.crowd.alive():
		if f.flies():
			f.set("lane", Vector2.INF)
			f.call("scare", LEAVES * 2)
			_gone[f] = LEAVES


func _go_off() -> void:
	for f: Variant in _gone.keys():
		_gone[f] -= 1
		if not is_instance_valid(f) or f.st == "dead":
			_gone.erase(f)
		elif _gone[f] <= 0 or absf(f.position.x - stage.remi.position.x) > 1060.0:
			_gone.erase(f)
			f.queue_free()


## Left and right of the picture, on the ground and always inside the fight: from beyond its ends, or from over the water, they would never come.
func _beside() -> Array:
	var x := stage.remi.position.x
	var from := maxf(90.0, lock.x + EDGE)
	var end := minf(stage.wide(), lock.y if lock.y > 0.0 else INF) - EDGE
	var out: Array = []
	for way: float in [1.0, -1.0]:
		var to := clampf(x + way * AROUND, from, end)
		if absf(to - x) > 700.0 and not stage.is_wet(to):
			out.append(stage.floor_at(to))
	if out.is_empty():
		out.append(stage.floor_at(from if x - from > end - x else end))
	return out


func _beaten() -> void:
	if fights and not _still.is_empty():                  # all on the picture fell at once: the wave is not over
		_follow_up(MOST_AT_ONCE)
		return
	if fights:
		fights = false
		over.emit()


## He stays inside the fight. Nobody is dragged: at its ends he only can't go on.
func _holds() -> void:
	var remi := stage.remi
	for side: float in [-1.0, 1.0]:
		var end := lock.x + EDGE if side < 0.0 else lock.y - EDGE
		var past := (remi.position.x - end) * side
		if past > 0.0:
			remi.pushed(Vector2i(-roundi(side * minf(past, maxf(PUSHES, absf(remi.vel.x) + 2.0))), 0))


## Nobody hides far outside of it.
func _brings_back() -> void:
	var remi := stage.remi
	var left := stage.scene.crowd.alive()
	_alone = _alone + 1 if not left.is_empty() and left.all(func(f: CmbFoe) -> bool: return f.flies()) else 0
	if _alone == TIRED:                       # only those who fly are left: they tire and sink to where his pencil reaches without a leap
		for f in left:
			f.data = f.data.duplicate()
			f.data.over = minf(float(f.data.over), LOW)
			f.slot = minf(float(f.slot), NEAR)
		_alone = 0
	for f in stage.scene.crowd.alive():
		var under := not f.flies() and stage.is_under(f.position)
		var far := absf(f.position.x - remi.position.x) > 1500.0 or f.position.x < lock.x + EDGE - 60.0 or f.position.x > lock.y - EDGE + 60.0 or under
		_far[f] = _far.get(f, 0) + 1 if far else 0
		f.drop = maxi(f.drop - 1, 0)              # only the ledge lets it through, not the floor under it
		if not f.flies() and f.on_floor and remi.on_floor and remi.position.y - f.position.y > ROOF:       # it landed on a ledge over him: it climbs down, he need not come up
			_high[f] = _high.get(f, 0) + 1
			if _high[f] > DOWN:
				_high[f] = 0
				f.drop = 9
				f.position.y += 3.0
				f.on_floor = false
		if _far[f] > (30 if under else LOST):
			_far[f] = 0
			f.place(_beside()[0] - Vector2(0, 330.0 if f.flies() else 0.0))


## Who flies stays inside the fight as he does: he stands at its end, and it would hang where he can never come.
func _keeps_in() -> void:
	if lock.y <= 0.0:
		return
	for f in stage.scene.crowd.alive():
		if f.flies() and not _gone.has(f):
			var to := clampf(f.position.x, lock.x + EDGE + 40.0, lock.y - EDGE - 40.0)
			if f.position.x != to:
				f.position.x = move_toward(f.position.x, to, PUSHES * 1.6)


## Is he where this fight can begin?
static func is_inside(row: Dictionary, x: float) -> bool:
	return not row.has("lock") or x >= float(row.lock[0]) + EDGE - 1.0 and x <= float(row.lock[1]) - EDGE + 1.0


## The same, and he may have shot past its far end (a dart carries him farther than he walks): it begins all the same and brings him back in, or nothing would ever come again.
static func is_near(row: Dictionary, x: float) -> bool:
	return is_inside(row, x) or row.has("lock") and x > float(row.lock[1]) - EDGE and x < float(row.lock[1]) - EDGE + PAST


## Where he stands again when he was here before: inside, near its beginning.
static func wakes_at(row: Dictionary) -> float:
	return float(row.get("wakes", float(row.lock[0]) + 180.0))
