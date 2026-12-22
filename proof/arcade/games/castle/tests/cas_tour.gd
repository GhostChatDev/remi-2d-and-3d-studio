class_name CasTour
extends TestKit
## The bot walks a way through the House with the keyboard. The two halves of the game are two tests, so each stays short.
## SEE=<step> prints 400 steps of its thoughts, TRACE=1 every room.

const LIMIT: int = 35000

var game: CasGame
var bot: CasBot
var saw_end: bool = false
var falls: int = 0


## From the title on. `start`: a saved House to go on with; empty: the first evening. True when the whole way was walked.
func tour(way: Array, start: Dictionary) -> bool:
	CasSave.path = "user://castle_test_%s.json" % ("end" if start.size() > 0 else "house")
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
	bot.send(0)
	check(bot.rooms_seen.size() > 1 and bot.unseen.is_empty(), "the hero is in the picture in every step of %d rooms (%d steps not: %s)" % [bot.rooms_seen.size(), bot.unseen.size(), bot.unseen.slice(0, 2)])
	return bot.goals.is_empty() and bot.log.is_empty()


func done() -> void:
	game.queue_free()
	await frames(3)
	CasSave.forget()
