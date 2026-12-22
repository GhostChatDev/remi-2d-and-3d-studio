class_name ArnLadder
extends RefCounted
## The way up to the last lantern: five fights, a few words before each, an ending. Pure rules, no picture.

const FIGHTS: int = 5
const STEP_UP: Array[int] = [-1, -1, 0, 0, 1]      ## how much stronger than the chosen level each opponent is

static var _story: Dictionary = {}

var hero: String
var level: int
var at: int = 0                       ## the fight that is next, 0..4
var tries: int = 1
var steps: int = 0                    ## time spent fighting


static func story() -> Dictionary:
	if _story.is_empty():
		_story = JSON.parse_string(FileAccess.get_file_as_string("res://games/arena/data/story.json"))
	return _story


func _init(a_hero: String, a_level: int) -> void:
	hero = a_hero
	level = a_level


func person() -> Dictionary:
	return story().people[hero]


## The next opponent: {"id", "variant" (2 = the shadow), "stage", "night", "level", "name", "words"}
func next() -> Dictionary:
	var out := {"variant": 0, "night": false, "level": clampi(level + STEP_UP[at], 1, 5)}
	match at:
		3:
			out.merge({"id": hero, "variant": 2, "stage": ArnCast.HOME[hero], "name": "Your own shadow", "words": person().before.shadow}, true)
		4:
			out.merge({"id": ArnCast.BOSS, "stage": "temple", "night": true, "name": story().boss, "words": person().before.snuffer}, true)
		_:
			var id: String = person().ladder[at]
			out.merge({"id": id, "stage": ArnCast.HOME[id], "name": ArnCast.data(id).name, "words": person().before[id]})
	return out


func won() -> void:
	at += 1


func lost() -> void:
	tries += 1


func done() -> bool:
	return at >= FIGHTS


func seconds() -> int:
	@warning_ignore("integer_division")
	return steps / 60
