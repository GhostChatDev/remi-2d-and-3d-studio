@warning_ignore_start("integer_division")
class_name FightCpu
extends RefCounted
## A computer fighter with human limits. think() gives button bits, just like a hand on a stick.
## It sees the other fighter only as it was REACTION steps ago, it knows its own body now, and it makes mistakes on purpose.
##   var cpu := FightCpu.new(3, 1);  sim.step(player_bits, cpu.think(sim, 1))

const S := FightBody.State
const K := FightMove.Kind
const L := FightMove.Level

## By level 1..5. Percent unless it says steps.
const REACTION: Array[int] = [0, 40, 32, 25, 19, 15]        # steps
const PAUSE: Array[int] = [0, 34, 24, 15, 9, 6]             # steps between two ideas
const MISTAKE: Array[int] = [0, 48, 32, 19, 10, 4]          # looks right at it and does the wrong thing
const GUARD: Array[int] = [0, 22, 38, 54, 66, 74]           # guards when close and nothing is known
const PUNISH: Array[int] = [0, 6, 25, 55, 82, 95]
const COMBO: Array[int] = [0, 8, 30, 62, 88, 98]
const BREAK: Array[int] = [0, 10, 25, 45, 65, 80]           # tries to break a throw at all
const STRING: Array[int] = [0, 25, 40, 50, 55, 55]          # finishes a string although it was guarded
const SMART: Array[int] = [0, 0, 25, 50, 80, 100]           # weighs risk and reach before it picks a move
const RUSH: Array[int] = [0, 40, 48, 55, 60, 64]            # goes in when far away

const MEMORY: int = 64
enum { STATE, MOVE, T, GAP, HEIGHT, LOW, MINE, SHOT, FELL, NUMBERS }

var level: int = 3
var rng: int = 1

var _seen: Array[PackedInt32Array] = []   # what was there, newest at _head
var _head: int = 0
var _known: int = 0
var _plan: Array = []                     # [direction, buttons, steps] still to press
var _hard: bool = false                   # the plan is an attack and will be finished
var _wait: int = 0
var _combo: Array = []                    # moves still to come
var _hit_known: int = -1                  # the hit it has already thought about
var _felt: int = -1                       # the touch after which it has thought about a blind cancel
var _blind: bool = false                  # this combo goes on without knowing that the first hit was not guarded
var _broke: bool = false
var _guess_low: bool = false
var _hold_guard: int = 0
var _last_step: int = -1
var _foe_data: FightData                    # the other one's moves, known by heart
var _strike_back: Array = []              # presses that wait for the end of a guard


func _init(at_level: int, rng_seed: int) -> void:
	level = clampi(at_level, 1, 5)
	rng = absi(rng_seed) * 2654435761 % 2147483647 + 1
	for i in MEMORY:
		var row: PackedInt32Array = []
		row.resize(NUMBERS)
		_seen.append(row)


func think(sim: FightSim, who: int) -> int:
	var me: FightBody = sim.fighters[who]
	var they: FightBody = sim.fighters[1 - who]
	if sim.step_no <= _last_step:
		_known = 0   # another fight, or an earlier moment of this one
	_last_step = sim.step_no
	_foe_data = they.data
	_look(sim, me, they)
	if sim.phase_id != FightSim.FIGHT:
		_forget()
		return 0
	var answer: Array = _decide(sim, me, _seen[(_head - mini(REACTION[level], _known - 1) + MEMORY) % MEMORY])
	return FightInput.bits_for(answer[0], answer[1], sim.flip == who)


func _look(sim: FightSim, me: FightBody, they: FightBody) -> void:
	_head = (_head + 1) % MEMORY
	_known = mini(_known + 1, MEMORY)
	var row: PackedInt32Array = _seen[_head]
	row[STATE] = they.state
	row[MOVE] = they.move_id
	row[T] = they.t
	row[GAP] = sim.gap
	row[HEIGHT] = they.y
	row[LOW] = 1 if they.dir <= 3 else 0
	row[MINE] = (me.contact * 1000 + me.move_id) if me.state == S.ATTACK else 0
	row[FELL] = they.locked
	row[SHOT] = 9999
	for shot in sim.shots:
		if shot.who != me.who and (me.x - shot.x) * shot.speed > 0:
			row[SHOT] = mini(row[SHOT], absi(me.x - shot.x))
	_seen[_head] = row


func _forget() -> void:
	_plan = []
	_combo = []
	_hard = false
	_wait = 0
	_hit_known = -1


func _chance(percent: int) -> bool:
	return _dice(100) < percent


func _dice(sides: int) -> int:
	rng = (rng * 1103515245 + 12345) & 0x7fffffff
	return (rng >> 9) % sides


## Direction and buttons for this step.
func _decide(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> Array:
	if me.pause > 0 and _plan.is_empty() and me.state != S.ATTACK:
		return _stand_guard(me)
	match me.state:
		S.HELD:
			return _in_a_throw(me, saw)
		S.HIT, S.LAUNCHED, S.SPLAT, S.CRUMPLE, S.DOWN, S.GETUP, S.TECH:
			return _hurt(sim, me, saw)
		S.BLOCK:
			_combo = []
			return _guarding(sim, me, saw)
		S.ATTACK:
			_go_on(me, saw)
	_strike_back = []
	if me.state != S.HELD:
		_broke = false
	if not _plan.is_empty():
		if not _hard and me.is_free() and _danger(saw) and not _chance(MISTAKE[level]):
			_plan = []
			return _answer_danger(sim, me, saw)
		return _press()
	if me.state == S.ATTACK or not _combo.is_empty():
		return [5, 0]
	_hard = false
	if me.state == S.AIR:
		if _wait == 0 and me.vy < -10 and saw[GAP] < 1300:
			_wait = 30
			return _air_attack(me)
		_wait = maxi(0, _wait - 1)
		return [5, 0]
	if me.state == S.LAND and me.contact in [1, 2] and me.t == me.dur - 1 and _chance(COMBO[level]):   # a jump attack that touched goes on on the floor
		var some: Array[FightMove] = me.data.moves.filter(func(m: FightMove) -> bool: return m.from & FightMove.From.STAND != 0 and m.startup < 12 and FightChoice.opens(me, m))
		if not some.is_empty():
			_felt = -1
			_hit_known = -1
			_do(some[_dice(some.size())])
			return _press()
	if not me.is_free() and me.state != S.SIDE:
		return _stand_guard(me)
	if _hold_guard > 0:
		_hold_guard -= 1
		if _danger(saw):
			return _answer_danger(sim, me, saw)
		return _stand_guard(me)
	if _danger(saw):
		if _chance(100 - MISTAKE[level]):
			return _answer_danger(sim, me, saw)
		_wait = 12
		return [6 if _chance(50) else 5, 0]
	if _wait > 0:
		_wait -= 1
		return _stand_guard(me)
	_idea(sim, me, saw)
	return _press() if not _plan.is_empty() else _stand_guard(me)


func _press() -> Array:
	var now: Array = _plan[0]
	var out: Array = [now[0], now[1]]
	now[2] -= 1
	if now[2] <= 0:
		_plan.pop_front()
	return out


func _stand_guard(me: FightBody) -> Array:
	return [1 if _guess_low else (4 if me.data.kind == "classic_2d" or _hold_guard > 0 else 5), 0]


func _do(m: FightMove) -> void:
	_plan = m.presses()
	_plan.append([5, 0, 1])
	_hard = true


# --- what it sees coming ---------------------------------------------------------------------------------------------

func _foe_move(saw: PackedInt32Array) -> FightMove:
	return _foe_data.moves[saw[MOVE]] if saw[STATE] == S.ATTACK and saw[MOVE] >= 0 else null


func _danger(saw: PackedInt32Array) -> bool:
	# what it sees is old: a shot has come nearer since, and who knows shots counts on that
	if saw[SHOT] < 700 + (45 * REACTION[level] if level > 2 else 0):
		return true
	if saw[STATE] == S.AIR and saw[GAP] < 1400 and saw[HEIGHT] > 0:
		return true
	var m: FightMove = _foe_move(saw)
	return m != null and saw[T] < m.startup + m.active and saw[GAP] < m.reach(260) + 200


func _answer_danger(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> Array:
	var m: FightMove = _foe_move(saw)
	if saw[STATE] == S.AIR or m != null and m.from == FightMove.From.AIR:
		_guess_low = false
		if _chance(SMART[level] / 3) and saw[GAP] < 900 and me.is_free():
			var up: FightMove = FightChoice.riser(me)
			if up != null:
				_do(up)
				return _press()
		return [4, 0]
	if m == null:   # only a shot
		if sim.rules.kind == "classic_2d" and saw[SHOT] > 500 and _chance(SMART[level] / 12):
			_plan = [[9, 0, 6]]
			return _press()
		_guess_low = false
		return [4, 0]
	if m.level == L.THROW:
		_plan = [[2, 0, 8]]
		return _press()
	if sim.rules.depth and mini(m.track_left, m.track_right) < 60 and _chance(SMART[level] / 14):
		_plan = [[8 if _chance(50) else 2, 0, 2], [5, 0, 16]]
		return _press()
	_guess_low = m.level == L.LOW
	_hold_guard = 6
	return [1 if _guess_low else 4, 0]


func _air_attack(me: FightBody) -> Array:
	var some: Array[FightMove] = []
	for m in me.data.moves:
		if m.from & FightMove.From.AIR:
			some.append(m)
	_do(some[_dice(some.size())])
	return _press()


# --- after a guard, in a throw, on the floor --------------------------------------------------------------------------

func _guarding(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> Array:
	var left: int = me.dur - me.t
	_hold_guard = 10
	if left == 9 or me.dur < 9 and me.t == 1:
		_guess_low = _chance(22)
		var m: FightMove = _foe_move(saw)
		# the guarded move, known by heart
		if m != null and m.adv_block <= (-10 if sim.rules.depth else -5) and _chance(PUNISH[level]):
			var back: FightMove = FightChoice.punish(sim, me, -m.adv_block, saw[GAP])
			if back != null:
				_strike_back = back.presses()
				_strike_back.append([5, 0, 1])
				var length: int = -1
				for part: Array in _strike_back:
					length += part[2]
				if left > length - 2:
					_strike_back.push_front([1 if _guess_low else 4, 0, left - length + 2])
	if _strike_back.is_empty():
		_plan = []
		return _stand_guard(me)
	_plan = _strike_back   # goes on after the guard as an ordinary plan
	_hard = true
	_hold_guard = 0
	var out := _press()
	_strike_back = _plan
	return out


func _in_a_throw(me: FightBody, saw: PackedInt32Array) -> Array:
	_plan = []
	_combo = []
	if me.t <= 1:
		_broke = not _chance(BREAK[level])
	if _broke:
		return [5, 0]
	if saw[STATE] == S.HOLD and saw[MOVE] >= 0:   # it has seen which one it is
		_broke = true
		return [5, _foe_data.moves[saw[MOVE]].break_buttons]
	if me.t >= 7 + _dice(5) and _chance(12):
		_broke = true
		return [5, [FightInput.LP, FightInput.RP, FightInput.LP | FightInput.RP][_dice(3)] if me.data.kind == "arena_3d" else FightInput.LP | FightInput.LK]
	return [5, 0]


func _hurt(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> Array:
	_plan = []
	_strike_back = []
	_combo = []
	_hard = false
	_hit_known = -1
	_hold_guard = 14
	if me.state == S.LAUNCHED and me.vy < 0 and me.y < 260 and me.held & FightInput.BUTTONS == 0 and _chance(SMART[level] / 4):
		return [5, FightInput.LP]
	if me.state == S.DOWN:   # a stick that still guards would roll
		if me.t < sim.rules.down_min:
			return [5, 0]
		var m: FightMove = _foe_move(saw)
		if m != null and saw[GAP] < 1300 and _chance(SMART[level]):
			return [5, 0]
		if _chance(12):
			var way: int = _dice(100)
			if way < 40:
				return [6, 0]
			if way < 55:
				return [8, 0]
			if way < 70:
				return [2, 0]
			if way < 85:
				return [4, 0]
			return [5, FightInput.RK if way < 93 else FightInput.LK]
		return [5, 0]
	if me.t == 1:
		_guess_low = _chance(30)
	return _stand_guard(me)


# --- its own attack goes on ------------------------------------------------------------------------------------------

func _go_on(me: FightBody, saw: PackedInt32Array) -> void:
	var m: FightMove = me.move()
	if not _plan.is_empty():
		return
	if not _combo.is_empty():
		_next_of_combo(me, m, saw)
		return
	# has it seen its own hit yet?
	if saw[MINE] % 1000 == me.move_id and saw[MINE] >= 1000 and _hit_known != me.move_id:
		_hit_known = me.move_id
		if saw[MINE] / 1000 == 1:
			var now: PackedInt32Array = saw
			_blind = false
			for combo: Dictionary in me.data.combos:
				if not combo.start.has(m.id) or int(combo.get("cost", 0)) > me.meter:
					continue
				var wanted: String = combo.get("if", "")
				if wanted == "air" and now[STATE] != S.LAUNCHED or wanted == "crumple" and now[STATE] != S.CRUMPLE or wanted == "wall" and now[STATE] != S.SPLAT:
					continue
				if _chance(COMBO[level]):
					_combo = combo.then.duplicate()
					if _chance(MISTAKE[level]):
						_combo.resize(1 + _dice(_combo.size()))   # drops it on the way
					_next_of_combo(me, m, saw)
				return
	# a cancel comes too soon to wait for the eyes: it goes on in the hope of a hit, more so when the other one was busy
	if me.data.kind == "classic_2d" and me.contact in [1, 2] and _felt != me.move_id:
		_felt = me.move_id
		if _chance(COMBO[level] if saw[STATE] == S.ATTACK or saw[STATE] == S.LAND else COMBO[level] / 3):
			for combo: Dictionary in me.data.combos:
				if combo.start.has(m.id) and not combo.has("cost") and not combo.has("if"):
					_combo = combo.then.duplicate()
					_hit_known = me.move_id
					_blind = true
					_next_of_combo(me, m, saw)
					return
	# a string begun is often a string finished, seen or not
	if me.t == m.startup + 1 and not m.next.is_empty() and _hit_known != me.move_id and _chance(STRING[level] / 2):
		var link: PackedInt32Array = m.next[_dice(m.next.size())]
		if link[6] == 0:
			_plan = [[5 if link[1] == 5 else link[1], link[0], 2], [5, 0, 1]]
			_hard = true


## Presses the next move of a combo at its moment: as a string, as a cancel, or just before it is free again.
func _next_of_combo(me: FightBody, m: FightMove, saw: PackedInt32Array) -> void:
	if saw[FELL] == 1 or me.contact == 0 and me.t >= m.startup + m.active + 2 or me.contact == 2 and not _blind or saw[MINE] == 2000 + me.move_id:
		_combo = []
		return
	if me.contact != 1 and me.contact != 2:
		return
	var to: FightMove = me.data.get_move(_combo[0])
	for link in m.next:
		if link[2] == to.index:
			if me.pause <= 2 and me.t >= link[3]:
				_plan = [[link[1], link[0], 2], [5, 0, 1]]
				_combo.pop_front()
				_hard = true
			return
	var length: int = 0
	for part: Array in to.presses():
		length += part[2]
	if m.cancel_ids.has(to.index) or (m.cancel_kinds >> to.kind) & 1:
		if me.pause <= maxi(1, length - 2):
			_do(to)
			_combo.pop_front()
	elif me.pause == 0 and m.total - me.t <= length:
		_do(to)
		_combo.pop_front()


# --- ideas -----------------------------------------------------------------------------------------------------------

func _idea(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> void:
	_wait = PAUSE[level] / 2 + _dice(PAUSE[level] + 1)
	_guess_low = _chance(18)
	_blind = false
	_hit_known = -1
	_felt = -1
	var gap: int = saw[GAP]
	var near: int = 1150 if sim.rules.depth else 900
	if saw[STATE] == S.DOWN or saw[STATE] == S.GETUP or saw[STATE] == S.ROLL:
		if gap > near:
			_plan = [[6, 0, 10 + _dice(10)]]
		return
	if gap > near + 700:
		if not sim.rules.depth and _chance(24):
			for m in me.data.moves:
				if m.shot_speed > 0 and _chance(60):
					_do(m)
					return
		if sim.rules.depth and gap > 2300 and _chance(SMART[level] / 5) and _special_way(me, FightMove.From.RUN):
			return
		if _chance(RUSH[level]):
			_plan = [[6, 0, 2], [5, 0, 2], [6, 0, 14]] if _chance(60) else [[6, 0, 16 + _dice(14)]]
			_wait = _dice(6)
		elif not sim.rules.depth and _chance(25):
			_plan = [[9, 0, 7]]
		elif _chance(25):
			_plan = [[4, 0, 10]]
		return
	if sim.rules.depth and _chance(SMART[level] / 6) and gap < 1500 and _special_way(me, [FightMove.From.RISE, FightMove.From.RISE, FightMove.From.SIDE, FightMove.From.AIR][_dice(4)]):
		return
	if gap > near:
		var what: int = _dice(100)
		if what < 42:
			_attack(sim, me, saw)
		elif what < 68:
			_plan = [[6, 0, 8 + _dice(10)]]
			_wait = _dice(4)
		elif what < 78:
			_plan = [[4, 0, 8 + _dice(8)]]
		elif what < 88:
			_plan = [[8 if _chance(50) else 2, 0, 2], [5, 0, 14]] if sim.rules.depth else [[9, 0, 7]]
		return
	if _chance(GUARD[level] / 2):
		_hold_guard = 8 + _dice(16)
		return
	var close: int = _dice(100)
	if close < 74:
		_attack(sim, me, saw)
	elif close < 86:
		_plan = [[4, 0, 2], [5, 0, 2], [4, 0, 3]]
	elif sim.rules.depth:
		_plan = [[8 if _chance(50) else 2, 0, 2], [5, 0, 12]]


## Moves that need a way in: out of a crouch, a side step, a run or a jump.
func _special_way(me: FightBody, from: int) -> bool:
	var some: Array[FightMove] = []
	for m in me.data.moves:
		if m.from & from and m.kind != K.STRING:
			some.append(m)
	if some.is_empty():
		return false
	var m: FightMove = some[_dice(some.size())]
	_do(m)
	match from:
		FightMove.From.RISE:
			_plan = [[2, 0, FightAct.FULL_CROUCH + 1]] + _plan
			_plan.insert(1, [5, 0, 1])
		FightMove.From.SIDE:
			_plan = [[8 if _chance(50) else 2, 0, 2], [5, 0, 8]] + _plan
		FightMove.From.RUN:
			_plan = [[6, 0, 2], [5, 0, 2], [6, 0, 20], [6, m.buttons, 2]]
		FightMove.From.AIR:
			_plan = [[9, 0, 9], [5, 0, 12]] + _plan
	return true


func _attack(sim: FightSim, me: FightBody, saw: PackedInt32Array) -> void:
	var pick: FightMove = FightChoice.attack(sim, me, saw[GAP], saw[LOW] == 1, _chance(SMART[level]), _dice)
	if pick != null:
		_do(pick)
		_wait = _dice(PAUSE[level] + 1)
