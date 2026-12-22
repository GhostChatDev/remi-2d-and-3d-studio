class_name ArnCast
extends RefCounted
## Who fights: the rules data, the body, the colour of the trails and the home of every fighter. Looks are changed copies of RigLooks.

const PLAYABLE: Array[String] = ["tove", "idris", "nima", "orso"]
const BOSS: String = "snuffer"
const COLORS: Dictionary = {"tove": Color("#ff7043"), "idris": Color("#6fb1ff"), "nima": Color("#ffd447"), "orso": Color("#7ee08c"), "snuffer": Color("#c26bff"), "shadow": Color("#8a7dff")}
const HOME: Dictionary = {"tove": "garden", "idris": "temple", "nima": "garden", "orso": "foundry", "snuffer": "temple"}
const STARS: Dictionary = {"tove": [4, 2, 3, 3], "idris": [3, 5, 3, 3], "nima": [2, 3, 5, 4], "orso": [5, 2, 1, 4]}   # power, reach, speed, tricks

static var _looks: Dictionary = {}
static var _data: Dictionary = {}


static func data(id: String) -> FightData:
	if not _data.has(id):
		if id == BOSS:
			_data[id] = FightData.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://games/arena/data/snuffer.json")))
		else:
			_data[id] = FightData.load_id(id)
	return _data[id]


static func color(id: String) -> Color:
	return COLORS.get(id, Color.WHITE)


## variant: 0 own colours, 1 second colours, 2 a shadow without a face
static func look(id: String, variant: int = 0) -> Dictionary:
	var key: String = "%s%d" % [id, variant]
	if not _looks.has(key):
		var out: Dictionary = _own_look(id)
		if variant == 1:
			_recolor(out)
		elif variant == 2:
			_darken(out)
		_looks[key] = out
	return _looks[key]


static func _own_look(id: String) -> Dictionary:
	var out: Dictionary
	match id:
		"idris":                                       # long coat of a bell ringer, brass and midnight
			out = RigLooks.ALL["isolde_vane"].duplicate(true)
			for gone: String in ["bust", "lips", "lash", "hair_tie", "hair_long"]:
				out.erase(gone)
			out.merge({"name": "Idris Quill", "height": 1.90, "legs": 1.10, "bulk": 0.96, "limb": 0.92, "shoulders": 1.02, "waist": 0.90, "hips": 0.94, "neck_wide": 0.95, "head": 0.97, "hands": 1.0,
				"skin": Color("#6b4630"), "hair": "short", "hair_color": Color("#17131a"), "brow_color": Color("#17131a"), "beard": 0.022, "beard_color": Color("#17131a"), "jaw": 0.98, "chin": 1.0, "brow": 1.0, "nose": 1.05, "eyes": 1.0,
				"eye_color": Color("#c9973a"), "gaunt": 0.8, "top_color": Color("#33466a"), "top_trim": Color("#d8a94a"), "vee": 0.20, "glove_color": Color("#d8a94a"), "legs_color": Color("#1b2236"),
				"shoe_color": Color("#2a2028"), "shoe_trim": Color("#d8a94a"), "coat": 0.56, "coat_color": Color("#33466a"), "coat_trim": Color("#d8a94a"), "belt_color": Color("#d8a94a")}, true)
		"nima":
			out = RigLooks.ALL["mara_sol"].duplicate(true)
			out["name"] = "Nima Sorrel"
			out["height"] = 1.70
		"orso":
			out = RigLooks.ALL["bruno_kaz"].duplicate(true)
			out["name"] = "Orso Brandt"
			out["legs_color"] = Color("#4f6b4a")
		"snuffer":
			out = RigLooks.ALL["the_harrow"].duplicate(true)
			out.merge({"name": "The Snuffer", "height": 1.95, "glow": Color("#b45cff"), "scarf_color": Color("#4a2c78"), "mask_trim": Color("#3a1f66"), "belt_color": Color("#4a2c78"), "wrap": [0.33, 0.555, Color("#4a2c78"), 0.009], "plate_trim": Color("#6f46b8"), "shoe_trim": Color("#4a2c78")}, true)
		_:
			out = RigLooks.ALL["greta_stahl"].duplicate(true)
			out.merge({"name": "Tove Harrow", "hair_color": Color("#d8b25c"), "brow_color": Color("#8a7a5c"), "skin": Color("#c98a62"), "top_color": Color("#47413f"), "legs_color": Color("#7c6a55"), "glove_color": Color("#e2562c"), "wrap": [0.40, 0.555, Color("#e2562c"), 0.012], "shoe_trim": Color("#e2562c"), "knee_pads": Color("#2b2f38")}, true)
	return out


const CLOTH: Array[String] = ["top_color", "top_trim", "legs_color", "belt_color", "coat_color", "coat_trim", "scarf_color", "shoe_trim", "glove_color", "plate_trim", "mask_trim", "hair_tie", "sash"]


static func _recolor(out: Dictionary) -> void:
	for key in CLOTH:
		if out.has(key) and out[key] != out.get("skin"):
			var c: Color = out[key]
			out[key] = Color.from_hsv(fmod(c.h + 0.46, 1.0), minf(c.s * 1.05, 1.0), clampf(c.v * 1.1, 0.14, 1.0))
	if out.has("wrap") and out["wrap"][2] is Color:
		out["wrap"][2] = out["glove_color"]


static func _darken(out: Dictionary) -> void:
	for key: String in out:
		if out[key] is Color:
			var c: Color = out[key]
			var grey: float = c.get_luminance()
			out[key] = Color(0.05 + grey * 0.10, 0.045 + grey * 0.09, 0.09 + grey * 0.20)
	if out.has("wrap"):
		out["wrap"][2] = Color("#5a4bd0")
	out["eye_color"] = Color("#a99bff")
