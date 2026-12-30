class_name TduFight
extends FightSim
## The heart of this duel, laid over the rules of the kit (kit/fight stays as it is): posture, the repel, the sway, the red blow, the finish.
## It grew out of the start `duel` (starters/duel/game/fight.gd); new here: the meter of the skills, and shots that a repel sends home.
##   GUARD held       stops every blow but a red one and a throw. It costs posture.
##   GUARD tapped     just before the blow: a REPEL. The other one loses posture and his blow springs back; both stay close.
##                    For half a second the answer goes THROUGH: a light hit does not stop it. So whose blow was repelled does well to guard.
##   down, up, away   tapped while a blow comes: a SWAY, under it, over it or aside, on the spot. The answer after it hits harder.
##   four hits taken  without an answer: his next blow goes through too. So nobody wins by hammering one button.
##   up in the air     a second jump. Down held on a board: he drops through it.
##   posture full     he STAGGERS for a second: cut or great cut beside him is the FINISH, a scene of his own for each fighter.
##   the last blow    of a match leaves the loser one breath (POSTURE.last steps) for the same.
## All numbers: POSTURE in bout.gd. Whole numbers only and all of them saved, so the same buttons are the same duel.
## Events beside those of the kit: "repel", "sway", "broken", "finish", "last". `who` did it; "broken": there it happened to `who`.

const S := FightBody.State
const GUARD: int = 1024                ## a button that the kit does not know
enum Sway { NONE, UNDER, OVER, ASIDE }
const HELPS: Dictionary = {            ## which sway gets out of the way of what
	Sway.UNDER: [FightMove.Level.HIGH, FightMove.Level.THROW], Sway.OVER: [FightMove.Level.LOW, FightMove.Level.THROW],
	Sway.ASIDE: [FightMove.Level.HIGH, FightMove.Level.MID, FightMove.Level.OVERHEAD, FightMove.Level.THROW]}
const PAIRS: Array[String] = ["posture", "calm", "guards", "fresh", "tired", "tapped", "was", "sway", "edge", "broken", "bounced", "goes_on", "still", "sore", "answer", "floor_", "jumps", "sinks", "last"]
const ONES: Array[String] = ["finish_by", "finish_at", "finish_way", "finish_from", "finish_ends"]

# one number for each of the two
var posture: PackedInt32Array = [0, 0]     ## 0 .. POSTURE.most
var calm: PackedInt32Array = [0, 0]        ## steps since something cost him posture
var guards: PackedInt32Array = [0, 0]      ## 1: his guard is up
var fresh: PackedInt32Array = [0, 0]       ## steps in which this guard still repels
var tired: PackedInt32Array = [0, 0]       ## how often he tapped without need: each time the window halves
var tapped: PackedInt32Array = [-99, -99]  ## the step of his last tap
var was: PackedInt32Array = [5, 5]         ## where his stick points; the guard writes over FightBody.dir
var sway: PackedInt32Array = [0, 0]        ## which Sway he is in
var edge: PackedInt32Array = [0, 0]        ## steps in which his blow hits harder
var broken: PackedInt32Array = [0, 0]      ## steps he still staggers
var bounced: PackedInt32Array = [0, 0]     ## 1: his blow sprang back
var goes_on: PackedInt32Array = [-1, -1]   ## the blow that would have come next in his row
var still: PackedInt32Array = [0, 0]       ## steps in which it may still come
var sore: PackedInt32Array = [0, 0]        ## hits taken since a blow of his own last arrived
var answer: PackedInt32Array = [0, 0]      ## steps in which the answer to a repel goes through
var window: PackedInt32Array = [8, 8]      ## how many steps before the blow a tap still repels it
var floor_: PackedInt32Array = [0, 0]      ## mm: how high the floor is that he stands on or comes down to: 0, or a board
var jumps: PackedInt32Array = [0, 0]       ## 1: his second jump is used up
var sinks: PackedInt32Array = [0, 0]       ## steps that he has held down on a board
var last: PackedInt32Array = [0, 0]        ## the blow that ends the match does not fell him yet: 1 he has to come to his feet, 2 he sways and waits for the finish, 3 it is over
var boards: Array = []                     ## [middle, half its width, height], mm, from TduBook.STAGES; it never changes in a duel
var _under: int = 0                        # while blows are looked at: so much lower stands everything, see _measure()
var _ys: PackedInt32Array = [0, 0]
var _told: int = 0
var _stepping: bool = false
# the finish that runs: the picture needs more than the rules
var finish_by: int = -1                    ## who does it, -1: nobody
var finish_at: int = 0                     ## mm: where the other one stands
var finish_way: int = 1                    ## 1: to the right
var finish_from: int = 0                   ## mm: where he came from
var finish_ends: int = 0                   ## mm from the other one where he stands at its end, minus: before him


func _start_round() -> void:
	super()
	for name_ in PAIRS:
		set(name_, PackedInt32Array([-99, -99] if name_ == "tapped" else [5, 5] if name_ == "was" else [-1, -1] if name_ == "goes_on" else [0, 0]))
	finish_by = -1


func step(in_a: int, in_b: int) -> void:
	var held: Array[int] = [in_a, in_b]
	for b in fighters:
		held[b.who] = _hands(b, held[b.who])
	_stepping = true
	super(held[0], held[1])
	_stepping = false
	if phase_id == OVER:
		return
	for e in events.duplicate():
		_after(e)
	for b in fighters:
		_breathe(b)
		b.x = clampi(b.x, -rules.half_x, rules.half_x)       # a blow at the very end of the stage pushes no further
	if finish_by >= 0 and fighters[finish_by].state != S.HOLD:
		fighters[1 - finish_by].x = clampi(finish_at, -rules.half_x, rules.half_x)      # he lies where he fell, not beyond the end of the stage
		finish_by = -1


## The guard of one of the two, before the rules read his buttons.
func _hands(b: FightBody, held: int) -> int:
	var i := b.who
	b.dir = was[i]
	var up := int(held & GUARD != 0 and phase_id == FIGHT and broken[i] == 0)
	if up == 1 and guards[i] == 0:
		tired[i] = tired[i] + 1 if step_no - tapped[i] < int(TduBook.POSTURE.hasty) else 0
		tapped[i] = step_no
		fresh[i] = maxi(window[i] >> tired[i], 1)
	elif fresh[i] > 0 and b.pause == 0:
		fresh[i] -= 1
	guards[i] = up
	if up == 1:                                # feet planted: who guards does not walk
		held &= ~(FightInput.LEFT | FightInput.RIGHT | FightInput.UP | FightInput.DOWN)
	return held & ~GUARD


# --- boards ---------------------------------------------------------------------------------------------------------------------------------------
# The kit knows one floor, at 0. So each fighter acts as if his own floor were 0, and blows are looked at as if the floor of whoever stands were.

func _one(b: FightBody, o: FightBody) -> void:
	var i := b.who
	if b.pause == 0:
		_find_floor(b)
	var shot := shots.size()
	var said := events.size()
	b.y -= floor_[i]
	_acts(b, o)
	b.y += floor_[i]
	_lift(shot, said, floor_[i])


func _lift(shot: int, said: int, by: int) -> void:
	if by == 0:
		return
	for k in range(shot, shots.size()):
		shots[k].y += by
	for k in range(said, events.size()):
		events[k].y += by


## In the air by his own doing or by a blow, not only high.
func flies(b: FightBody) -> bool:
	return b.y > floor_[b.who] or b.state in [S.AIR, S.LAUNCHED]


func _find_floor(b: FightBody) -> void:
	var i := b.who
	if boards.is_empty():
		return
	if flies(b):
		if b.state == S.AIR and jumps[i] == 0 and b.t > 6 and b.runs[b.head] >> 4 == step_no and b.dir >= 7:
			_second_jump(b)
		if b.state == S.ATTACK and b.move().rise_to >= 0 or b.vy > 0:
			return
		floor_[i] = 0
		for one: Array in boards:
			var room: int = int(one[1]) - (int(TduBook.LIES) if b.state == S.LAUNCHED else 0)      # half of him on the edge: he slides off
			if absi(b.x - int(one[0])) <= room and int(one[2]) <= b.y:
				floor_[i] = maxi(floor_[i], one[2])
		return
	jumps[i] = 0
	if floor_[i] == 0:
		return
	var on: Array = boards.filter(func(one: Array) -> bool: return int(one[2]) == floor_[i] and absi(b.x - int(one[0])) <= int(one[1]) + 200)
	if on.is_empty():
		_over_the_edge(b)
		return
	sinks[i] = sinks[i] + 1 if b.state <= S.RUN and b.dir == 2 else 0
	if sinks[i] >= TduBook.SINKS:
		sinks[i] = 0
		_drops(b, -12, 0)


func _second_jump(b: FightBody) -> void:
	jumps[b.who] = 1
	b.vy = TduBook.JUMP_TWO
	var across := b.dir - 8
	b.dir_x = b.face_x
	b.air_v = b.data.jump_f if across > 0 else -b.data.jump_b if across < 0 else 0
	b.t = 0
	say("jump2", b.who, b.x, b.y, 0, 1)


func _drops(b: FightBody, up: int, along: int) -> void:
	floor_[b.who] = 0
	b.state = S.AIR
	b.move_id = -1
	b.t = 0
	b.vy = up
	b.y -= 1
	b.air_v = along
	b.dir_x = b.face_x


## Who walks over the end of a board falls. Who is struck over it tumbles down.
func _over_the_edge(b: FightBody) -> void:
	var i := b.who
	match b.state:
		S.ATTACK, S.BLOCK, S.HOLD, S.HELD, S.DOWN, S.GETUP, S.ROLL, S.CRUMPLE, S.PREJUMP, S.TECH:
			for one: Array in boards:
				if int(one[2]) == floor_[i] and absi(b.x - int(one[0])) <= int(one[1]) + 1400:
					b.x = clampi(b.x, int(one[0]) - int(one[1]) - 200, int(one[0]) + int(one[1]) + 200)
		S.HIT when sway[i] + bounced[i] == 0:
			broken[i] = 0
			posture[i] = mini(posture[i], int(TduBook.POSTURE.most) / 2) if posture[i] >= int(TduBook.POSTURE.most) else posture[i]
			_drops(b, 26, 0)
			b.state = S.LAUNCHED
			b.air_v = 36
			b.dir_x = -b.face_x
		_:
			_drops(b, 0, 40 if b.state in [S.WALK_F, S.RUN, S.DASH] else -40 if b.state in [S.WALK_B, S.BACKDASH] else 0)


## The kit asks this just before it looks at blows, and _flow() just after.
func _measure() -> void:
	super()
	if not _stepping:
		return
	_under = 0
	for b in fighters:
		if not flies(b):
			_under = maxi(_under, floor_[b.who])
	_told = events.size()
	for b in fighters:
		_ys[b.who] = b.y
		b.y -= _under
	for shot in shots:
		shot.y -= _under


func _flow(a: FightBody, b: FightBody) -> void:
	if _stepping:
		for one in fighters:
			one.y = _ys[one.who]
		_lift(0, _told, _under)
		_under = 0
		_stepping = false
	for one in fighters:
		_last_moment(one, other(one))
	super(a, b)


## The last blow of a match leaves him one breath: he sways, cannot act, and the other one may end it with a finish. Lets he it pass, he falls by himself.
func _last_moment(b: FightBody, o: FightBody) -> void:
	var i := b.who
	if phase_id != FIGHT:
		return
	if last[i] == 0 and b.hp <= 0 and o.hp > 0 and wins[o.who] + 1 >= rules.rounds_to_win and finish_by < 0 and b.state != S.HELD:
		last[i] = 1
		b.hp = 1
		shots.clear()
	if last[i] == 1:
		b.locked = 1                               # nobody hits him while he comes to his feet
		timer += 1
		if not flies(b) and b.state not in [S.LAUNCHED, S.DOWN, S.GETUP, S.ROLL, S.CRUMPLE, S.SPLAT]:
			last[i] = 2
			b.locked = 0
			posture[i] = int(TduBook.POSTURE.most) - 1
			_lose(b, 1)
			broken[i] = TduBook.POSTURE.last
			b.dur = broken[i]
			say("last", o.who, b.x, 1200, 0, 4)
	elif last[i] == 2 and finish_by < 0:
		timer += 1
		if broken[i] <= 1:
			last[i] = 3
			b.hp = 0
			b.state = S.DOWN                       # his knees give way: the picture lets him sink
			b.t = 0
			b.dur = 0
			b.move_id = -1


func _acts(b: FightBody, o: FightBody) -> void:
	var i := b.who
	was[i] = b.dir
	if b.pause == 0 and phase_id == FIGHT:
		if _finishes(b, o):
			return
		_sways(b, o)
		if sway[i] > 0 and b.t >= int(TduBook.POSTURE.sway_free) and b.buf_btn != 0:
			b.t = b.dur                        # out of the sway straight into the answer
		if bounced[i] == 1 and b.t >= b.dur - 1 and still[i] > 0 and b.buf_btn & FightInput.LP and b.dir > 3 and goes_on[i] >= 0:
			var next := goes_on[i]
			super._one(b, o)
			if b.state == S.ATTACK and b.t == 1:
				FightAct.start(self, b, next, true)
			_guard_of(b, o)
			return
	super._one(b, o)
	if sway[i] > 0 and b.state == S.HIT and b.t > b.dur:      # nothing pressed: he stands again
		sway[i] = 0
	if b.state == S.ATTACK and b.t == 1 and b.pause == 0 and through(i) and b.move().kind <= FightMove.Kind.STRING:
		b.armor_left = 3
		answer[i] = 0
	if b.state != S.HIT:
		sway[i] = 0
		bounced[i] = 0
	_guard_of(b, o)


## What the kit has to see when it asks whether this one is hit.
func _guard_of(b: FightBody, o: FightBody) -> void:
	var i := b.who
	var m := o.move() if o.state == S.ATTACK else null
	b.dir = 5 if was[i] % 3 == 1 else b.dir      # to walk back is no guard here
	if guards[i] == 1 and not (m != null and is_red(m)):
		b.dir = 1 if m != null and m.level == FightMove.Level.LOW else 4
	if sway[i] > 0:                              # in the wrong place he is hit like anybody
		b.locked = int(b.t <= int(TduBook.POSTURE.sway_safe) and m != null and m.level in HELPS[sway[i]])


## A tap with the stick while a blow comes: he stays where he is and lets it pass.
func _sways(b: FightBody, o: FightBody) -> void:
	var i := b.who
	if b.state > S.RUN or b.runs[b.head] >> 4 != step_no or guards[i] == 1 or o.state != S.ATTACK or b.dir == 5 or b.dir == 6:
		return
	var m := o.move()
	if o.t >= m.startup + m.active or gap > m.reach(rules.hurt_radius) + int(TduBook.POSTURE.sway_near):
		return
	sway[i] = Sway.UNDER if b.dir <= 3 else Sway.OVER if b.dir >= 7 else Sway.ASIDE
	b.state = S.HIT                              # the kit's word for: can not act now. What it is here say `sway` and `bounced`
	b.t = 0
	b.dur = TduBook.POSTURE.sway_steps
	b.push_left = 0
	b.move_id = -1
	b.buf_btn = 0


## Cut or great cut beside one who staggers. The rules hold both as in a throw, the picture (figure.gd) makes a small scene of it.
func _finishes(b: FightBody, o: FightBody) -> bool:
	if broken[o.who] == 0 or o.state != S.HIT or not b.buf_btn & (FightInput.LP | FightInput.RP) or b.y > 0 or floor_[0] != floor_[1] or gap > int(TduBook.POSTURE.finish_near) or b.is_stunned() and bounced[b.who] + sway[b.who] == 0:
		return false
	var way := 1 if o.x >= b.x else -1
	var ends := int(TduBook.end_of(b.data.id).way[-1][1])
	if absi(o.x + ends * way) > rules.half_x:                  # no room behind the other one: he stays on this side
		ends = -1500
	var m := b.data.get_move("finish")
	finish_by = b.who
	finish_at = o.x
	finish_way = way
	finish_from = b.x
	b.move_id = m.index
	b.x = o.x + ends * way                     # where the scene leaves him
	finish_ends = ends
	b.face_x = 1000 * way
	b.push_left = 0
	b.buf_btn = 0
	FightHit._grab(self, b, o, m)
	o.y = floor_[o.who]
	events.pop_back()                          # it calls itself a throw; this is more
	for i in 2:
		broken[i] = 0
		posture[i] = 0
		sway[i] = 0
		bounced[i] = 0
	say("finish", b.who, o.x, 1200, 0, 4, {"move": m.id})
	return true


## His next blow can not be stopped by a light hit.
func through(who: int) -> bool:
	return sore[who] >= int(TduBook.POSTURE.sore) or answer[who] > 0


func is_red(m: FightMove) -> bool:
	return TduBook.entry(m.id).get("red", false)


## How much posture a blow costs.
func weight_of(m: FightMove) -> int:
	return TduBook.entry(m.id).get("posture", 40 + 40 * m.weight)


func _after(e: Dictionary) -> void:
	var a := fighters[e.who]
	var d := fighters[1 - e.who]
	if e.id in ["hit", "counter", "block"]:
		sore[a.who] = 0
		if e.id != "block":
			sore[d.who] += 1
			sway[d.who] = 0
			bounced[d.who] = 0
	match e.id:
		"armor":                               # here `who` is the one who goes through: it hurts him only a little
			a.hp += int(e.damage) * int(TduBook.POSTURE.shrug) / 100
			e.damage -= int(e.damage) * int(TduBook.POSTURE.shrug) / 100
			_spring(d, maxi(int(TduBook.POSTURE.cross) + 150 - gap, 90))       # and whoever struck is thrown back a step: he sees what comes, and can still guard
		"block":
			if fresh[d.who] > 0 and TduBook.entry(e.move).has("shot"):
				_sends_back(a, d, e)
			elif fresh[d.who] > 0 and a.state == S.ATTACK:
				_repel(a, d, e)
			else:
				_lose(d, weight_of(a.data.get_move(e.move)) * int(TduBook.POSTURE.guard) / 100)
		"hit", "counter":
			var m := a.data.get_move(e.move)
			if edge[a.who] > 0:
				var more := int(e.damage) * int(TduBook.POSTURE.edge) / 100
				d.hp = maxi(d.hp - more, 0)
				e.damage += more
				e.edge = true
				edge[a.who] = 0
			if finish_by < 0:
				_lose(d, weight_of(m) * int(TduBook.POSTURE.hit) / 100 * (2 if e.get("edge", false) else 1))
		"whiff":
			if a.state == S.ATTACK and sway[d.who] > 0 and d.locked == 1 and absi(d.x - a.x) - rules.hurt_radius <= a.move().far:
				edge[d.who] = TduBook.POSTURE.edge_steps
				d.push_left = maxi(int(TduBook.POSTURE.cross) - gap, 0)      # and room for the answer
				d.dir_x = -d.face_x
				say("sway", d.who, d.x, 1300, 0, 2, {"move": a.move().id, "way": sway[d.who]})
				_gains(d, int(TduBook.POSTURE.meter_sway))
				_lose(a, TduBook.POSTURE.swayed)


func _gains(b: FightBody, much: int) -> void:
	b.meter = mini(b.meter + much, rules.meter_max)


## A repelled shot flies home, as a shot of whoever repelled it: everybody has one, and it takes his matter.
func _sends_back(a: FightBody, d: FightBody, e: Dictionary) -> void:
	e.id = "repel"
	e.stop = 6
	e.shot = true
	fresh[d.who] = 0
	tired[d.who] = 0
	tapped[d.who] = -99
	answer[d.who] = TduBook.POSTURE.answer
	d.dur = TduBook.POSTURE.repel_free
	d.push_left = 40
	_gains(d, int(TduBook.POSTURE.meter_repel))
	for m in d.data.moves:
		if m.shot_speed > 0:
			var shot := FightShot.new()
			shot.who = d.who
			shot.move_id = m.index
			shot.speed = signi(a.x - d.x) * maxi(m.shot_speed, 90)
			shot.x = d.x + signi(a.x - d.x) * 700
			shot.y = m.shot_y + floor_[d.who]
			shot.life = 90
			shots.append(shot)
			return


## Metal on metal. The blow springs back, he who struck pays, and nobody is pushed away.
func _repel(a: FightBody, d: FightBody, e: Dictionary) -> void:
	var m := a.move()
	e.id = "repel"
	fresh[d.who] = 0
	answer[d.who] = TduBook.POSTURE.answer
	tired[d.who] = 0
	tapped[d.who] = -99
	d.dur = TduBook.POSTURE.repel_free
	d.push_left = 60
	var near := maxi(int(TduBook.POSTURE.cross) - absi(a.x - d.x), 0)      # room for two blades between them
	a.x -= a.face_x * near / 1000
	var stop: int = TduBook.POSTURE.repel_stop[clampi(m.weight, 1, 4)]
	d.pause = stop
	a.pause = stop
	e.stop = stop
	_spring(a, 90)
	_gains(d, int(TduBook.POSTURE.meter_repel))
	_lose(a, weight_of(m) * int(TduBook.POSTURE.repel) / 100)
	posture[d.who] = mini(posture[d.who] + int(TduBook.POSTURE.repel_cost), int(TduBook.POSTURE.most) - 1)


## His blow springs back, and him with it. Was it one of a row, the next one may follow soon.
func _spring(a: FightBody, back: int) -> void:
	if flies(a) or a.state != S.ATTACK:
		return
	var row := a.move().next.filter(func(way: PackedInt32Array) -> bool: return way[0] == FightInput.LP)
	goes_on[a.who] = -1 if row.is_empty() else row[0][2]
	still[a.who] = 60
	bounced[a.who] = 1
	a.state = S.HIT                              # the kit's word for: can not act now
	a.t = 0
	a.dur = TduBook.POSTURE.back_light if not row.is_empty() else TduBook.POSTURE.back_heavy
	a.move_id = -1
	a.queued = -1
	a.buf_btn = 0
	a.push_left = back
	a.dir_x = -a.face_x


func _lose(b: FightBody, much: int) -> void:
	var i := b.who
	calm[i] = 0
	if broken[i] > 0:                          # whoever staggers goes on staggering when he is hit
		b.dur = maxi(b.dur, broken[i]) if b.state == S.HIT else b.dur
		return
	posture[i] += much
	if posture[i] < int(TduBook.POSTURE.most):
		return
	posture[i] = TduBook.POSTURE.most
	if flies(b) or b.hp <= 0 or b.state in [S.LAUNCHED, S.DOWN, S.HELD, S.HOLD]:
		posture[i] = int(TduBook.POSTURE.most) * 9 / 10      # he falls anyway
		return
	broken[i] = TduBook.POSTURE.stagger
	b.state = S.HIT
	b.t = 0
	b.dur = TduBook.POSTURE.stagger
	b.low = 0
	b.move_id = -1
	b.push_left = 520                          # two steps back, and he hardly stands
	b.dir_x = -b.face_x
	sway[i] = 0
	bounced[i] = 0
	for f in fighters:
		f.pause = maxi(f.pause, int(TduBook.POSTURE.break_stop))
	say("broken", i, b.x, 1200, 0, 4)


## Posture comes back in quiet moments, faster for whoever is still whole.
func _breathe(b: FightBody) -> void:
	var i := b.who
	if b.pause > 0 or phase_id != FIGHT:
		return
	calm[i] += 1
	edge[i] = maxi(edge[i] - 1, 0)
	answer[i] = maxi(answer[i] - 1, 0)
	still[i] = maxi(still[i] - 1, 0)
	if broken[i] > 0:
		broken[i] -= 1
		if broken[i] == 0 or b.state != S.HIT and b.state != S.HELD:
			broken[i] = 0
			posture[i] = int(TduBook.POSTURE.most) / 2
			if b.state == S.HIT:
				b.t = b.dur
	elif calm[i] > int(TduBook.POSTURE.rest):
		posture[i] = maxi(posture[i] - 1 - int(TduBook.POSTURE.back) * b.hp / b.data.hp, 0)


func save() -> PackedInt64Array:
	var out := super()
	for name_ in PAIRS:
		for n: int in get(name_):
			out.append(n)
	for name_ in ONES:
		out.append(get(name_))
	return out


func load_state(s: PackedInt64Array) -> void:
	super(s)
	var at := s.size() - PAIRS.size() * 2 - ONES.size()
	for name_ in PAIRS:
		set(name_, PackedInt32Array([s[at], s[at + 1]]))
		at += 2
	for name_ in ONES:
		set(name_, s[at])
		at += 1


## A blow winds up that no guard stops: the sign over his head.
func is_warned(who: int) -> bool:
	var b := fighters[who]
	return b.state == S.ATTACK and b.t < b.move().startup and is_red(b.move())
