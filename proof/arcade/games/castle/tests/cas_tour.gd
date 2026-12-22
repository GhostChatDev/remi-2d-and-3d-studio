class_name CasTour
extends TestKit
## The bot walks a way through the House with the keyboard. The two halves of the game are two tests, so each stays short.
## SEE=<step> prints 400 steps of its thoughts, TRACE=1 every room.

const LIMIT: int = 35000
## The way to the better end is too long for one test. Each part starts with what the part before it really had written down
## in its chair, and `brings` proves that it had at least this.
const NIGHT_2: Dictionary = {"room": "l4", "chair": "l4", "level": 7, "hp": 80, "beaten": ["doorman", "tallow"], "abilities": ["air_jump", "slide"], "names": [0], "taken": ["h3:0:heart", "h10:a:air_jump", "c6:a:slide", "c9:n:1"]}
const NIGHT_3: Dictionary = {"room": "l4", "chair": "l4", "level": 8, "hp": 85, "met": true, "beaten": ["doorman", "tallow", "archivist"], "abilities": ["air_jump", "slide", "rise", "mist"], "names": [0, 1, 2], "told": [0, 1, 2], "taken": ["h3:0:heart", "h10:a:air_jump", "c6:a:slide", "c9:n:1", "l8:a:rise", "a7:a:mist", "a11:n:3", "l9:0:vestment", "l9:n:2"], "gear": ["vestment"], "coat": "vestment"}

var game: CasGame
var bot: CasBot
var saw_end: bool = false
var falls: int = 0


## From the title on. `start`: a saved House to go on with; empty: the first evening. True when the whole way was walked.
func tour(way: Array, start: Dictionary) -> bool:
	CasSave.path = "user://castle_test_%s.json" % get_script().resource_path.get_file().get_basename()
	CasSave.forget()
	if not start.is_empty():
		CasSave.write({"house": start})
	seed(3)
	game = load("res://games/castle/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)
	bot = CasBot.new(game, "hunter")
	bot.goals = way.duplicate()
	bot.want_row = func(m: CasMenu) -> int: return m.rows.size() - 1 if m.rows[-1].text == "Good night" else 0
	var last := ""
	var from := 0
	var hp := 0
	var limit := int(OS.get_environment("MAX")) if OS.has_environment("MAX") else LIMIT
	var to_end: bool = way[-1][0] == "a10"
	while bot.steps < limit and (not (saw_end and game.title != null) if to_end else not bot.goals.is_empty()):
		bot.step()
		await physics_frame
		saw_end = saw_end or game.ending != null
		var p := game.play as CasPlayHouse
		if p == null or game._fade != 0 or not is_instance_valid(p.stage):
			continue
		if int(p.h.d.falls) > falls:
			falls = p.h.d.falls
		if p.stage.room.id != last:
			last = p.stage.room.id
			from = bot.steps
			bot._edge = {}
			if OS.has_environment("TRACE"):
				print("%6d %s hp %d/%d level %d wax %d flasks %d falls %d goal %s abilities %s" % [bot.steps, last, p.hero.hp, p.hero.feel.max_hp, p.h.d.level, p.hero.wax, p.h.d.flasks, falls, bot.goals.slice(0, 1), p.h.d.abilities])
		if OS.has_environment("SEE") and bot.steps >= int(OS.get_environment("SEE")) and bot.steps < int(OS.get_environment("SEE")) + 400 and bot.steps % 8 == 0:
			var f := bot._near()
			print("%d %s %s %s keys %d edge %s goal %s foe %s" % [bot.steps, last, p.hero.position.round(), p.hero.st, bot._held, bot._edge, bot.goals.slice(0, 1), [f.kind, f.position.round(), f.st, f.t, f.hp] if f else null])
		if OS.has_environment("HITS") and p.hero.hp < hp and p.stage.boss != null and is_instance_valid(p.stage.boss):
			print("%d hit %d by %s %s gap %s hero %s  lord %d" % [bot.steps, hp - p.hero.hp, p.stage.boss.pattern.get("type"), p.stage.boss.st, (p.stage.boss.position - p.hero.position).round(), p.hero.position.round(), p.stage.boss.hp])
		hp = p.hero.hp
		if bot.steps - from > 60 * 90:
			print("stuck in %s at %s, goal %s, edge %s, state %s" % [last, p.hero.position, bot.goals.slice(0, 1), bot._edge, p.hero.st])
			break
	print("steps %d, rooms %d, moves %d, off %d, falls %d, log %s" % [bot.steps, bot.rooms_seen.size(), bot.moves, bot.tricks, falls, bot.log.slice(0, 5)])
	if OS.has_environment("TRACE"):
		print(CasSave.read().get("house", {}))
	bot.send(0)
	check(bot.rooms_seen.size() > 1 and bot.unseen.is_empty(), "the hero is in the picture in every step of %d rooms (%d steps not: %s)" % [bot.rooms_seen.size(), bot.unseen.size(), bot.unseen.slice(0, 2)])
	return bot.goals.is_empty() and bot.log.is_empty()


## What the saved House lacks of this start, as "key: ..." lines.
func lacks(start: Dictionary) -> Array:
	var d: Dictionary = CasSave.read().get("house", {})
	var out: Array = []
	for key: String in start:
		var have: Variant = d.get(key)
		if start[key] is Array:
			for x: Variant in start[key]:
				if not (have is Array and have.any(func(y: Variant) -> bool: return str(y) == str(x) or (y is float and int(y) == int(x)))):
					out.append("%s: %s" % [key, x])
		elif start[key] is int and int(have if have != null else 0) < start[key] or not start[key] is int and have != start[key]:
			out.append("%s: %s, not %s" % [key, have, start[key]])
	return out


static func from(start: Dictionary) -> Dictionary:
	return CasHouse.fresh().merged(start.duplicate(true), true)


func done() -> void:
	game.queue_free()
	await frames(3)
	CasSave.forget()
