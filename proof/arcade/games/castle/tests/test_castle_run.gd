extends TestKit
## A bot plays a whole night in the Turning House with the keyboard: title, seed, three floors, three lords, the end.

const TRACE: bool = false
const SEED: String = "61"
const LIMIT: int = 35000          # steps

var game: CasGame
var bot: CasBot


func run() -> void:
	CasSave.path = "user://castle_test_run.json"
	CasSave.forget()
	seed(7)
	game = load("res://games/castle/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)
	check(game.title != null and game.menu != null, "the title is there")
	bot = CasBot.new(game, "runner")
	bot.want_row = _row
	game.title.step_i = 0
	await _type_seed(OS.get_environment("SEED") if OS.has_environment("SEED") else SEED)
	var last := ""
	var from := 0
	var floors := {}
	while bot.steps < int(OS.get_environment("MAX") if OS.has_environment("MAX") else str(LIMIT)) and game.saved.get("turn", {}).get("wins", 0) == 0 and int(game.saved.get("turn", {}).get("runs", 0)) < 6:
		bot.step()
		await physics_frame
		var p := game.play as CasPlayTurn
		if p == null or game._fade != 0 or not is_instance_valid(p.stage):
			continue
		floors[p.t.floor_i] = true
		if OS.has_environment("SEE") and bot.steps >= int(OS.get_environment("SEE")) and bot.steps < int(OS.get_environment("SEE")) + 400 and bot.steps % 8 == 0:
			var f := bot._near()
			print("%d %s %s %s keys %d edge %s goal %s foe %s" % [bot.steps, p.t.room, p.hero.position.round(), p.hero.st, bot._held, bot._edge, bot.goals, [f.kind, f.position.round(), f.st, f.t] if f else null])
		if p.t.room != last:
			if TRACE:
				print("%6d floor %d %s hp %d/%d flasks %d coins %d key %s arms %s run %s" % [bot.steps, p.t.floor_i, p.t.room, p.hero.hp, p.hero.feel.max_hp, p.t.flasks, p.t.coins, p.t.key, p.hero.arms, game.saved.get("turn", {}).get("runs", 0)])
			last = p.t.room
			from = bot.steps
			bot._edge = {}
			_goals(p)
		elif bot.goals.is_empty():
			_goals(p)
		if bot.steps - from > 60 * 100:
			print("stuck in %s at %s, goal %s, edge %s, state %s" % [last, p.hero.position, bot.goals, bot._edge, p.hero.st])
			print(p.stage.near_spot(), game.menu, game.quiet(), p._up_before, game.toasts.size(), p.stage.spots.map(func(x: Dictionary) -> String: return "%s %s" % [x.key, x.done]))
			break
	var meta: Dictionary = game.saved.get("turn", {})
	print("steps %d, runs %s, floors %s, moves %d, off %d, log %s" % [bot.steps, meta.get("runs"), floors.keys(), bot.moves, bot.tricks, bot.log.slice(0, 5)])
	check(meta.get("wins", 0) == 1, "the bot finished a night")
	check(floors.size() == 3, "it saw three floors")
	check(bot.unseen.is_empty(), "the hero is in the picture in every step (%d steps not: %s)" % [bot.unseen.size(), bot.unseen.slice(0, 2)])
	bot.send(0)
	game.queue_free()
	await frames(3)
	CasSave.forget()


## Down to "The Turning House", down to its seed, away with the old one, a new one typed in, up to "Go in".
func _type_seed(text: String) -> void:
	for key: Key in [KEY_DOWN, KEY_Z]:
		await _key(key)
	await frames(8)
	for key: Key in [KEY_DOWN, KEY_DOWN]:
		await _key(key)
	for i in 8:
		await _key(KEY_BACKSPACE)
	for c in text:
		await _key(OS.find_keycode_from_string(c), c.unicode_at(0))
	check(game.title.seed_text == text, "the typed seed is taken: " + game.title.seed_text)
	for key: Key in [KEY_UP, KEY_UP]:
		await _key(key)


func _key(key: Key, letter: int = 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.unicode = letter
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


## Where to go next on this floor: presents and good places near the way, the key, the lock, the lord, the stairs.
func _goals(p: CasPlayTurn) -> void:
	var t := p.t
	bot.goals = []
	for s in p.stage.spots:
		if not s.done and (s.sign in ["T", "A"] or s.sign == "S" and s.price <= t.coins and s.price == 0 or s.sign == "H" and p.hero.hp < t.hp_max() * 0.8):
			bot.goals.append([t.room, bot.cell_of(s.at), "use"])
			return
	var lord := t.plan.first("lord")
	if t.gone.has("lord"):
		bot.goals.append([lord, bot.reach_of(lord).door(1, 0), "walk_right"])
	elif t.key or t.gone.has("lock"):
		bot.goals.append([lord, "B"])
	else:
		var chest := t.plan.first("treasure")
		if t.floor_i == 0 and not t.seen.has(chest):
			bot.goals.append([chest, "T"])
		else:
			bot.goals.append([t.plan.first("key"), "K"])


func _row(m: CasMenu) -> int:
	for i in m.rows.size():
		var text: String = m.rows[i].text
		if game.title != null and m.bare and text == "The Turning House" or text in ["Go in", "Life", "Up the turning stairs", "Out into the morning", "Turn the house again"]:
			return i
	if m.rows[0].text.begins_with("Take it"):
		return mini(1, m.rows.size() - 2) if m.rows.size() > 2 and "free" in m.rows[1].value.call() else (m.rows.size() - 1 if m.rows[0].off else 0)
	return 0
