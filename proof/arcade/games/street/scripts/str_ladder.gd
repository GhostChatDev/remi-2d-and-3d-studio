class_name StrLadder
extends RefCounted
## The arcade way of one fighter: intro, three rivals with their talk, the shadow, an ending. Losing costs only time.

static var _story: Dictionary = {}

var game: StrGame
var id: String
var costume: int
var rung: int = 0
var steps: int = 0                    # of fighting, all tries together
var defeats: int = 0


func _init(g: StrGame, who: String, dress: int) -> void:
	game = g
	game.ladder = self
	id = who
	costume = dress


static func story() -> Dictionary:
	if _story.is_empty():
		_story = JSON.parse_string(FileAccess.get_file_as_string("res://games/street/data/story.json"))
	return _story


static func rungs(who: String) -> Array:
	return story().ladder[who]


static func home(who: String) -> String:
	return {"suna": "market", "bram": "quarry", "juno": "quarry", "vesna": "glass"}[who]


## The first rival is a step easier than the chosen level, the shadow a step harder.
func level() -> int:
	return clampi(int(game.save.data.level) + [-1, 0, 0, 1][rung], 1, 5)


func start() -> void:
	game.show_only(StrTalk.tell(story().intro[id], id, "market", _talk))


func _talk() -> void:
	var r: Dictionary = rungs(id)[rung]
	game.show_only(StrTalk.speak(r.say, id, r.rival, costume, r.get("shadow", false), r.stage, _fight))


func plan() -> Dictionary:
	var r: Dictionary = rungs(id)[rung]
	var other := 2 if r.get("shadow", false) else 0
	return {"ids": [id, r.rival], "costumes": [costume, other], "stage": r.stage, "cpu": [0, level()], "seed": game.next_number()}


func _fight() -> void:
	var f := StrFight.make(plan(), "arcade")
	f.ladder = self
	game.show_only(f)


func fought(winner: int, took: int) -> void:
	steps += took
	if winner != 0:
		defeats += 1
		game.push(StrAgain.make(self))
		return
	rung += 1
	if rung < rungs(id).size():
		_talk()
	else:
		var better := game.save.finished(id, steps, int(game.save.data.level))
		var last := func() -> void: game.show_only(StrEnd.make(self, better))
		game.show_only(StrTalk.tell(story().ending[id], id, "market", last, true))


func again() -> void:
	_fight()
