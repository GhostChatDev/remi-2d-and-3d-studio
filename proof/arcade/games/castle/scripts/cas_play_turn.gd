class_name CasPlayTurn
extends CasPlay
## The Turning House: a run through three floors laid anew by a seed. Connects CasTurn to the stage and the menus.

const LAST_STEPS: int = 150
const SHOT_OF: Dictionary = {"fire": "oil", "note": "bell"}

var t: CasTurn
var _win_t: int = 0


func begin(g: CasGame, seed_wanted: int, step_: int) -> void:
	setup(g, "runner")
	t = CasTurn.begin(seed_wanted, step_, CasTurn.meta_from(g.saved.get("turn", {})))
	_dress()
	hero.hp = t.hp_max()
	hero.wax_max = 0
	_floor()


func _dress() -> void:
	hero.feel.max_hp = t.hp_max()
	hero.arms = [t.arms[0].id, t.arms[1].get("id", "")] as Array[String]
	hero.take_hand(hero.hand if hero.arms[hero.hand] != "" else 0)


func _floor() -> void:
	enter(t.plan.order[0], -1, -1)
	stage.start_at(CasStage.feet(stage.room.find("P")[0]), 1)
	game.say_place(CasWords.FLOORS[t.floor_i])


func enter(id: String, side: int, k: int) -> void:
	t.enter(id)
	var r: CasRooms.Room = t.plan.rooms[id]
	var foes: Array = []
	for i in t.plan.foes[id].size():
		if not t.gone.has("%s:foe:%d" % [id, i]):
			foes.append(t.plan.foes[id][i])
	var things: Array[Dictionary] = []
	for cell in r.find("K"):
		if not t.gone.has(id + ":key"):
			things.append({"key": id + ":key", "id": "key", "cell": cell, "sort": "item"})
	new_stage(r, _zone(), [], foes, things, Vector2(t.foe_health(), t.foe_harm()))
	var n := 0
	for foe in stage.actors.get_children():
		if foe is CasFoe:
			while t.gone.has("%s:foe:%d" % [id, n]):
				n += 1
			foe.set_meta("place", "%s:foe:%d" % [id, n])
			n += 1
	_furnish(id, r)
	if r.zone == "lord" and not t.gone.has("lord"):
		stage.add_lord(CasFoes.FLOORS[t.floor_i].lord, Vector2(t.foe_health() * 1.15, t.foe_harm()))
		SndBox.stop_music(1.0)
	else:
		CasMusic.play("rest" if r.zone == "shop" else _zone())
	if k >= 0:
		stage.start_at(CasRooms.door_place(r, side, k), -side)


func _zone() -> String:
	return CasFoes.FLOORS[t.floor_i].zone


## Goods, chests, presents and the lock, as this run left them.
func _furnish(id: String, r: CasRooms.Room) -> void:
	var loot: Array = t.plan.loot[id]
	var n := 0
	if r.zone == "start":
		for i in loot.size():
			var at := CasStage.feet(r.find("P")[0]) + Vector2(52 + i * 34, 0)
			stage.spots.append({"sign": "S", "at": at, "i": i, "item": loot[i], "price": 0, "key": "%s:gift:%d" % [id, i], "done": t.gone.has("%s:gift:%d" % [id, i])})
	for s in stage.spots:
		if s.has("key"):
			continue
		s["key"] = "%s:%s:%d" % [id, s.sign, s.i]
		s["done"] = t.gone.has(s.key)
		if s.sign in ["T", "S"]:
			s["item"] = loot[n]
			s["price"] = t.price(loot[n]) if s.sign == "S" else 0
			n += 1
	if not r.find("D").is_empty() and not t.gone.has("lock"):
		stage.shut(1, 0)


func step() -> void:
	super()
	if dead_t > 0:
		return
	t.steps += 1
	t.hp = hero.hp
	for i in 2:
		t.rest[i] = maxi(t.rest[i] - 1, 0)
	if _win_t > 0:
		_win_t += 1
		if _win_t == LAST_STEPS:
			_ledger(true)
	if t.key and not stage.gates.is_empty() and stage.room.zone == "ante" and hero.position.x > stage.room.size.x * 320 - 60:
		t.gone["lock"] = true
		t.key = false
		stage.open_gates()
		SndBox.play("door")


func leave(side: int, k: int) -> void:
	var to := CasRooms.behind(t.plan.rooms, t.plan.grid, stage.room, side, k)
	if to.is_empty():
		if stage.room.zone == "lord" and side > 0 and t.floor_i < 2:
			_ledger()
		else:
			stage.over = false
		return
	SndBox.play("step")
	game.through(func() -> void: enter(to.id, -side, to.k))


# ---- fighting

func _hand_of(name_: String) -> int:
	var id: String = SHOT_OF.get(name_, name_)
	for i in 2:
		if t.skills[i].get("id", "") == id:
			return 2 + i
	return hero.hand


func harm_out(foe: ActFoe, hit: Dictionary) -> void:
	var pains: CasPains = stage.pains.get(foe)
	if pains == null:
		return
	var hand := _hand_of(hit.name)
	var state := pains.state(hit.get("dir", 1))
	hit.damage = t.harm_out(hit.base, hand, state)
	if state.behind:
		ActJuice.burst(foe.middle(), 5, Color("#ffd860"))
	for id: String in t.item_of(hand).get("affixes", []):
		match CasAffix.ALL[id].get("puts", ""):
			"hunger":
				if hero.lost > 0:
					hero.heal(mini(hero.lost, ceili(hit.base * hero.feel.regain_part)))
			"": pass
			var what: pains.put(what, hit.damage)
	if hit.name == "fire":
		pains.put("burn", hit.damage)
	elif hit.name == "note":
		pains.freeze()


func beaten(foe: ActFoe) -> void:
	var lord := foe is ActBoss
	t.beat(lord)
	if lord:
		stage.spill("coin", foe.middle(), 15, 5)
	else:
		stage.spill("coin", foe.middle(), clampi(int(foe.data.exp) / 5, 1, 4), 3)
	if foe.has_meta("place"):
		t.gone[foe.get_meta("place")] = true
	if lord:
		t.gone["lord"] = true
		if t.floor_i == 2:
			_win_t = 1
		else:
			stage.open_gates()
			game.toast("item", CasWords.AFTER[foe.kind], "The stairs are behind the far door.")
		SndBox.stop_music(0.5)


func candle_out(at: Vector2) -> void:
	stage.spill("coin", at, 1 + stage.candles % 2)


func picked(drop: Dictionary) -> void:
	t.coins += int(drop.worth)
	SndBox.play("coin", hero.position, 0.2)


func took(thing: Dictionary) -> void:
	t.gone[thing.key] = true
	t.key = true
	SndBox.play("catch")
	game.toast("key", "The key", "It fits the locked hall.")


func lord_met(boss: ActBoss) -> void:
	CasMusic.play("lord")
	game.say_place(boss.data.title)


func _skill(i: int) -> void:
	if i == 2:                     # no second arm yet
		return
	if t.skills[i].is_empty() or t.rest[i] > 0:
		return
	if throw_it(t.skills[i].id):
		t.rest[i] = t.skill_rest(i)


func _threw(id: String) -> void:
	stage.hand.go(id, CasArms.THROWN[id].power * 2)
	stage.hand.caught = func(what: String) -> void:
		for i in 2:
			if t.skills[i].get("id", "") == what:
				t.rest[i] /= 2
	SndBox.play("throw", hero.position)


func flask() -> void:
	t.hp = hero.hp
	var n := t.drink()
	if n > 0:
		hero.heal(n)


# ---- places

func use(spot: Dictionary) -> void:
	match spot.sign:
		"H":
			hero.heal(t.hp_max())
			t.flasks = mini(t.flasks + 1, CasTurn.STEPS[t.step].flasks)
			_done(spot)
		"A": _altar(spot)
		"T", "S": _offer(spot)


func _done(spot: Dictionary) -> void:
	spot.done = true
	t.gone[spot.key] = true
	game.close_menu()


func _altar(spot: Dictionary) -> void:
	var rows: Array = []
	for id: String in CasTurn.SCROLLS:
		var words: String = CasTurn.SCROLLS[id]
		rows.append({"text": words.get_slice(":", 0), "value": func() -> String: return words.get_slice(": ", 1), "go": func() -> void:
			t.hp = hero.hp
			t.read_scroll(id)
			_dress()
			hero.hp = t.hp
			SndBox.play("level_up")
			ActJuice.burst(hero.middle(), 18, Color("#ffe27a"))
			_done(spot)})
	rows.append({"text": "Later", "go": game.close_menu})
	game.menu = CasMenu.make("One scroll, one wish", rows, game.close_menu)
	game.menu.wide = 230


## Takes a thing from a chest or a trader: into the free hand, or in the place of what you have.
func _offer(spot: Dictionary) -> void:
	var item: Dictionary = spot.item
	var arm := CasArms.ALL.has(item.id)
	var list := t.arms if arm else t.skills
	var rows: Array = []
	var too_dear: bool = spot.price > t.coins
	for i in 2:
		if i == 1 and list[0].is_empty():
			continue
		var there := list[i]
		rows.append({"text": ("Take it as %s" % ["X", "V"][i] if arm else "Take it as %s" % ["F", "G"][i]), "off": too_dear, "value": func() -> String: return "for " + CasAffix.title(there) if not there.is_empty() else "free hand",
			"line": _facts(there) if not there.is_empty() else "", "go": func() -> void:
				t.coins -= spot.price
				list[i] = item
				if not arm:
					t.rest[i] = 0
				_dress()
				SndBox.play("catch")
				_done(spot)
				game.toast(item.id, CasAffix.title(item))})
	rows.append({"text": "Leave it", "go": game.close_menu})
	game.menu = CasMenu.make(CasAffix.title(item) + ("   %d coins" % spot.price if spot.price > 0 else ""), rows, game.close_menu)
	game.menu.note = _facts(item) + (" You have %d coins." % t.coins if spot.price > 0 else "")
	game.menu.wide = 268


static func _facts(item: Dictionary) -> String:
	var k := CasAffix.strength(item)
	var out := ""
	if CasArms.ALL.has(item.id):
		out = "Damage %d, reach %d, %d steps." % [roundi(CasArms.ALL[item.id].power * k), CasArms.reach(item.id), roundi(CasArms.speed(item.id) * CasArms.RUN_PACE)]
	elif item.id == "guard":
		out = CasArms.THROWN.guard.line
	else:
		out = "Damage %d, ready every %.1f s." % [roundi(CasArms.THROWN[item.id].power * 2 * k), CasArms.THROWN[item.id].rest / 60.0]
	for id: String in item.affixes:
		out += " " + CasAffix.ALL[id].line
	return out


## Between two floors: cinders become things that stay.
func _ledger(last: bool = false) -> void:
	var rows: Array = []
	for i in CasTurn.LEDGER.size():
		var e := CasTurn.LEDGER[i]
		if t.has(e.id):
			continue
		rows.append({"text": e.title, "line": e.line, "off": not t.can_buy(i), "value": func() -> String: return str(e.price), "go": func() -> void:
			t.buy(i)
			SndBox.play("coin")
			game.save("turn", t.meta)
			_ledger(last)})
	rows.push_front({"text": "Out into the morning" if last else "Up the turning stairs", "line": "" if last else "What is not spent here is lost when you fall.", "go": func() -> void:
		game.close_menu()
		if last:
			_won()
			return
		game.through(func() -> void:
			t.go_floor(t.floor_i + 1)
			hero.heal(t.hp_max() / 3)
			_floor())})
	game.menu = CasMenu.make("The house keeps books", rows)
	game.menu.note = "You carry %d cinders. What you buy stays for all runs." % t.cinders
	game.menu.wide = 240
	SndBox.play("door")


func pause_rows() -> Array:
	return [{"text": "What I carry", "go": _bag, "line": "Seed %d, %s." % [t.seed_, CasTurn.STEPS[t.step].title]}]


func _bag() -> void:
	var rows: Array = []
	for i in 4:
		var item := t.item_of(i)
		if not item.is_empty():
			rows.append({"text": CasAffix.title(item), "icon": item.id, "line": _facts(item), "value": func() -> String: return ["X", "V", "F", "G"][i], "go": game.open_pause})
	rows.append({"text": "Back", "go": game.open_pause})
	game.menu = CasMenu.make("Might %d   Wit %d   Life %d" % [t.might, t.wit, t.life], rows, game.open_pause)
	game.menu.wide = 262


# ---- the end

func lost() -> void:
	t.finish(false)
	game.save("turn", t.meta)
	game.menu = CasMenu.make(CasWords.LOST[t.kills % 3], [
		{"text": "Turn the house again", "line": "A new seed, the same step.", "go": func() -> void: game.start_turn(randi() % 1000000, t.step)},
		{"text": "The same house again", "line": "Seed %d." % t.seed_, "go": func() -> void: game.start_turn(t.seed_, t.step)},
		{"text": "Leave for the title", "go": func() -> void: game.through(game.to_title)}])
	game.menu.note = "%s, %d foes, %s. %d cinders went out with you." % [CasWords.FLOORS[t.floor_i].get_slice(":", 0), t.kills, CasHud.clock_text(t.steps), t.cinders]
	game.menu.wide = 230


func _won() -> void:
	t.finish(true)
	game.save("turn", t.meta)
	game.finish("night", ["%s, seed %d" % [CasTurn.STEPS[t.step].title, t.seed_], "Time %s" % CasHud.clock_text(t.steps), "%d foes" % t.kills])


func goal() -> Dictionary:
	if t.gone.has("lord"):
		return {"text": "On to the next floor", "room": t.plan.first("lord")}
	if t.gone.has("lock"):
		return {"text": "Beat " + CasFoes.LORDS[CasFoes.FLOORS[t.floor_i].lord].title, "room": t.plan.first("lord")}
	return {"text": "Open the locked hall", "room": t.plan.first("ante")} if t.key else {"text": "Find the key", "room": ""}


func route(to: Dictionary) -> Dictionary:
	return CasRoute.next(t.plan.rooms, t.plan.grid, stage.room.id, "", to.room, "", -1)


func draw_hud(on: CanvasItem) -> void:
	CasHud.turn(self, on)


func draw_map(on: CanvasItem) -> void:
	CasMapView.turn(t, on, game.clock)
