class_name MapSettings
extends RefCounted
## What a player sets for the fights, beside the volumes and letters of the kit: easy fights, and holding the stroke instead of tapping it.
##   MapSettings.read()      MapSettings.is_on("easy")      MapSettings.turn("hold")

const USUAL: Dictionary = {"easy": 0, "hold": 0, "picture": 0, "thirty": 0, "speed": 0}
const MOST: Dictionary = {"picture": 3, "thirty": 2}       # the others are on or off
const PICTURES: Array[String] = ["auto", "fine", "middle", "fast"]
const EASY_HURT: float = 0.5                # so much of a bite is left
const TAP: int = 10                          # steps from one stroke to the next while the button is held
const DOWN: int = 4                          # and so many of them it counts as pressed

static var file: String = "user://drowned_map_play.cfg"
static var now: Dictionary = USUAL.duplicate()


static func read() -> void:
	TalSettings.read("drowned_map")
	now = USUAL.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(file) == OK:
		for word: String in USUAL:
			var v: Variant = cfg.get_value("play", word, USUAL[word])
			now[word] = clampi(v, 0, MOST.get(word, 1)) if v is int else USUAL[word]


static func is_on(word: String) -> bool:
	return now[word] > 0


static func turn(word: String, by: int = 1) -> void:
	now[word] = posmod(int(now[word]) + by, int(MOST.get(word, 1)) + 1)
	var cfg := ConfigFile.new()
	for w: String in now:
		cfg.set_value("play", w, now[w])
	cfg.save(file)


## The buttons when the stroke is held: it taps for him. In the air holding means the whirligig, so there it stays as it is. held: steps the button is down.
static func taps(bits: int, held: int, in_the_air: bool) -> int:
	if not is_on("hold") or bits & ActInput.ATTACK == 0 or in_the_air or held < TAP:
		return bits
	return bits if held % TAP < DOWN else bits & ~ActInput.ATTACK
