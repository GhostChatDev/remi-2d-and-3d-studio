class_name CasPlayHouse
extends CasPlay
## The House: one castle, room after room. Connects the rules of CasHouse to the stage, the menus and the save file.

const LAST_STEPS: int = 150             # from the last blow to the end

var h := CasHouse.new()
var wax_t: int = 0
var last_zone: String = ""
var _last_t: int = 0


func begin(g: CasGame, from: Dictionary) -> void:
	var old := not from.is_empty() and h.from_dict(from)
	setup(g, "hunter")
	for a: String in h.d.abilities:
		hero.feel.unlock(a)
	h.d.steps = int(h.d.steps)
	_dress()
	hero.hp = int(h.d.hp) if old else h.hp_max()
	hero.wax = h.d.wax
	if old:
		wake()
	else:
		enter(h.d.room, -1, -1)
		came = "P"
		stage.start_at(CasStage.feet(stage.room.find("P")[0]), 1)
		game.talk(CasWords.INTRO, func() -> void: game.talk(CasWords.HOUSE_FIRST))


## What is worn and carried changes the numbers of the hero.
func _dress() -> void:
	hero.feel.max_hp = h.hp_max()
	hero.hp = mini(hero.hp, h.hp_max())
	hero.wax_max = h.wax_max()
	hero.wax = mini(hero.wax, h.wax_max())
	hero.feel.regain_steps = 90 + int(h.gear("regain"))
	hero.arms = [h.d.hold, ""] as Array[String]
	hero.take_hand(0)


func enter(id: String, side: int, k: int) -> void:
	h.enter(id)
	came = CasRoute.door(side, k)
	var r := h.room()
	var foes: Array = []
	for sign: String in CasFoes.LETTERS:
		for cell in r.find(sign):
			foes.append([CasFoes.LETTERS[sign], cell])
	var broken: Array = []
	for key: String in h.d.broken:
		if key.begins_with(id + ":"):
			var p := key.get_slice(":", 1).split(",")
			broken.append(Vector2i(int(p[0]), int(p[1])))
	var power := Vector2(h.foe_health(), h.foe_harm())
	new_stage(r, r.zone, broken, foes, h.things(r), power)
	var lord := boss_here()
	if lord != "":
		stage.add_lord(lord, Vector2(1.0 + 0.08 * h.d.beaten.size(), 1.0 + 0.08 * h.d.beaten.size()))
		SndBox.stop_music(1.2)
	else:
		CasMusic.play("rest" if "safe" in r.words else r.zone)
	if k >= 0:
		stage.start_at(CasRooms.door_place(r, side, k), -side)
	if r.zone != last_zone:
		last_zone = r.zone
		game.say_place(CasWords.ZONES[r.zone])


func boss_here() -> String:
	var r := h.room()
	return r.opts.boss[0] if r.opts.has("boss") and r.opts.boss[0] not in h.d.beaten else ""


func leave(side: int, k: int) -> void:
	var to := CasRooms.behind(h.rooms, h.grid, stage.room, side, k)
	if to.is_empty():
		stage.over = false
		return
	SndBox.play("step")
	game.through(func() -> void: enter(to.id, -side, to.k))


## Back in the chair where the game was kept last.
func wake() -> void:
	var spots: Array[Vector2i] = h.rooms[h.d.chair].find("s")
	enter(h.d.chair, -1, -1)
	hero.st = "air"
	came = "P" if spots.is_empty() else "s"
	stage.start_at(CasStage.feet(spots[0] if not spots.is_empty() else stage.room.find("P")[0]), 1)


func step() -> void:
	super()
	if _last_t > 0:
		_last_t += 1
		if _last_t == LAST_STEPS:
			finish()
		return
	h.d.steps += 1
	h.d.hp = hero.hp
	h.d.wax = hero.wax
	if h.gear("wax") > 0.0:
		wax_t += 1
		if wax_t >= int(h.gear("wax")):
			wax_t = 0
			hero.wax = mini(hero.wax + 1, hero.wax_max)
	while not h.news.is_empty():
		game.toast("item", h.news.pop_front(), "Paid by walking. The house hits you as it hits others.")
		SndBox.play("coin")


func harm_out(foe: ActFoe, hit: Dictionary) -> void:
	var state: Dictionary = stage.pains[foe].state(hit.get("dir", 1)) if stage.pains.has(foe) else {}
	hit.damage = h.harm_out(hit.base, state.get("behind", false))
	if state.get("behind", false):
		ActJuice.burst(foe.middle(), 4, Color("#ffd860"))
	if hit.name == "note" and stage.pains.has(foe):
		stage.pains[foe].freeze()


func harm_in(damage: int) -> int:
	return h.harm_in(damage)


func beaten(foe: ActFoe) -> void:
	if foe is ActBoss:
		h.d.beaten.append(foe.kind)
		stage.open_gates()
		SndBox.stop_music(0.4)
		game.toast("item", CasWords.AFTER[foe.kind], "")
	elif foe.steps % 3 == 0:
		stage.spill("wax", foe.middle(), 1)
	var gift: int = foe.data.exp
	if h.learn(gift):
		_dress()
		hero.hp = mini(hero.hp + CasHouse.HP_LEVEL + 8, h.hp_max())
		SndBox.play("level_up")
		game.toast("heart", "Level %d" % h.d.level, "More health, harder blows.")
		ActJuice.burst(hero.middle(), 20, Color("#ffe27a"))
	if foe is ActBoss and foe.kind == "host":
		_last_t = 1


func candle_out(at: Vector2) -> void:
	stage.spill("wax", at, 1 + int(h.gear("drops")) + (2 if stage.candles % 4 == 0 else 0))


func picked(_drop: Dictionary) -> void:
	hero.wax = mini(hero.wax + 1, hero.wax_max)
	SndBox.play("coin", hero.position, 0.2)


func wall_broke(cell: Vector2i) -> void:
	h.d.broken.append("%s:%d,%d" % [h.d.room, cell.x, cell.y])


func took(t: Dictionary) -> void:
	h.take(t)
	h.d.hp = hero.hp if t.id != "heart" else h.hp_max()
	var what := CasThings.of(t.id)
	match t.sort:
		"ability":
			hero.feel.unlock(t.id)
			SndBox.play("level_up")
			game.talk(["|%s: %s" % [what.title, what.line]])
		"name":
			SndBox.play("catch")
			game.talk(["Orrin|A torn piece of paper with a name on it: \"%s\". The librarian has a book with a hole." % CasThings.NAMES[int(t.id) - 1]])
		_:
			SndBox.play("catch")
			game.toast(t.id, what.title, what.line)
	if t.id == "heart":
		hero.hp = h.hp_max()
	_dress()


func lord_met(boss: ActBoss) -> void:
	var words: Array = CasWords.LORDS[boss.kind]
	if boss.kind == "host" and h.ending() == "dawn":
		words = CasWords.HOST_NAMED
	game.talk(words, func() -> void:
		CasMusic.play("lord")
		game.say_place(boss.data.title))


func _skill(i: int) -> void:
	match i:
		0: hero.start_mist()
		1: _next_arm()
		2:
			if h.d.sub == "":
				return
			var cost: int = CasArms.THROWN[h.d.sub].cost
			if hero.wax < cost:
				hero.low_wax.emit()
			elif throw_it(h.d.sub):
				hero.wax -= cost


func _threw(id: String) -> void:
	stage.hand.go(id, CasArms.THROWN[id].power)
	stage.hand.caught = func(_id: String) -> void: hero.wax = mini(hero.wax + 1, hero.wax_max)
	SndBox.play("throw", hero.position)


func _next_arm() -> void:
	if h.d.arms.size() < 2:
		return
	h.d.hold = h.d.arms[(h.d.arms.find(h.d.hold) + 1) % h.d.arms.size()]
	_dress()
	SndBox.play("select")
	game.toasts.clear()
	game.toast(h.d.hold, CasArms.ALL[h.d.hold].title)
	game.toasts[0].left = 60


func flask() -> void:
	if h.d.flasks > 0 and hero.hp < h.hp_max() and hero.st != "dead":
		h.d.flasks -= 1
		hero.heal(h.hp_max() / 2)


func use(spot: Dictionary) -> void:
	match spot.sign:
		"s":
			h.rest()
			h.d.chair = h.d.room
			hero.hp = h.d.hp
			hero.wax = h.d.wax
			SndBox.play("heal")
			ActJuice.burst(hero.middle(), 16, Color("#8ad0ff"))
			game.save("house", h.to_dict())
			game.toast("item", "The candle remembers you", "Saved. Health and flasks are full again.")
		"w": _mirrors()
		"l": _librarian()


func _mirrors() -> void:
	var rows: Array = []
	for id: String in h.rooms:
		if not h.rooms[id].find("w").is_empty() and h.visited(id) and id != h.d.room:
			rows.append({"text": h.rooms[id].name, "line": CasWords.ZONES[h.rooms[id].zone], "go": func() -> void:
				game.close_menu()
				SndBox.play("door")
				game.through(func() -> void:
					enter(id, -1, -1)
					came = "w"
					stage.start_at(CasStage.feet(stage.room.find("w")[0]), 1))})
	if rows.is_empty():
		game.talk(["Orrin|A mirror that shows another room. Somewhere there must be a second one."])
		return
	rows.append({"text": "Stay", "go": game.close_menu})
	game.menu = CasMenu.make("Through the glass to", rows, game.close_menu)


func _librarian() -> void:
	if not h.d.met:
		h.d.met = true
		game.talk(CasWords.QUILL_FIRST, _librarian)
		return
	if h.untold() > 0:
		h.tell()
		SndBox.play("level_up")
		game.talk([CasWords.QUILL_NAMES[h.d.told.size() - 1]], _librarian)
		return
	var rows: Array = []
	for i in CasThings.SHELF.size():
		var s := CasThings.SHELF[i]
		var what := CasThings.of(s.id)
		var mine: bool = s.id in h.d.gear
		rows.append({"text": what.title, "icon": s.id, "off": mine or h.d.loan != "", "line": what.line, "value": func() -> String: return ("due %d" % h.d.due if h.d.loan == s.id else "yours") if mine else "%d rooms" % s.due,
			"go": func() -> void:
				h.borrow(i)
				_dress()
				SndBox.play("coin")
				game.close_menu()
				game.toast(s.id, what.title, "%d new rooms until it is yours." % s.due)})
	rows.append({"text": "Any advice?", "go": func() -> void:
		game.close_menu()
		game.talk([CasWords.QUILL_TALK[h.d.seen.size() % CasWords.QUILL_TALK.size()]])})
	rows.append({"text": "Good night", "go": game.close_menu})
	game.menu = CasMenu.make("The lending shelf", rows, game.close_menu)
	game.menu.wide = 220
	if h.d.loan != "":
		game.menu.note = "You still owe %d new rooms for: %s." % [h.d.due, CasThings.of(h.d.loan).title]


func pause_rows() -> Array:
	return [{"text": "What I carry", "go": _bag, "line": "Arms, things to throw, clothes and charms."}]


func _bag() -> void:
	var rows: Array = []
	var row := func(id: String, on: bool, go: Callable) -> void:
		var what := CasThings.of(id)
		var line: String = what.line
		if CasArms.ALL.has(id):
			line = "Reach %d, %d steps, damage %d. %s" % [CasArms.reach(id), CasArms.speed(id), h.harm_out(what.power, false), what.line.get_slice(".", 0) + "."]
		rows.append({"text": what.title, "icon": id, "line": line, "value": func() -> String: return "in use" if on else "", "go": func() -> void:
			go.call()
			_dress()
			var i := game.menu.i
			_bag()
			game.menu.i = i})
	for id: String in h.d.arms:
		row.call(id, h.d.hold == id, func() -> void: h.d.hold = id)
	for id: String in h.d.subs:
		row.call(id, h.d.sub == id, func() -> void: h.d.sub = id)
	for id: String in h.d.gear:
		row.call(id, id in [h.d.coat, h.d.charm], func() -> void: h.wear(id))
	rows.append({"text": "Back", "go": game.open_pause})
	game.menu = CasMenu.make("What I carry", rows, game.open_pause)
	game.menu.wide = 236


func lost() -> void:
	h.d.falls += 1
	game.menu = CasMenu.make(CasWords.LOST[h.d.falls % 3], [
		{"text": "Wake up in the chair", "line": "You keep what you found.", "go": func() -> void:
			game.close_menu()
			game.through(func() -> void:
				dead_t = 0
				h.rest()
				hero.revive(Vector2.ZERO)
				hero.hp = h.hp_max()
				hero.wax = h.d.wax
				wake())},
		{"text": "Leave for the title", "go": func() -> void: game.through(game.to_title)}])


func finish() -> void:
	var how := h.ending()
	h.d.ending = how
	var best: Dictionary = game.saved.get("house_best", {})
	var mine := {"percent": h.percent(), "steps": h.d.steps, "ending": how}
	if best.is_empty() or mine.percent > int(best.percent) or (mine.percent == int(best.percent) and mine.steps < int(best.steps)):
		game.save("house_best", mine)
	game.finish(how, ["%d %% of the house seen" % h.percent(), "Time %s" % CasHud.clock_text(h.d.steps), "Level %d, %d foes, %d falls" % [h.d.level, h.d.kills, h.d.falls]])


func goal() -> Dictionary:
	return h.goal()


func _skills() -> int:
	return h.skills()


func route(to: Dictionary) -> Dictionary:
	return CasRoute.next(h.rooms, h.grid, stage.room.id, came, to.room, to.sign, h.skills())


func draw_hud(on: CanvasItem) -> void:
	CasHud.house(self, on)


func draw_map(on: CanvasItem) -> void:
	CasMapView.house(h, on, game.clock)
