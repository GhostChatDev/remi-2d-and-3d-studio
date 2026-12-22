extends TestKit
## Lantern Row from the title to the last page, played by a bot through the real buttons; then a defeat, a pause, versus.

const Bot := preload("res://games/street/tests/str_bot.gd")
const FILE: String = "user://street_test_play.json"

var main: StrMain


func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	StrSave.place = FILE
	main = load("res://games/street/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	var g := main.game
	g.save.data.level = 1
	g.number = 40
	check(g.top() is StrTitle, "it starts with the title")
	await _newcomer(g)
	var bot := Bot.new(g, 5)
	var seen := {}
	var most := 0
	var n := 0
	while n < 60 * 60 * 14 and not (g.top() is StrEnd):
		await physics_frame
		bot.one()
		n += 1
		if g.top() is StrFight:
			var f := g.top() as StrFight
			most = maxi(most, f.ladder.rung if f.ladder != null else 0)
			for id: String in f.match_.log:
				seen[id] = true
	bot.let_go()
	check(g.top() is StrEnd, "the bot saw the ending after %d steps (%.1f minutes), %d pages" % [n, n / 3600.0, bot.pages.size()])
	check(most == 3, "the last fight was the shadow")
	check(bot.pages.slice(0, 3) == ["StrTitle", "StrMenu", "StrSelect"], "title, menu, choice: %s" % [bot.pages.slice(0, 3)])
	for id: String in ["round", "hit", "counter", "block", "ko", "whiff", "land"]:
		check(seen.has(id), "the fights had: %s" % id)
	check(g.save.data.best.has("suna") and int(g.save.data.cleared.suna) == 1, "best time and level are kept")
	check(StrSave.new(FILE).data.best.has("suna"), "and are read back from the file")
	await frames(70)
	await tap("str_ok")
	await frames(3)
	check(g.top() is StrTitle, "the end leads back to the title")
	await _defeat(g)
	await _pause(g)
	await _versus(g)
	var gone := [false]
	for c in g.left.get_connections():
		g.left.disconnect(c.callable)
	g.left.connect(func() -> void: gone[0] = true)
	g.show_only(StrTitle.new())
	await frames(3)
	await tap("str_back")
	check(gone[0], "back on the title leaves the game")
	main.queue_free()
	await frames(2)


func _fits(line: String) -> bool:
	return line != "" and SprFont.measure(line).x <= 460


func _rows(g: StrGame) -> Array:
	return (g.top() as StrMenu).list.rows.map(func(r: Dictionary) -> String: return r.text)


## Someone new presses OK twice and is in the first lesson. Later the arcade is chosen; in the end the row is gone.
func _newcomer(g: StrGame) -> void:
	await tap("str_ok")
	await frames(3)
	var m := g.top() as StrMenu
	check(_rows(g)[0] == "FIRST LESSONS" and m.list.at == 0 and "VERSUS: ONLINE" in _rows(g), "a new player finds the lessons first and chosen: %s" % [_rows(g)])
	for i in m.list.rows.size():
		check(_fits(m.note.call(i)), "%s has a line of help" % m.list.rows[i].text)
	await tap("str_ok")
	await frames(3)
	check(g.top() is StrFight and (g.top() as StrFight).mode == "lesson", "one more OK and the first lesson runs")
	check(not g.save.data.fought, "a lesson is not a fight")
	g.save.learned("lessons", 0)
	g.pop()
	check(_rows(g)[0] == "LESSONS  (1 OF 11)" and (g.top() as StrMenu).note.call(0) != "", "back in the menu it counts: %s" % _rows(g)[0])
	g.save.data.learned = {}
	g.save.data.fought = true
	g.pop()
	g.push(StrMenu.main())
	check(_rows(g)[0] == "FIRST LESSONS" and _rows(g)[g.top().list.at] == "ARCADE", "who has fought before starts at the arcade")
	g.save.data.learned = {"lessons": range(11)}
	g.pop()
	g.push(StrMenu.main())
	check(_rows(g)[0] == "ARCADE", "after all eleven the row is gone")
	StrOnline.possible = false                       # as in a web page
	g.pop()
	g.push(StrMenu.main())
	check(not "VERSUS: ONLINE" in _rows(g) and "computer" in g.top().note.call(1) and _fits(g.top().note.call(1)), "a web page offers no online play and says what does: %s" % g.top().note.call(1))
	StrOnline.host(g)
	check(g.top().title == "NOT IN A WEB PAGE" and _fits(g.top().note.call(0)) and not g.pages.any(func(p: StrPage) -> bool: return p is StrLobby), "and no way round it gives a wrong reason")
	StrOnline.possible = true
	g.save.data.learned = {}
	g.show_only(StrTitle.new())
	await frames(3)


func _defeat(g: StrGame) -> void:
	var ladder := StrLadder.new(g, "bram", 0)
	ladder._fight()
	await frames(5)
	for round in 2:
		var m := (g.top() as StrFight).match_
		while m.sim.phase_id != FightSim.FIGHT:
			await physics_frame
		m.sim.fighters[0].hp = 0
		await frames(260)
	for i in 200:
		if g.top() is StrAgain:
			break
		await physics_frame
	check(g.top() is StrAgain and ladder.defeats == 1 and ladder.rung == 0, "two lost rounds: the question whether to go on")
	await frames(20)
	await tap("str_ok")
	await frames(3)
	check(g.top() is StrFight and ladder.rung == 0, "OK starts the same fight again")


func _pause(g: StrGame) -> void:
	await frames(120)
	await tap("str_pause")
	await frames(2)
	var m := (g.pages[0] as StrFight).match_
	var at := m.sim.step_no
	await frames(20)
	check(g.top() is StrMenu and m.sim.step_no == at, "the pause stops the fight")
	await tap("str_pause")
	await frames(5)
	check(g.top() is StrFight and m.sim.step_no > at, "and lets it go on")
	g.lost_focus()
	check(g.top() is StrMenu, "a lost window pauses, too")


## Two people choose at the same time with their own buttons.
func _versus(g: StrGame) -> void:
	g.show_only(StrTitle.new())
	g.push(StrSelect.make("versus"))
	await frames(3)
	await tap("str_p1_left")
	await tap("str_p2_left")
	await frames(2)
	await tap("str_p2_lk")
	await frames(2)
	var s := g.top() as StrSelect
	check(s.at[0] == 3 and s.at[1] == 0 and s.chosen[1] and not s.chosen[0], "both cursors obey their own buttons")
	await tap("str_p1_hp")
	await frames(40)
	check(s.setup != null and s.costume[0] == 1, "a heavy button takes the second costume; then the stage")
	await tap("str_ok")
	await frames(100)
	var f := g.top() as StrFight
	check(f != null and f.match_.ids == ["vesna", "suna"], "Vesna against Suna")
	while f.match_.sim.phase_id != FightSim.FIGHT:
		await physics_frame
	var x := f.match_.sim.fighters[1].x
	Input.action_press("str_p2_left")
	await frames(12)
	Input.action_release("str_p2_left")
	check(f.match_.sim.fighters[1].x < x - 150 and f.match_.cpus == [null, null], "player 2 walks with the own keys")
