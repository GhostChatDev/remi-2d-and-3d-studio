extends TestKit
## Plays Last Lantern from the title to the ending of one character, only through the actions a player has.

const LIMIT: int = 60 * 60 * 9

var game: ArnMain
var held: Dictionary = {}
var seen: Dictionary = {}
var places: Dictionary = {}
var nights: int = 0


func press(id: String, on: bool) -> void:
	if held.get(id, false) == on:
		return
	held[id] = on
	if on:
		Input.action_press(id)
	else:
		Input.action_release(id)


func run() -> void:
	ArnSave.path = "user://arena_test_bot.json"
	ArnSave.load_all()
	ArnSave.data = ArnSave.FRESH.duplicate(true)
	ArnSave.data.rounds = 1
	ArnSave.data.level = 1
	ArnSave.write()
	game = load("res://games/arena/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(4)
	ArnSave.data.lesson = ArnLesson.STEPS.size()       # the lessons are behind this player; the first line is the Long Night
	game._open("title")
	game._rng.seed = 4
	var brain := FightCpu.new(5, 11)
	var steps: int = 0
	var fights: int = 0
	var last: ArnFight = null
	while steps < LIMIT and not (seen.has("ENDING") and game.screen == ArnMain.Screen.TITLE):
		steps += 1
		seen[ArnMain.Screen.keys()[game.screen]] = true
		if game.screen == ArnMain.Screen.FIGHT and game.fight != null and game.over == "":
			press("arn_yes", false)
			if game.fight != last:
				last = game.fight
				fights += 1
				places[last.stage.title] = true
				nights += int(last.stage.night)
			if last.will_step():
				var bits: int = brain.think(last.sim, 0)
				for move in ArnPad.MOVES.slice(0, 10):
					press(ArnPad.action(0, move), bits & int(ArnPad.BITS[move]) != 0)
		else:
			for move in ArnPad.MOVES:
				press(ArnPad.action(0, move), false)
			press("arn_yes", steps % 8 < 2 and not game.busy())
		await physics_frame
	for id: String in held:
		press(id, false)
	print("steps %d, fights %d, seen %s, tries %d" % [steps, fights, str(seen.keys()), game.ladder.tries])
	check(seen.size() == 5, "title, choice, story, fight and ending were all seen")
	check(game.ladder.done() and fights >= 5, "five fights were won, one after the other")
	check(places.size() >= 3 and nights >= 1, "on all three stages, the last one at night")
	check(ArnSave.data.best.has("tove") and int(ArnSave.data.best.tove.tries) == game.ladder.tries, "the result is kept")
	ArnSave.data = {}
	ArnSave.load_all()
	check(ArnSave.data.ended.has("tove") and ArnSave.data.longest >= 2, "and it is still there after a new start")
	check(game.ladder.steps > 60 * 25, "the fights took %d seconds" % game.ladder.seconds())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
