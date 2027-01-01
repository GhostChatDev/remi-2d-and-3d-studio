extends TestKit
## The beginnings of Remi Game Studio in the real game: he shows the way through each and nobody hurts him, a bot that fights wins each with everybody awake,
## and the first room is won by somebody who only runs right and jumps. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const HERE: String = "res://remi_tests/"

var game: RemiBridge
var limits := Choices.new()
var _jumps: int = 99


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await steps(30)
	var starts: Array = JSON.parse_string(FileAccess.get_file_as_string(HERE + "starts.json"))
	check(starts.size() >= limits.all.starts.size() + 23 and starts.all(func(s: Dictionary) -> bool: return s.way != null), "every beginning, and %d rooms with foes on the way, have a way that the page found" % (starts.size() - limits.all.starts.size()))
	var hurt := PackedStringArray()
	var shot := PackedStringArray()
	for s: Dictionary in starts:
		await _tell({"do": "choose", "choices": s.game})
		var full := game.room.hero.hp
		await _tell({"do": "way", "way": s.way})
		var took := await _until_over(5400 if game.room is GameCastle else 2400)      # a castle is a longer way
		if s.id == "hung" and game.room.hero.on_floor:
			hurt.append("hung: won on the ground?")
		if game.mode != GameMain.Mode.WON or game.room.hero.hp < full:
			hurt.append("%s: %s, %d of %d hearts, %.1f s" % [s.id, GameMain.Mode.find_key(game.mode), game.room.hero.hp, full, took])
		if game.room is GameRoof:
			shot.append("%s: %d of %d fell, %.1f s, asleep: %s" % [s.id, game.room.foes.size() - game.room.foes_left(), game.room.foes.size(), took, not (game.room as GameRoof).boss.awake()])
			if game.room.foes.size() - game.room.foes_left() < 3 or (game.room as GameRoof).boss.awake():
				hurt.append("he hardly shoots: " + shot[-1])
	print("    he shows it with a gun: ", shot)
	check(hurt.is_empty(), "he shows the way through all of them, past the foes, and nobody hurts him %s" % [hurt])
	for s: Dictionary in starts:
		if not limits.all.starts.has(s.id):
			continue
		var best := 0.0
		for go in 3:                         # as a person: who falls, tries again
			await _begin(s.game)
			var bot := WayBot.new(game.room, limits.way(s.way))
			game.room.hero.control = bot.think
			var took := await _until_over(5400)
			if game.mode == GameMain.Mode.WON:
				best = took
				break
		check(best > (6.0 if s.id == "long" else 2.0), "%s: won against everybody in it, in %.1f s, with %d of %d coins" % [s.id, best, game.room.coins.has(), game.room.coins.all])
	await _begin(limits.all.starts.steps.game)
	game.room.hero.control = _clumsy
	var took := await _until_over(1800)
	check(game.mode == GameMain.Mode.WON, "the first room is won by who only runs right and jumps at what is in the way: %s after %.1f s at %s" % [GameMain.Mode.find_key(game.mode), took, game.room.hero.position])
	game.queue_free()


## Runs right, and jumps when something stands in front of him. He never hits and never looks up.
func _clumsy() -> int:
	var hero := game.room.hero
	_jumps += 1
	var foe := false
	for f in game.room.foes:
		foe = foe or (is_instance_valid(f) and f.st != "dead" and f.position.x > hero.position.x and f.position.x - hero.position.x < 110.0)
	if hero.on_floor and _jumps > 30 and (hero.wall_near(1, 20) or foe):
		_jumps = 0
	return ActInput.RIGHT | (ActInput.JUMP if _jumps < 20 else 0)


func _begin(choices: Dictionary) -> void:
	await _tell({"do": "choose", "choices": choices})
	await _tell({"do": "title"})
	await _tell({"do": "play"}, 20)


## Plays on until he has won or is down. Seconds.
func _until_over(most: int) -> float:
	var n := 0
	while game.mode == GameMain.Mode.PLAY and n < most:
		await steps(5)
		n += 5
	return n / 60.0


func _tell(what: Dictionary, wait: int = 6) -> void:
	game.hear(JSON.stringify(what))
	await steps(wait)


func steps(n: int) -> void:
	for i in n:
		await physics_frame
