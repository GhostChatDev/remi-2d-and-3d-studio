class_name StrHands
extends RefCounted
## Hands that play a list of moves with nothing but buttons and directions, as a person would: draw the motion, press,
## cancel at the touch, link when free. They show a trial to the player, and the test proves every combo with them.
##   var hands := StrHands.new(sim, 0, ["jump_heavy_kick", "crouch_light_kick", "rise_heavy"])      sim.step(hands.bits(), 0)

const TURN: int = 2                    # steps on each direction of a motion
const CHARGE: int = FightInput.CHARGE_STEPS + 4
const TOUCH_AT: int = 260              # mm over the floor where a blow from the air shall begin to hit

var sim: FightSim
var who: int
var moves: Array[FightMove] = []
var at: int = 0                        # the move that comes next
var wait: int = 0                      # steps before the first one
var _plan: Array[Vector2i] = []        # direction, buttons: one entry a step
var _planned: bool = false
var _t: int = 0
var _charged_for: int = -1             # the last move of the list that needs a charge


func _init(of: FightSim, me: int, ids: Array) -> void:
	sim = of
	who = me
	for id: String in ids:
		moves.append(sim.fighters[me].data.get_move(id))
	for i in moves.size():
		if moves[i].cmd.begins_with("["):
			_charged_for = i
	wait = CHARGE if _charged_for >= 0 else 6


func done() -> bool:
	return at >= moves.size() and _plan.is_empty()


func bits() -> int:
	_t += 1
	var b := sim.fighters[who]
	if not _plan.is_empty():
		var one: Vector2i = _plan.pop_front()
		if _plan.is_empty():
			at += 1
			_planned = false
		return _bits(b, one.x, one.y)
	var rest := 5 if _charged_for < at else 1        # down and away holds both charges and does not walk
	if at >= moves.size() or _t <= wait:
		return _bits(b, rest, 0)
	var m := moves[at]
	if m.from == FightMove.From.AIR and at == 0:
		if b.state == FightBody.State.AIR and _height_in(b, m.startup + 1) < TOUCH_AT:
			_plan = [Vector2i(rest, m.buttons)]
		elif b.state == FightBody.State.AIR:
			return _bits(b, rest, 0)
		else:
			return _bits(b, 9, 0)
	elif at == 0 or _now(b, moves[at - 1], m):
		_plan = draw(m, rest)
	else:
		return _bits(b, rest, 0)
	return bits()


## Is it time to begin with the next command?
func _now(b: FightBody, last: FightMove, next: FightMove) -> bool:
	if last.from == FightMove.From.AIR:
		return b.state == FightBody.State.LAND
	if b.state != FightBody.State.ATTACK or b.move_id != last.index:
		return b.is_free()
	if last.cancel_ids.has(next.index) or (last.cancel_kinds >> next.kind) & 1:
		return b.contact == 1
	return b.t >= last.total - 2 - draw(next, 5).size()


func _height_in(b: FightBody, steps: int) -> int:
	@warning_ignore("integer_division")
	return b.y + b.vy * steps - sim.rules.gravity * steps * (steps - 1) / 2


func _bits(b: FightBody, dir: int, buttons: int) -> int:
	return FightInput.bits_for(dir, buttons, sim.flip == b.who)


## A command as steps of the stick; the button comes with the last one.
static func draw(m: FightMove, rest: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var way := ""
	var last := m.dir
	for part in m.cmd.split("+", false):
		if part.begins_with("["):
			last = part.right(1).to_int()
		elif part.is_valid_int():
			way = part.left(-1)
			last = part.right(1).to_int()
			if way != "" and way[0] == part.right(1):       # the same way twice: let go between
				way += "5"
	for c in way:
		for i in TURN if way.length() < 4 else 1:
			out.append(Vector2i(c.to_int(), 0))
	if last == 5:
		last = 4 if rest == 1 else 5
	elif last == 2 and rest == 1:
		last = 1
	out.append(Vector2i(last, m.buttons))
	return out


## Plays the list against someone who stands still and tries to guard after the first hit. The starting distance in mm.
static func play(a: FightData, b: FightData, ids: Array, gap: int = 700, meter: int = 0, counter: bool = false) -> Dictionary:
	var rules := StrRoster.rules()
	rules.intro_steps = 0
	rules.round_steps = 0
	var sim := FightSim.new(rules, a, b, 1)
	sim.fighters[0].x = -gap / 2
	sim.fighters[1].x = gap - gap / 2
	sim.fighters[0].meter = meter
	sim.fighters[1].hp = 100000
	var hands := StrHands.new(sim, 0, ids)
	var out := {"moves": [], "hits": 0, "damage": 0, "steps": 0, "guarded": false}
	for i in 420:
		var they := sim.fighters[1]
		var guard := FightInput.bits_for(4, 0, sim.flip == 1) if out.hits > 0 else 0
		if out.hits > 0 and sim.fighters[0].move() != null and sim.fighters[0].move().level == FightMove.Level.LOW:
			guard = FightInput.bits_for(1, 0, sim.flip == 1)
		sim.step(hands.bits(), guard)
		for e in sim.events:
			if e.who == 0 and e.id in ["hit", "counter"]:
				if e.combo <= out.hits:
					return out                     # it broke, this is a new one
				out.hits = e.combo
				out.moves.append(e.move)
				out.steps = i
			elif e.who == 0 and e.id == "block":
				out.guarded = true
				return out
		out.damage = maxi(out.damage, they.taken_damage)
		if hands.done() and sim.fighters[0].is_free():
			break
	return out
