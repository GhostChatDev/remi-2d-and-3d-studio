class_name NdSave
extends RefCounted
## Settings and best results of this game, in one small file.

static var path: String = "user://net_duel.cfg"
static var name: String = "Player"
static var address: String = "127.0.0.1"
static var delay: int = -1           # -1 = chosen by ping
static var calm: bool = false
static var panel: bool = true
static var music: float = 0.7
static var sfx: float = 0.9
static var talk_open: bool = false   # voice without holding the key
static var tour_steps: int = 0       # fewest steps for the whole tour, 0 = never done
static var tour_lost: int = -1       # matches lost in that tour
static var haul_steps: int = 0       # fastest delivery
static var haul_care: int = 0        # best state of the load, percent

const FIELDS: Array[String] = ["name", "address", "delay", "calm", "panel", "music", "sfx", "talk_open", "tour_steps", "tour_lost", "haul_steps", "haul_care"]


static func read() -> void:
	var file := ConfigFile.new()
	var me: Script = NdSave
	if file.load(path) == OK:
		for f in FIELDS:
			var v: Variant = file.get_value("save", f, me.get(f))
			if typeof(v) == typeof(me.get(f)):
				me.set(f, v)
	apply()


## A window started for somebody else has a file of its own: it must not write its name and address over the first one's.
static func other_player(who: String) -> void:
	path = "user://net_duel_%s.cfg" % who.to_lower().validate_filename().replace(" ", "_")
	read()
	name = who


static func write() -> void:
	var file := ConfigFile.new()
	var me: Script = NdSave
	for f in FIELDS:
		file.set_value("save", f, me.get(f))
	file.save(path)


static func apply() -> void:
	SndBox.set_volume("Music", music)
	SndBox.set_volume("Sfx", sfx)


## True when this tour is the best so far.
static func tour_done(steps: int, lost: int) -> bool:
	if tour_steps > 0 and (tour_lost < lost or tour_lost == lost and tour_steps <= steps):
		return false
	tour_steps = steps
	tour_lost = lost
	write()
	return true


static func haul_done(steps: int, care: int) -> bool:
	var better: bool = haul_steps == 0 or steps < haul_steps
	if better:
		haul_steps = steps
	haul_care = maxi(haul_care, care)
	write()
	return better


static func clock(steps: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d.%02d" % [steps / 3600, steps / 60 % 60, steps % 60 * 100 / 60]
