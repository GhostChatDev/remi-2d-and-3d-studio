extends TestKit
## The rules of Tide Duel without a picture: boards, second jump, deflect, dodge, skills, and that the same buttons are the same duel.

const S := FightBody.State
const U := FightInput.UP
const D := FightInput.DOWN
const R := FightInput.RIGHT
const L := FightInput.LEFT


func ring(a: String = "remi", b: String = "nerin", stage: String = "toll") -> TduFight:
	var s := TduBook.sim(a, b, 3, 5, stage)
	while s.phase_id != FightSim.FIGHT:
		s.step(0, 0)
	s.window = PackedInt32Array([8, 8])
	return s


func hold(s: TduFight, a: int, b: int, n: int) -> void:
	for i in n:
		s.step(a, b)


## Both on the floor, so far apart, in mm.
func apart(s: TduFight, gap: int, x: int = 0) -> void:
	s.fighters[0].x = x - gap / 2
	s.fighters[1].x = x + gap / 2


func run() -> void:
	TduBook.open(TideBook)
	_boards()
	_blows_on_boards()
	_answers()
	_skills()
	_shots()
	_ends()
	_same()
	_people()


func _boards() -> void:
	var s := ring()
	var me := s.fighters[0]
	me.x = -3000
	hold(s, U, 0, 10)
	hold(s, 0, 0, 4)
	check(me.state == S.AIR and me.vy > 0, "he jumps")
	hold(s, U, 0, 2)
	check(s.jumps[0] == 1, "and once more in the air")
	hold(s, 0, 0, 10)
	hold(s, U, 0, 2)
	check(s.jumps[0] == 1 and me.vy < TduBook.JUMP_TWO - 30, "a third jump there is not")
	hold(s, 0, 0, 60)
	check(me.y == 1900 and s.floor_[0] == 1900 and me.state <= S.RUN, "he stands on the board: %d mm" % me.y)
	hold(s, R, 0, 60)
	check(me.y == 0 and s.floor_[0] == 0 and me.x > -1850, "over its end he falls to the ground: x %d y %d" % [me.x, me.y])
	me.x = -3000
	me.y = 1900
	s.floor_[0] = 1900
	hold(s, D, 0, TduBook.SINKS + 2)
	check(me.state == S.AIR and me.y < 1900, "down held: he drops through")
	hold(s, 0, 0, 50)
	check(me.y == 0 and me.state <= S.RUN, "and stands on the ground")
	hold(s, U, 0, 3)
	var top := 0
	for i in 60:
		s.step(0, 0)
		top = maxi(top, me.y)
	check(me.y == 0 and top < 1900, "one jump alone does not reach the board")
	for stage: String in TduBook.STAGES:
		for one: Array in TduBook.STAGES[stage].boards:
			check(absi(one[0]) + one[1] <= TduBook.STAGES[stage].half, "%s: the board lies between the ends" % stage)


func _blows_on_boards() -> void:
	var s := ring()
	apart(s, 1300, -3000)
	for f in s.fighters:
		f.y = 1900
		s.floor_[f.who] = 1900
	hold(s, 0, 0, 2)
	s.step(FightInput.LP, 0)
	var hp := s.fighters[1].hp
	hold(s, 0, 0, 9)
	check(s.fighters[1].hp < hp, "a cut hits up there as on the ground")
	check(s.fighters[1].state == S.HIT and s.fighters[1].y == 1900 and s.fighters[0].y == 1900, "and nobody is thrown into the air by it")
	s = ring()
	apart(s, 1300, -3000)
	s.fighters[1].y = 1900
	s.floor_[1] = 1900
	hp = s.fighters[1].hp
	s.step(FightInput.LP, 0)
	hold(s, 0, 0, 20)
	check(s.fighters[1].hp == hp and s.fighters[1].y == 1900, "a cut on the ground does not reach whoever stands above")
	s = ring()
	apart(s, 1300, -3000)
	s.fighters[1].x = -1900
	for f in s.fighters:
		f.y = 1900
		s.floor_[f.who] = 1900
	s.step(FightInput.RP, 0)
	hold(s, 0, 0, 110)
	check(s.fighters[1].y == 0 and s.floor_[1] == 0, "a great cut throws over the edge")


	for at: int in [-3000, -1950]:
		s = ring()
		var me := s.fighters[0]
		me.x = at
		me.y = 2600
		me.state = S.LAUNCHED
		me.vy = 0
		hold(s, 0, 0, 30)
		check(me.y == (1900 if at == -3000 else 0), "whoever is thrown onto a board lies on it only with room for his back: x %d y %d" % [at, me.y])


	for who in TduBook.ORDER:                             # what is seen to touch, hits: no blow may count much shorter than the measured weapon
		for id: String in TduBook.SEEN[who]:
			check(TduBook.fighter(who).get_move(id).far == TduBook.SEEN[who][id], "%s: %s counts as far as it is seen" % [who, id])


func _answers() -> void:
	var s := ring()
	apart(s, 1400)
	hold(s, 0, 0, 2)
	s.step(0, FightInput.RP)
	var id := false
	var foe := s.fighters[1]
	while foe.state == S.ATTACK and foe.t < foe.move().startup - 3:
		s.step(0, 0)
	for i in 10:
		s.step(TduFight.GUARD, 0)
		id = id or s.events.any(func(e: Dictionary) -> bool: return e.id == "repel" and e.who == 1)
	check(id and s.posture[1] > 200 and s.fighters[0].hp == s.fighters[0].data.hp, "a guard tapped in time deflects: it costs the other one %d posture" % s.posture[1])
	s = ring()
	apart(s, 1400)
	hold(s, 0, 0, 2)
	s.step(0, FightInput.RP)
	foe = s.fighters[1]
	var hand := TduHand.new()
	while foe.state == S.ATTACK and foe.t < foe.move().startup - 4:
		s.step(hand.press(0, s, 0), 0)
	id = false
	for i in 12:
		s.step(hand.press(ActInput.DASH, s, 0), 0)
		id = id or s.events.any(func(e: Dictionary) -> bool: return e.id == "sway" and e.who == 0)
	check(id and s.fighters[0].hp == s.fighters[0].data.hp, "DODGE lets the great cut pass")
	s = ring()
	apart(s, 3000)
	hand = TduHand.new()
	hold(s, 0, 0, 2)
	for i in 6:
		s.step(hand.press(ActInput.DASH | ActInput.RIGHT, s, 0), 0)
	check(s.fighters[0].state == S.DASH, "with nothing coming it is a dash ahead: %d" % s.fighters[0].state)
	hand = TduHand.new()
	check(hand.press(ActInput.ATTACK, s, 0) == FightInput.LP, "a cut")
	for held: int in [ActInput.ATTACK, 0, ActInput.ATTACK, 0, 0]:          # a freeze or a slow step: the rules do not ask
		hand.hears(held)
	var gets: Array[int] = []
	for i in 3:
		gets.append(hand.press(0, s, 0))
	check(gets == [0, FightInput.LP, 0], "a tap while a hit holds the time is a second cut as soon as it goes on, and only one: %s" % [gets])


func _skills() -> void:
	for id: String in TduBook.ORDER:
		var names: Array[String] = []
		for press: Array in [[ActInput.AIM, 999], [ActInput.AIM | ActInput.RIGHT, 999], [ActInput.AIM | ActInput.DOWN, 999], [ActInput.AIM, 1000]]:
			var s := ring(id, "nerin")
			apart(s, 2000)
			s.fighters[0].meter = press[1]
			var hand := TduHand.new()
			s.step(hand.press(0, s, 0), 0)
			for i in 4:
				s.step(hand.press(press[0], s, 0), 0)
			if s.fighters[0].state == S.ATTACK and not s.fighters[0].move().id in names and s.fighters[0].meter < press[1]:
				names.append(s.fighters[0].move().id)
		check(names.size() == 4, "%s has four skills on one button: %s" % [id, ", ".join(names)])
	var s := ring()
	s.fighters[0].meter = 50
	hold(s, FightInput.LK, 0, 4)
	check(s.fighters[0].state != S.ATTACK, "without a full part of the bar there is no skill")


func _shots() -> void:
	var s := ring()
	apart(s, 3600)
	s.fighters[0].meter = 500
	hold(s, FightInput.LK, 0, 2)
	hold(s, 0, 0, 16)
	check(s.shots.size() == 1, "a shot flies")
	var back := false
	for i in 60:
		var near := not s.shots.is_empty() and s.shots[0].who == 0 and s.fighters[1].x - s.shots[0].x < 1000
		s.step(0, TduFight.GUARD if near else 0)
		back = back or not s.shots.is_empty() and s.shots[0].who == 1
	check(back, "deflected, it flies home as a shot of the other one")


func _same() -> void:
	var sums: Array[int] = []
	for time in 2:
		var s := TduBook.sim("remi", "fisher", 4, 77, "toll")
		var minds := [TduMind.new(4, 3), TduMind.new(4, 9)]
		var half := PackedInt64Array()
		var presses: Array[Vector2i] = []
		for i in 1500:
			var p := Vector2i(minds[0].think(s, 0), minds[1].think(s, 1))
			if i >= 700:
				presses.append(p)
			s.step(p.x, p.y)
			if i == 699:
				half = s.save()
		sums.append(s.checksum())
		if time == 0:
			var t := TduBook.sim("remi", "fisher", 4, 1, "toll")
			t.load_state(half)
			for p in presses:
				t.step(p.x, p.y)
			check(t.fighters[0].x == s.fighters[0].x and t.fighters[1].hp == s.fighters[1].hp, "a saved duel goes on the same way")
	check(sums[0] == sums[1], "the same buttons are the same duel")


## The blow that decides the match leaves one breath for a finishing move. Whoever lets it pass has won all the same.
func _ends() -> void:
	for id: String in TduBook.ORDER:
		var s := ring(id, "remi" if id != "remi" else "nerin", "street")
		s.wins[0] = 1
		apart(s, 1400)
		s.fighters[1].hp = 0
		s.step(0, 0)
		check(s.phase_id == FightSim.FIGHT and s.last[1] == 2 and s.broken[1] > 100, "%s: the last blow leaves him swaying" % id)
		hold(s, 0, 0, 20)
		hold(s, FightInput.LP, 0, 2)
		check(s.finish_by == 0, "%s: a cut begins the finishing move" % id)
		var steps := 0
		while s.phase_id == FightSim.FIGHT and steps < 300:
			s.step(0, R | FightInput.LP)
			steps += 1
		check(s.wins[0] == 2 and s.wins[1] == 0 and steps < 140, "%s: it ends the match, after %d steps" % [id, steps])
		var ends: Dictionary = TduBook.end_of(id)
		check(ends.way[-1][0] <= 132 and ends.his[-1][3] == "down" and ends.his[-1][2] == 0, "%s: at its end the other one lies on the floor" % id)
		check(TduEnds.way(id, 131, -1400, -1500).x < 0.0, "%s: at the end of the stage he stays on this side" % id)
	var t := ring()
	t.wins[0] = 1
	apart(t, 3000)
	t.fighters[1].hp = 0
	hold(t, 0, 0, 20)
	var was := t.timer
	hold(t, 0, U | FightInput.LP, 60)
	check(t.fighters[1].state == S.HIT and t.timer == was, "he can not act in his last breath, and the clock waits")
	hold(t, 0, 0, 120)
	check(t.phase_id == FightSim.KO and t.round_winner == 0, "nobody ends it: he falls by himself")
	hold(t, 0, 0, 40)
	check(t.fighters[1].state == S.DOWN and t.fighters[1].hp == 0, "and lies there under the K.O.")
	var u := ring()
	u.fighters[1].hp = 0
	u.step(0, 0)
	check(u.phase_id == FightSim.KO, "in the first round there is no such breath")


## Everybody against everybody, computer against computer of one level: nobody hangs, falls through or stands on nothing.
func _people() -> void:
	var won := {}
	var ups := 0
	var bad := 0
	var unfinished := 0
	for a: String in TduBook.ORDER:
		for b: String in TduBook.ORDER:
			if a == b:
				continue
			var stage: String = TduBook.STAGES.keys()[(TduBook.ORDER.find(a) + TduBook.ORDER.find(b)) % 3]
			var s := TduBook.sim(a, b, 3, 11 + TduBook.ORDER.find(a) * 5 + TduBook.ORDER.find(b), stage)
			s.fighters[1].data = TduBook.fighter(b)          # nobody winds up slower here
			s.window = PackedInt32Array([6, 6])
			var minds := [TduMind.new(3, 31), TduMind.new(3, 47)]
			for i in 60 * 330:
				s.step(minds[0].think(s, 0), minds[1].think(s, 1))
				for f in s.fighters:
					ups += int(s.floor_[f.who] > 0 and not s.flies(f))
					if f.y < 0 or f.y > 7000 or absi(f.x) > s.rules.half_x + 10:
						bad += 1
						print("%s against %s, step %d: x %d y %d state %d" % [a, b, i, f.x, f.y, f.state])
				if s.phase_id == FightSim.OVER:
					break
			unfinished += int(s.phase_id != FightSim.OVER)
			if s.winner >= 0:
				var id := a if s.winner == 0 else b
				won[id] = won.get(id, 0) + 1
	check(bad == 0, "nobody leaves the stage (%d)" % bad)
	check(unfinished == 0, "every duel ends (%d)" % unfinished)
	check(ups > 600, "the boards are used: %d steps in 20 duels" % ups)
	print("MEASURED wins of 8 each: ", won)
