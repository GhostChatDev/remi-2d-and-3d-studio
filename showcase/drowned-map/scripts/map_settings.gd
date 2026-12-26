class_name MapSettings
extends RefCounted
## What a player sets for the fights, beside the volumes and letters of the kit: easy fights, and holding the stroke instead of tapping it.
## How the thumb buttons are: size, how clear, whether the stick comes to the thumb, a short buzz, and where the player moved each one (places).
##   MapSettings.read()      MapSettings.is_on("easy")      MapSettings.turn("hold")

const USUAL: Dictionary = {"layout": 2, "opened": 3, "easy": 0, "hold": 0, "graphics": 0, "fps": 1, "speed": 0, "touch_size": 1, "touch_clear": 0, "touch_stick": 0, "touch_buzz": 1}
const MOST: Dictionary = {"layout": 2, "opened": 5, "graphics": 4, "fps": 2, "touch_size": 4, "touch_clear": 3}       # the others are on or off
const PICTURES: Array[String] = ["auto", "low", "medium", "high", "ultra"]
const PACES: Array[int] = [30, 60, 0]                  # 0: as many as the screen shows
const DOTS: Array[int] = [720, 600, 720, 900, 4000]     # a phone's page: dots on the short side of its screen, one for each of PICTURES
const SIZES: Array[float] = [0.85, 1.0, 1.15, 1.3, 1.5]
const CLEAR: Array[float] = [1.0, 0.75, 0.5, 0.3]
const EASY_HURT: float = 0.5                # so much of a bite is left
const EASY_HP: float = 0.75                 # and so much of a foe's health
const TAP: int = 10                          # steps from one stroke to the next while the button is held
const DOWN: int = 4                          # and so many of them it counts as pressed

static var file: String = "user://drowned_map_play.cfg"
static var now: Dictionary = USUAL.duplicate()
static var places: Dictionary = {}          # button -> [x, y, size], see TchLayout.wished


static func read() -> void:
	TalSettings.read("drowned_map")
	now = USUAL.duplicate()
	places = {}
	var cfg := ConfigFile.new()
	if cfg.load(file) == OK:
		for word: String in USUAL:
			var v: Variant = cfg.get_value("play", word, USUAL[word])
			now[word] = clampi(v, 0, MOST.get(word, 1)) if v is int else USUAL[word]
		var old_layout := int(cfg.get_value("play", "layout", 1)) < 2
		var kept: Variant = cfg.get_value("play", "places", {})
		if old_layout and kept is Dictionary:                  # the thumb buttons that moved keep their places under their new names
			var moved := {}
			for name: Variant in kept:
				moved[{"X": "RB", "LT": "LB", "LB": "P1", "RB": "LT"}.get(name, name)] = kept[name]
			kept = moved
		if kept is Dictionary:
			for name: Variant in kept:
				var p: Variant = kept[name]
				if name is String and p is Array and p.size() == 3 and p.all(func(x: Variant) -> bool: return x is float and is_finite(x)):
					places[name] = p
	touch()


static func is_on(word: String) -> bool:
	return now[word] > 0


static func turn(word: String, by: int = 1) -> void:
	now[word] = posmod(int(now[word]) + by, int(MOST.get(word, 1)) + 1)
	save()
	touch()


static func save() -> void:
	var cfg := ConfigFile.new()
	for w: String in now:
		cfg.set_value("play", w, now[w])
	cfg.set_value("play", "places", places)
	cfg.save(file)


## Tells the thumb buttons how he wants them.
static func touch() -> void:
	TchPad.wishes({"size": SIZES[now.touch_size], "clear": CLEAR[now.touch_clear], "follow": now.touch_stick > 0, "buzz": now.touch_buzz > 0, "moved": places})


## The buttons when the stroke is held: it taps for him. In the air holding means the whirligig, so there it stays as it is. held: steps the button is down.
static func taps(bits: int, held: int, in_the_air: bool) -> int:
	if not is_on("hold") or bits & ActInput.ATTACK == 0 or in_the_air or held < TAP:
		return bits
	return bits if held % TAP < DOWN else bits & ~ActInput.ATTACK
