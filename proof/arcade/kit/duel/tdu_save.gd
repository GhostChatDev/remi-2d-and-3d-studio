class_name TduSave
extends RefCounted
## What stays between two evenings: how good the computer is, how loud, calm or not, who has beaten all bosses. One JSON file in user://, whole or not at all.

const LEVELS: Array[String] = ["EASY", "NORMAL", "HARD"]
const ONE_DUEL: Array[int] = [1, 2, 4]          ## which TduMind.LEVELS a single duel has; on the ladder every boss is one level easier or harder

const BUTTONS: Dictionary = {"SMALL": 0.85, "NORMAL": 1.0, "BIG": 1.2}

static var path: String = "user://duel.json"      # SAVE of the book; tests write somewhere else
static var level: int = 1
static var music: int = 100                     ## parts of a hundred
static var sound: int = 100
static var calm: bool = false                   ## no shake, no flash, no world of one colour
static var rumble: bool = true                  ## controllers shake when somebody is hit
static var picture: String = "auto"             ## a word of ActPace.CHOICES
static var fps: int = 60                        ## or 30
static var shows: bool = false                  ## how fast it goes, in the corner
static var buttons: int = 1                     ## place in BUTTONS
static var learned: bool = false
static var won: Dictionary = {}                 ## who -> the fewest tries with him


static func read() -> void:
	level = 1
	music = 100
	sound = 100
	calm = false
	learned = false
	rumble = true
	picture = "auto"
	fps = 60
	shows = false
	buttons = 1
	won = {}
	var json := JSON.new()
	if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		var d: Dictionary = json.data
		level = clampi(_whole(d.get("level"), 1), 0, LEVELS.size() - 1)
		music = clampi(_whole(d.get("music"), 100), 0, 100)
		sound = clampi(_whole(d.get("sound"), 100), 0, 100)
		calm = d.get("calm") is bool and d.calm
		rumble = not (d.get("rumble") is bool) or d.rumble
		picture = d.picture if d.get("picture") is String and d.picture in ActPace.CHOICES else "auto"
		fps = 30 if _whole(d.get("fps"), 60) == 30 else 60
		shows = d.get("shows") is bool and d.shows
		buttons = clampi(_whole(d.get("buttons"), 1), 0, BUTTONS.size() - 1)
		learned = d.get("learned") is bool and d.learned
		if d.get("won") is Dictionary:
			for id: String in TduBook.ORDER:
				if _whole(d.won.get(id), 0) > 0:
					won[id] = _whole(d.won[id], 0)
	use()


static func _whole(what: Variant, other: int) -> int:
	return int(what) if what is float or what is int else other


static func write() -> void:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"level": level, "music": music, "sound": sound, "calm": calm, "rumble": rumble, "picture": picture, "fps": fps, "shows": shows, "buttons": buttons, "learned": learned, "won": won}))
	file.close()
	DirAccess.rename_absolute(path + ".new", path)


static func use() -> void:
	ActJuice.calm = calm
	if ActPace.choice != picture or ActPace.most != fps:
		ActPace.again()
	ActPace.choice = picture
	ActPace.most = fps
	ActPace.shows = shows
	TchPad.big = BUTTONS.values()[buttons]
	SndBox.set_volume("Music", music / 100.0)
	SndBox.set_volume("Sfx", sound / 100.0)


static func beaten(who: String, tries: int) -> void:
	won[who] = mini(tries, won.get(who, 999))
	write()
