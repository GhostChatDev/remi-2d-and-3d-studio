class_name WarText
extends RefCounted
## All words of the game come from data/<language>.json. {war_jump} in a line becomes the button on the thing in the player's hands.

static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://games/warden/data/en.json"))
	return _all


static func t(key: String) -> String:
	return str(all().get(key, key))


static func lines(key: String) -> Array:
	return all().get(key, [])


static func who(id: String) -> String:
	return all().names.get(id, id)


## Puts the names of the buttons into a line.
static func keys(line: String, inp: WarInput) -> String:
	if TchPad.on():
		line = line.replace("{move}", "Left thumb").replace("{look}", "swipe")
	line = line.replace("{move}", "Left stick" if inp.pad else "W A S D").replace("{look}", "right stick" if inp.pad else "mouse or arrows")
	for id: String in WarInput.ACTIONS:
		if "{" + id + "}" in line:
			line = line.replace("{" + id + "}", "[" + inp.hint(id) + "]")
	return line
