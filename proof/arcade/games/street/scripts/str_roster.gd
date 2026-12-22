class_name StrRoster
extends RefCounted
## Who fights: ids, rules data and art of the four. Suna and Bram come with the fight kit, Juno and Vesna live here.

const IDS: Array[String] = ["suna", "bram", "juno", "vesna"]
const OWN: String = "res://games/street/data/"

static var _data: Dictionary = {}


static func data(id: String) -> FightData:
	if not _data.has(id):
		var path := OWN + id + ".json"
		_data[id] = FightData.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path))) if FileAccess.file_exists(path) else FightData.load_id(id)
	return _data[id]


## The classic rules on a wider stage: the picture is 8 m wide, so two fighters may stand 5.6 m apart.
static func rules() -> FightRules:
	var r := FightRules.classic_2d()
	r.max_gap = 5600
	r.half_x = 5600
	r.start_gap = 2800
	r.round_steps = 60 * 90
	return r
