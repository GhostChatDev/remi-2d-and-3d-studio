extends TestKit
## What Lantern Row teaches: every listed combo works with nothing but buttons, the trials lead from one to the next and
## remember it, all lessons can be done, a dropped combo is told as dropped.

const FILE: String = "user://street_test_learn.json"

var g: StrGame


func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	StrSave.place = FILE
	_combos()
	var main: StrMain = load("res://games/street/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	g = main.game
	_trial_mode()
	_dropped()
	_lessons()
	await _pages()
	main.queue_free()
	await frames(2)


func _combos() -> void:
	for id in StrRoster.IDS:
		var list := StrTrials.of(id)
		var fair := 0
		var best := 0
		for n in list.size():
			for foe in StrRoster.IDS:            # small and tall ones: it must work against everybody
				var r := StrHands.play(StrRoster.data(id), StrRoster.data(foe), list[n].moves, int(list[n].get("gap", 700)), 1000)
				check(r.moves == list[n].moves and r.hits == list[n].moves.size(), "%s against %s, %s: %d hits, %d damage" % [id, foe, list[n].name, r.hits, r.damage])
			var shown := StrTrials.played(id, n)
			best = maxi(best, shown.damage)
			fair += int(shown.damage < 480)
		print("STREET COMBOS: %s has %d, the best takes %d of about 1000" % [id, list.size(), best])
		check(list.size() >= 6 and fair == list.size(), "%s has %d combos, none takes half a bar" % [id, list.size()])
	var broken := StrHands.play(StrRoster.data("suna"), StrRoster.data("bram"), ["heavy_kick", "heavy_punch"])
	check(broken.moves == ["heavy_kick"], "what is no combo is guarded: %s" % [broken.moves])


## Runs the page without drawing. `pressed` gets the match and gives the buttons.
func _play(f: StrFight, most: int, pressed: Callable, until: Callable) -> int:
	for i in most:
		if until.call():
			return i
		f.match_.step(pressed.call(f.match_), 0)
	return -1


func _trial_mode() -> void:
	for id in StrRoster.IDS:
		var f := StrFight.trials(id, 0, 0)
		g.push(f)
		var c := f.match_.coach
		var hand := {"n": -1, "hands": null}
		var press := func(m: StrMatch) -> int:
			if hand.n != c.at:
				hand.n = c.at
				hand.hands = StrHands.new(m.sim, 0, c.task().show)
			return hand.hands.bits()
		var took := _play(f, 6000, press, func() -> bool: return g.top() != f)
		check(took > 0 and c.solved_ones.count(false) == 0, "all trials of %s one after another (%d steps)" % [id, took])
		check(StrSave.new().has_learned(id).size() == StrTrials.of(id).size() and (g.top() as StrMenu).title == "ALL TRIALS DONE!", "they are kept, and a page says so")
		g.show_only(StrTitle.new())


func _dropped() -> void:
	var f := StrFight.trials("suna", 0, 0)
	g.push(f)
	var c := f.match_.coach
	var t := [0]
	var late := func(_m: StrMatch) -> int:
		t[0] += 1
		return FightInput.LP if t[0] == 10 else FightInput.RP if t[0] == 50 else 0
	_play(f, 90, late, func() -> bool: return false)
	check(c.at == 0 and c.got == [0, 0] and c.word.contains("Spar Strike"), "a blow that comes too late does not count, and the reason is told: %s" % c.word)
	c.show_me()
	var seen := _play(f, 300, func(_m: StrMatch) -> int: return 0, func() -> bool: return c.hands == null)
	check(seen > 0 and c.at == 0 and not c.solved_ones[0], "SHOW ME plays the combo and does not count as done (%d steps)" % seen)
	g.show_only(StrTitle.new())
	var show := StrFight.lessons(5)
	g.push(show)
	var it := show.match_.coach
	it.show_me()
	var met := _play(show, 300, func(_m: StrMatch) -> int: return 0, func() -> bool: return it.got[0] == 1)
	check(met > 0 and it.hands != null, "the example against a jump meets him in the air (step %d)" % met)
	g.show_only(StrTitle.new())


## A person who does what each lesson says.
func _student(m: StrMatch) -> int:
	var c := m.coach
	var me := m.sim.fighters[0]
	var he := m.sim.fighters[1]
	var right := m.sim.flip == 0
	var gap := absi(me.x - he.x)
	var t := c._t
	var close := FightInput.bits_for(6, 0, right) if gap > 700 else 0
	var beat := func(buttons: int) -> int: return buttons if t % 40 == 0 and me.is_free() else 0
	match c.task().title:
		"WALK AND DASH":
			return FightInput.bits_for(5 if t % 40 % 4 > 1 or t % 40 > 7 else 6 if t < 120 else 4, 0, right)
		"LIGHT AND HEAVY":
			return close if close != 0 else beat.call(FightInput.LP if c.got[0] < 2 else FightInput.RP)
		"GUARD": return FightInput.bits_for(4, 0, right) if he.state == FightBody.State.ATTACK or me.state == FightBody.State.BLOCK else 0
		"GUARD LOW": return FightInput.bits_for(1, 0, right)
		"AGAINST A JUMP":
			if he.y > 0 and he.vy < 0 and he.y < 1500 and gap < 1300 or not _hand.done():
				if _hand.done() and me.is_free():
					_hand = StrHands.new(m.sim, 0, ["rise_heavy"])
					_hand.wait = 0
				return _hand.bits()
			return 0
		"THROW": return FightInput.bits_for(6, 0, right) if gap > 560 else beat.call(FightInput.LP | FightInput.LK)
		"BREAK A THROW": return FightInput.LP | FightInput.LK if me.state == FightBody.State.HELD and me.t % 3 == 1 else 0
		"THE LANTERN":
			if c.got[0] == 0 or c.got[1] == 2:
				return close if close != 0 else beat.call(FightInput.RP | FightInput.RK)
			return close if close != 0 else beat.call(FightInput.LP)
	if _of != c.at or _hand.done() and me.is_free():
		_of = c.at
		_hand = StrHands.new(m.sim, 0, c.task().show)
		_hand.wait = 8
	return _hand.bits()


var _hand: StrHands
var _of: int = -1


func _lessons() -> void:
	var many := StrLessons.tasks().size()
	var f := StrFight.lessons(g.save.next_task("lessons", many))
	g.push(f)
	_hand = StrHands.new(f.match_.sim, 0, [])
	var c := f.match_.coach
	for n in many:
		check(c.at == n, "lesson %d begins: %s" % [n + 1, c.task().title])
		var took := _play(f, 1500, _student, func() -> bool: return c.solved_ones[n])
		check(took > 0, "and can be done (%d steps, %s)" % [took, c.got])
		if took < 0:
			break
		_play(f, 100, func(_m: StrMatch) -> int: return 0, func() -> bool: return c.at != n or c.joy < 0)
	check(g.top() is StrMenu and (g.top() as StrMenu).title == "LESSONS DONE!", "after the last one a page says so")
	check(g.save.next_task("lessons", many) == 0 and g.save.has_learned("lessons").size() == many, "all lessons are kept")
	var idle := StrFight.lessons(0)
	g.show_only(idle)
	_play(idle, 400, func(_m: StrMatch) -> int: return 0, func() -> bool: return false)
	check(idle.match_.coach.at == 0 and idle.match_.coach.got == [0, 0], "who does nothing gets nothing")


func _pages() -> void:
	g.show_only(StrTitle.new())
	g.push(StrMenu.training())
	await frames(3)
	g.push(StrMoves.make("juno"))
	await frames(3)
	await tap("str_ok")
	await frames(3)
	check((g.top() as StrMoves).combos, "the move list turns over to the combos")
	await tap("str_back")
	await frames(3)
	g.push(StrSelect.make("trial"))
	await frames(3)
	await tap("str_p1_lp")
	await frames(40)
	check(g.top() is StrFight and (g.top() as StrFight).match_.coach != null, "one choice leads to the trials")
	await tap("str_pause")
	await frames(3)
	check((g.top() as StrMenu).list.rows.any(func(r: Dictionary) -> bool: return r.text == "SHOW ME"), "the pause offers to show it")
