class_name MurBattle
extends RefCounted
## The battle on the screen. MonBattle decides everything; this class shows its events one after another
## (words, movements, bars that run down) and asks the player what to do. MurBattleView draws it.

const FOE_AT := Vector2(154, 8)
const MY_AT := Vector2(14, 48)
const AUTO_STEPS: Array[int] = [70, 46, 26, 1]     # how long a message stays, by text speed
const SHOW_STEPS: int = 34
const SLIDE_STEPS: int = 30
const MAIN: Array[String] = ["fight", "sing", "bag", "team", "run"]

var game: MurGame
var fight: MonBattle
var trainer: String = ""
var then: Callable
var ask: String = ""             # "main", "moves", "songs", "reeds"; "" while something is shown
var at: Dictionary = {"main": 0, "moves": 0, "songs": 0, "reeds": 0}
var look: String = "field"
var _todo: Array[Dictionary] = []
var _now: Dictionary = {}
var _text: PackedStringArray = []
var _typed: float = 0.0
var _hold: int = 0
var _t: int = 0                  # steps since the event began
var _frame: int = 0
var _seen: Array[Dictionary] = [{}, {}]   # what the picture believes: {"kind", "hp", "to", "max", "level", "status", "in", "exp"}
var _notes: Array[bool] = []
var _reed: String = ""
var _last_move: String = ""
var _after_end: bool = false


func _init(owner: MurGame, battle: MonBattle, trainer_id: String, when_done: Callable) -> void:
	game = owner
	fight = battle
	trainer = trainer_id
	then = when_done
	look = MurTiles.set_of(game.world.map)
	var foe := fight.sides[1].beast()
	game.team.seen[foe.kind] = true
	_seen[1] = _belief(foe)
	if fight.wild:
		_todo.append({"id": "say", "text": _ui("t_wild", [_plain(foe.kind)])})
		_todo.append({"id": "mood", "who": 1, "mood": fight.mood})
	else:
		_todo.append({"id": "say", "text": _ui("t_trainer", [_trainer()])})
		_todo.append(_sent(1, true))
	_todo.append(_sent(0, true))


func _belief(b: MonBeast) -> Dictionary:
	return {"kind": b.kind, "hp": float(b.hp), "to": b.hp, "max": b.max_hp(), "level": b.level, "status": b.status, "in": 0, "gone": 0, "exp": _share(b)}


static func _share(b: MonBeast) -> float:
	var from := MonData.exp_for(b.level)
	return clampf(float(b.points - from) / (MonData.exp_for(b.level + 1) - from), 0.0, 1.0)


func _sent(who: int, begins: bool = false) -> Dictionary:
	var b := fight.sides[who].beast()
	return {"id": "send", "who": who, "to": fight.sides[who].active, "kind": b.kind, "hp": b.hp, "max": b.max_hp(), "level": b.level, "status": b.status, "begins": begins}


func _ui(id: String, fill: Array = []) -> String:
	return game.book.ui(id, fill)


func _plain(kind: String) -> String:
	return game.book.name_of("creature", kind)


func _trainer() -> String:
	return game.book.name_of("trainer", trainer) if trainer != "" else ""


## "Fernip", "Wild Fernip" or "Bram's Fernip"
func _name(who: int) -> String:
	var kind: String = _seen[who].get("kind", fight.sides[who].beast().kind)
	if who == 0:
		return _plain(kind)
	return _ui("t_foe_wild", [_plain(kind)]) if fight.wild else _ui("t_foe_owned", [_plain(kind), _trainer()])


# ---------------------------------------------------------------- one step

func step(pressed: int, held: int) -> void:
	_frame += 1
	for who in 2:
		if not _seen[who].is_empty():
			_seen[who]["in"] = mini(SLIDE_STEPS, _seen[who]["in"] + 1)
	if ask != "":
		_ask(pressed)
		return
	if not _now.is_empty():
		_t += 1
		if _show(pressed, held):
			return
		_now = {}
	if not _todo.is_empty():
		_begin(_todo.pop_front())
		return
	_decide()


## Nothing left to show: who has to do something?
func _decide() -> void:
	if fight.phase == MonBattle.Phase.OVER:
		if not _after_end:
			_after_end = true
			_finish()
			return
		game.battle_over(then)
	elif fight.needs_new(1):
		_todo.append_array(fight.replace(1, MonAi.next_one(fight, 1, _strength())))
	elif fight.needs_new(0):
		game.menu.pick_beast("t_choose_next", func(n: int) -> void:
			if fight.can_choose(0, {"do": "switch", "to": n}):
				_todo.append_array(fight.replace(0, n))
			else:
				game.box.say(_ui("is_down", [_plain(game.team.party[n].kind)])), true)
	else:
		ask = "main"


func _strength() -> int:
	return int(game.book.trainers[trainer].ai) if trainer != "" else MonAi.RANDOM


## Money, evolutions and the last words after the battle itself.
func _finish() -> void:
	if fight.winner == 0:
		if trainer != "" and not fight.soothe:
			_todo.append({"id": "say", "text": _ui("t_won", [_trainer()])})
			var prize := int(game.book.trainers[trainer].money)
			if prize > 0:
				game.team.earn(prize)
				_todo.append({"id": "say", "text": _ui("t_money", [prize])})
		if fight.caught != null and game.team.party.size() >= MonTeam.PARTY_MAX:
			_todo.append({"id": "say", "text": _ui("t_to_box", [_plain(fight.caught.kind)])})
	for n in game.team.party.size():
		var b := game.team.party[n]
		if b.alive() and b.ready_for() != "":
			_todo.append({"id": "evolve", "who": 0, "to": n, "from": b.kind, "kind": b.ready_for()})


# ---------------------------------------------------------------- choosing

func _ask(pressed: int) -> void:
	var list := options()
	if ask == "main":
		var n: int = at.main
		if pressed & MurPad.LEFT and n % 3 > 0 or pressed & MurPad.RIGHT and n % 3 < 2 and n < 4:
			at.main += 1 if pressed & MurPad.RIGHT else -1
			MurUi.sound("select")
		elif pressed & (MurPad.UP | MurPad.DOWN):
			at.main = clampi(n + 3 if pressed & MurPad.DOWN else n - 3, 0, 4) if (n < 3) == (pressed & MurPad.DOWN != 0) else n
			MurUi.sound("select")
	else:
		at[ask] = MurUi.move(mini(at[ask], list.size() - 1), list.size(), pressed)
	if pressed & MurPad.B and ask != "main":
		ask = "main"
		MurUi.sound("menu")
	elif pressed & MurPad.A:
		MurUi.sound("menu")
		_picked(list[at[ask]])


## The lines of the open question.
func options() -> Array:
	match ask:
		"main":
			return MAIN
		"moves":
			return fight.sides[0].beast().moves.map(func(m: Dictionary) -> String: return m.id)
		"songs":
			return game.book.rules.songs.keys()
		"reeds":
			return ["reed", "silver_reed"].filter(func(r: String) -> bool: return game.team.count(r) > 0)
	return []


func _picked(what: String) -> void:
	match ask:
		"main":
			_picked_main(what)
		"moves":
			if fight.can_choose(0, {"do": "move", "slot": at.moves}):
				_play({"do": "move", "slot": at.moves})
			else:
				game.box.say(_ui("no_breath"))
		"reeds":
			_reed = what
			ask = "songs"
		"songs":
			if not fight.soothe:
				game.team.give(_reed, -1)
			_play({"do": "sing", "reed": _reed, "song": what})


func _picked_main(what: String) -> void:
	match what:
		"fight":
			at.moves = mini(at.moves, fight.sides[0].beast().moves.size() - 1)
			if fight.out_of_breath(0):
				_play({"do": "move", "slot": 0})
			else:
				ask = "moves"
		"sing":
			var reeds := ["reed", "silver_reed"].filter(func(r: String) -> bool: return game.team.count(r) > 0)
			if not fight.wild:
				game.box.say(_ui("no_wild_song"))
			elif fight.soothe:
				ask = "songs"
			elif reeds.is_empty():
				game.box.say(_ui("no_reed"))
			else:
				_reed = reeds[0]
				ask = "songs" if reeds.size() == 1 else "reeds"
		"bag":
			game.menu.pick_item(["heal", "cure", "revive", "breath"], func(item: String) -> void:
				game.menu.pick_beast("team_use", func(n: int) -> void: _use(item, n)))
		"team":
			game.menu.pick_beast("team", func(n: int) -> void:
				if fight.can_choose(0, {"do": "switch", "to": n}):
					_play({"do": "switch", "to": n})
				else:
					game.box.say(_ui("is_out" if n == fight.sides[0].active else "is_down", [_plain(game.team.party[n].kind)])))
		"run":
			if fight.can_choose(0, {"do": "run"}):
				_play({"do": "run"})
			else:
				game.box.say(_ui("soothe_no_bag_run" if fight.soothe else "no_run"))


func _use(item: String, n: int) -> void:
	var copy := MonBeast.from_dict(game.book.rules, game.team.party[n].to_dict())
	if copy.use(item):
		game.team.give(item, -1)
		_play({"do": "item", "item": item, "to": n})
	else:
		game.box.say(_ui("no_use"))


func _play(choice: Dictionary) -> void:
	ask = ""
	_todo.append_array(fight.turn(choice, MonAi.choose(fight, 1, _strength())))


# ---------------------------------------------------------------- showing

func _message(e: Dictionary) -> String:
	var who: int = e.get("who", 0)
	var name := _name(who)
	match e.id:
		"say":
			return e.text
		"send":
			if who == 1:
				return _ui("t_trainer_send", [_trainer(), _plain(e.kind)])
			return _ui("t_go", [_plain(e.kind)])
		"recall":
			return _ui("t_back", [_plain(e.kind)]) if who == 0 else ""
		"move":
			return _ui("t_used", [name, game.book.name_of("move", e.move)])
		"damage":
			var out := ""
			if int(e.quarters) > MonData.EVEN:
				out = _ui("t_double")
			elif int(e.quarters) < MonData.EVEN:
				out = _ui("t_half")
			return (out + " " + _ui("t_crit")).strip_edges() if e.crit else out
		"miss", "fall", "asleep", "wake", "stuck", "flinch", "no_effect", "recoil", "run", "run_fail", "mend":
			return _ui("t_" + e.id, [name])
		"status":
			return _ui("t_" + e.status, [name])
		"ache":
			return _ui("t_ache_" + e.status, [name])
		"stage":
			return _ui("t_no_more" if int(e.by) == 0 else ("t_up" if e.up else "t_down"), [name, _ui("stat_" + e.stat)])
		"item":
			return _ui("t_item" if who == 0 else "t_foe_item", [game.book.name_of("item", e.item), _trainer()])
		"sing":
			return _ui("t_sing", [game.book.name_of("song", e.song)]) + " " + _ui("t_fits" if e.fits else "t_misfits")
		"not_caught":
			return _ui("t_not_caught_%d" % int(e.n))
		"caught":
			return _ui("t_caught", [_plain(e.kind)])
		"trust":
			return _ui("t_trust_up" if e.fits else "t_trust_down", [int(e.trust)])
		"mood":
			return _ui("mood_" + e.mood)
		"points":
			return _ui("t_points", [_plain(game.team.party[e.to].kind), int(e.amount)])
		"level":
			return _ui("t_level", [_plain(game.team.party[e.to].kind), int(e.level)])
		"learned":
			return _ui("t_learned", [_plain(game.team.party[e.to].kind), game.book.name_of("move", e.move)])
		"evolve":
			return _ui("t_evolving", [_plain(e.from)])
		"evolved":
			return _ui("t_evolved", [_plain(e.from), _plain(e.kind)])
		"end":
			return _ui("t_soothed") if e.how == "soothed" else ""
	return ""


func _begin(e: Dictionary) -> void:
	_now = e
	_t = 0
	_hold = 0
	var words := _message(e)
	if words != "" or not e.id in ["damage", "note", "recall", "end"]:
		_text = MurFont.wrap(words, 216)
		_typed = 0.0
	var who: int = e.get("who", 0)
	match e.id:
		"send":
			var b := fight.sides[who].party[e.to]
			_seen[who] = _belief(b)
			_seen[who].merge({"hp": float(e.hp), "to": e.hp, "max": e.max, "level": e.level, "status": e.status}, true)
			if who == 1:
				game.team.seen[e.kind] = true
			MurUi.sound("door")
		"recall", "fall":
			_seen[who]["gone"] = 1
			if e.id == "fall":
				MurUi.sound("ko")
		"move":
			_last_move = e.move
		"damage", "ache", "recoil", "mend":
			_seen[who].to = e.hp
			if e.id == "mend":
				MurUi.sound("heal")
			else:
				MurUi.sound("hit_light" if e.id != "damage" or int(e.quarters) < 4 else ("hit_heavy" if int(e.quarters) > 4 or e.crit else "hit_mid"))
		"item":
			if int(e.to) == fight.sides[who].active:
				_seen[who].to = e.hp
				_seen[who].status = fight.sides[who].party[e.to].status
			MurUi.sound("heal")
		"status":
			_seen[who].status = e.status
		"wake":
			_seen[who].status = ""
		"sing":
			_notes = []
		"note":
			_notes.append(e.holds)
			MurUi.sound("select" if e.holds else "hit_light")
		"trust":
			_notes = []
			for n in int(e.trust):
				_notes.append(true)
		"caught":
			MurUi.sound("catch")
		"level":
			MurUi.sound("level_up")
			if int(e.to) == fight.sides[0].active:
				_seen[0].merge({"level": e.level, "max": e.max, "to": e.hp, "hp": float(e.hp), "exp": 0.0}, true)
		"evolved":
			MurUi.sound("level_up")
		"learn_full":
			_learn_full(e)
		"not_caught":
			_seen[1]["gone"] = 0


## Shows the event a little longer? A or a full window of time ends it.
func _show(pressed: int, held: int) -> bool:
	var e := _now
	var fast: bool = not game.options.show
	var length := 0
	for line in _text:
		length += line.length()
	_typed += MurBox.SPEEDS[game.options.text] * (MurBox.HOLD_FACTOR if held & (MurPad.A | MurPad.B) else 1.0)
	var bars := false
	for s in _seen:
		if not s.is_empty() and s.hp != float(s.to):
			s.hp = move_toward(s.hp, float(s.to), 999.0 if fast else maxf(s.max / 60.0, 0.25))
			bars = true
	if e.id == "points" and int(e.to) == fight.sides[0].active:
		var goal := _share(game.team.party[e.to]) if not _levels_follow(e) else 1.0
		if _seen[0].exp < goal:
			_seen[0].exp = goal if fast else minf(goal, _seen[0].exp + 0.02)
			bars = true
	var least := 0
	if not fast:
		least = {"move": SHOW_STEPS, "send": SLIDE_STEPS, "fall": 26, "recall": 14, "damage": 18, "note": 24, "sing": 40, "caught": 50, "evolve": 150, "trust": 30, "status": 16, "stage": 20}.get(e.id, 0)
	if bars or _t < least:
		return true
	if e.id == "evolve":
		_grow(e)
		return false
	if _typed < length:
		return true
	if e.id in ["damage", "note", "recall", "end", "learn_full"] and _message(e) == "":
		return false
	_hold += 1
	return _hold < AUTO_STEPS[game.options.text] and pressed & (MurPad.A | MurPad.B) == 0


func _levels_follow(e: Dictionary) -> bool:
	return _todo.any(func(o: Dictionary) -> bool: return o.id == "level" and o.to == e.to)


func _grow(e: Dictionary) -> void:
	var b := game.team.party[e.to]
	var news := b.evolve()
	game.team.seen[b.kind] = true
	game.team.owned[b.kind] = true
	if int(e.to) == fight.sides[0].active:
		_seen[0] = _belief(b)
		_seen[0]["in"] = SLIDE_STEPS
	_todo.push_front({"id": "evolved", "who": 0, "to": e.to, "from": e.from, "kind": b.kind})
	for n in news:
		n["to"] = e.to
		_todo.append(n)


## Four moves are known: yes or no, then which one goes.
func _learn_full(e: Dictionary) -> void:
	var b := game.team.party[e.to]
	var new_name := game.book.name_of("move", e.move)
	var no := func() -> void: game.box.say(_ui("t_not_learned", [_plain(b.kind), new_name]))
	game.ask(_ui("t_full", [_plain(b.kind), new_name]), [_ui("yes"), _ui("no")], func(n: int) -> void:
		if n != 0:
			no.call()
			return
		var list: Array = b.moves.map(func(m: Dictionary) -> String: return game.book.name_of("move", m.id))
		list.append(_ui("back"))
		game.ask(_ui("t_forget_what", [_plain(b.kind)]), list, func(k: int) -> void:
			if k >= b.moves.size():
				no.call()
				return
			var old := game.book.name_of("move", b.moves[k].id)
			b.learn(e.move, k)
			game.box.say(_ui("t_forgot", [_plain(b.kind), old, new_name]))))
