extends SceneTree
## Bakes every small person of the game into art/*.png + *.json. From proof/arcade, one or more names or none for all:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s games/rungun/tools/bake_people.gd -- hero1_p soldier
## It also prints where the end of each gun is, in px from the feet: those numbers stand in scripts/run_guns.gd.

const Doll := preload("res://games/rungun/tools/run_doll.gd")
const OUT: String = "res://games/rungun/art/"
const VIEW: Array = [32.0, 6.0]
const HEIGHT_PX: float = 40.0
const BODY_M: float = 1.8

const HERO_AIM: Dictionary = {
	"stand~u90": {"loop": 3}, "stand~u45": {"loop": 3}, "stand~f": {"loop": 4}, "stand~d45": {"loop": 3},
	"run~u90": {"loop": 10}, "run~u45": {"loop": 10}, "run~f": {"loop": 10}, "run~d45": {"loop": 10},
	"air~u90": {"loop": [0.0, 0.4, 0.8]}, "air~u45": {"loop": [0.0, 0.4, 0.8]}, "air~f": {"loop": [0.0, 0.4, 0.8]}, "air~d45": {"loop": [0.0, 0.4, 0.8]}, "air~d90": {"loop": [0.0, 0.4, 0.8]},
	"fall~u90": {"loop": 2}, "fall~u45": {"loop": 2}, "fall~f": {"loop": 2}, "fall~d45": {"loop": 2}, "fall~d90": {"loop": 2}, "crouch~f": {"loop": 3}}
const HERO_ACTS: Dictionary = {
	"jab_r": {"startup": 1, "active": 2, "recovery": 2}, "hook": {"startup": 1, "active": 2, "recovery": 2}, "crouch~jab_r": {"startup": 1, "active": 2, "recovery": 1},
	"throw_item": {"startup": 1, "active": 3, "recovery": 1}, "crouch~throw_item": {"active": 3}, "ko": {"stun": 7}, "knockdown": {"stun": 6}, "kneel_fall": {"stun": 9},
	"launched": {"stun": 3}, "win": {"loop": 4}, "laugh": {"loop": 4}, "hang": {"loop": 4}, "salute": {"loop": 2}, "climb": {"loop": 6}, "walk": {"loop": 8}}
const DEATHS: Dictionary = {"ko": {"stun": 8}, "launched": {"stun": 4}, "knockdown": {"stun": 6}, "kneel_fall": {"stun": 10}}
const SOLDIER: Dictionary = {
	"stand~f": {"loop": 4}, "stand~u45": {"loop": 2}, "stand~d45": {"loop": 2}, "crouch~f": {"loop": 2}, "run~f": {"loop": 10}, "run~panic": {"loop": 8}, "walk": {"loop": 8}, "talk": {"loop": 8}, "laugh": {"loop": 4}, "sit": {"loop": 4},
	"fright": {"stun": 6}, "cower": {"loop": 3}, "throw_item": {"startup": 3, "active": 3, "recovery": 1}, "hang": {"loop": 4}, "flag": {"loop": 6}, "climb": {"loop": 6}, "get_up": {"startup": 2, "active": 2, "recovery": 1}}
const BAND: Dictionary = {"tied": {"loop": 8}, "stand~play": {"loop": 6}, "walk~play": {"loop": 8}, "win": {"loop": 4}, "salute": {"loop": 2}, "run~panic": {"loop": 6}}

const RED: String = "1a1420 5a2030 a8242c e2403a ff7a5c 7a4a3a c88058 f0b088 ffdcb8 2c3052 4c5684 c07a28 ffd050 8a8ca0 d0ccd4 fffaf0"
const TEAL: String = "161a24 1c4450 1f7a80 34b0a4 86e0c4 4a2c28 8a5038 c08058 eab088 3a2a4c 6a4a7c b87428 ffcf58 8a8ca0 d0ccd4 fffaf0"
const OLIVE: String = "17161c 2c3228 4a5438 6f7c4c 9cab68 cfd890 6a3a30 b87654 eaac80 ffd6ac 8a4420 e07828 ffb050 5a4638 8a7258 c8d0c8"
const SAND: String = "1c161a 4a3428 7c5a38 ac8450 d8b478 f4dca0 6a3a30 b87654 eaac80 ffd6ac 4a3a5c 7c6a94 b0a4c4 384048 68767c c8d0c8"
const STEEL: String = "14161f 262c40 3c4864 5c6e90 8aa0bc c0d2dc 6a3a30 b87654 eaac80 ffd6ac 7a2c2c c04838 f08050 5a4638 a08858 f0e8c8"
const WHITE: String = "1c1822 4c4660 8a869c c4c2cc eeeef0 ffffff 6a3a30 b87654 eaac80 ffd6ac 7a2c3c c84848 f08868 4a5438 7c8c54 e0a840"
const COAT: String = "181420 34203c 5c2c4c 8c3c54 bc5c60 e89080 6a3a30 b87654 eaac80 ffd6ac 7c5a28 d0a040 ffe080 4a4a5c 8a8a9c f0ece0"
const SEA: String = "10161f 14303c 1e5058 30807c 58b498 a8e4c0 6a3a30 b87654 eaac80 ffd6ac 7c4a20 e09038 ffd070 3c4a5c 7c94a4 e0f0f0"
const BRASS: String = "1c1820 40304c 6c4c74 a07ca4 d4b4cc 7a3c28 b86c38 f0b040 ffe078 6a3a30 b87654 eaac80 ffd6ac 3c4c6c 7c94b4 fcf8ec"

const SKIN: String = "#ffd2ae"
const HUSH: Dictionary = {"skin": SKIN, "hair": "none", "head": 1.7, "eyes": 2.2, "limb": 1.35, "bulk": 1.15, "legs": 0.78, "top": "jacket", "vee": 0.03, "loose": 0.014, "sleeve": 0.5, "trouser": 0.5, "trouser_loose": 0.03, "boot": 0.24, "stubble": 0.0}

static var ALL: Dictionary = {
	"hero1": [RED, {"skin": SKIN, "hair": "bob", "hair_color": "#e08030", "brow_color": "#a04a20", "eye_color": "#201828", "head": 1.8, "eyes": 2.4, "nose": 1.2, "limb": 1.4, "bulk": 1.2, "legs": 0.8, "top": "jacket", "top_color": "#e03a34", "top_trim": "#ffd050", "vee": 0.05, "loose": 0.012, "sleeve": 0.5,
		"glove_color": "#fff4e0", "legs_color": "#f4f0e4", "trouser": 0.5, "trouser_loose": 0.03, "boot": 0.2, "shoe_color": "#241c28", "belt_color": "#ffd050", "wear": [["shako", "#30345a", "#ffd050", "#ffffff"]]}],
	"hero2": [TEAL, {"skin": "#e8a880", "hair": "short", "hair_color": "#4a2c28", "beard": 0.10, "beard_color": "#6a3a2c", "brow": 1.6, "eye_color": "#201828", "head": 1.75, "eyes": 2.2, "nose": 1.6, "limb": 1.5, "bulk": 1.4, "shoulders": 1.12, "belly": 0.35, "legs": 0.76, "top": "jacket", "top_color": "#28a09a", "top_trim": "#ffcf58", "vee": 0.05, "loose": 0.012, "sleeve": 0.5,
		"glove_color": "#fff4e0", "legs_color": "#f0ece0", "trouser": 0.5, "trouser_loose": 0.03, "boot": 0.2, "shoe_color": "#241c28", "belt_color": "#ffcf58", "wear": [["shako", "#4a3a70", "#ffcf58", "#ffcf58"]]}],
	"soldier": [OLIVE, HUSH.merged({"top_color": "#7c8c54", "top_trim": "#4a5438", "legs_color": "#5c6640", "shoe_color": "#3a2c28", "belt_color": "#8a7258", "gun": "rifle", "wear": [["tin", "#8c9c60"], ["muffs", "#ffa848", "#c05820"]]}), SOLDIER],
	"bomber": [SAND, HUSH.merged({"top_color": "#c8a060", "top_trim": "#7c5a38", "legs_color": "#94704a", "shoe_color": "#3a2c30", "belt_color": "#4a3a5c", "belly": 0.5, "bulk": 1.35, "gun": "bazooka", "wear": [["tin", "#b08c58"], ["muffs", "#a898c0", "#4a3a5c"], ["pack", "#68767c", "#384048"]]}), SOLDIER],
	"guard": [STEEL, HUSH.merged({"top_color": "#6c80a4", "top_trim": "#3c4864", "legs_color": "#4a5878", "shoe_color": "#20222e", "belt_color": "#c04838", "shoulders": 1.2, "bulk": 1.45, "limb": 1.6, "gun": "ladle", "wear": [["tin", "#98aec8"], ["muffs", "#e86040", "#7a2c2c"]]}), {"sword_1": {"startup": 3, "active": 3, "recovery": 2}, "walk~f": {"loop": 8}}],
	"cook": [WHITE, HUSH.merged({"top_color": "#f0f0f4", "top_trim": "#c84848", "legs_color": "#6a7848", "shoe_color": "#3a2c30", "belt_color": "#c84848", "belly": 0.7, "bulk": 1.2, "gun": "ladle", "wear": [["chef", "#ffffff", "#c4c2cc"], ["muffs", "#d05040", "#7a2c3c"]]}), {"sword_1": {"startup": 3, "active": 3, "recovery": 2}}],
	"officer": [COAT, HUSH.merged({"top_color": "#8c3c54", "top_trim": "#ffe080", "coat": 0.5, "coat_color": "#8c3c54", "coat_trim": "#d0a040", "legs_color": "#e8e4d8", "shoe_color": "#241c28", "belt_color": "#d0a040", "beard": 0.02, "beard_color": "#34203c", "brow": 1.8, "nose": 1.8, "height": 1.72, "gun": "mop", "wear": [["cap", "#5c2c4c", "#d0a040"], ["muffs", "#d0a040", "#7c5a28"]]}), {"salute": {"loop": 2}}],
	"diver": [SEA, HUSH.merged({"top": "shirt", "top_color": "#2c7874", "top_trim": "#14303c", "legs_color": "#1e5058", "trouser_loose": 0.004, "shoe_color": "#e09038", "shoe_big": 1.7, "belt_color": "#e09038", "gun": "rifle", "wear": [["goggles", "#ffd070"], ["tank", "#e09038", "#7c4a20"], ["muffs", "#e09038", "#7c4a20"]]}), {}],
	"tuba": [BRASS, {"skin": SKIN, "hair": "short", "hair_color": "#6a3a30", "head": 1.75, "eyes": 2.2, "belly": 0.8, "bulk": 1.3, "limb": 1.35, "legs": 0.76, "top": "jacket", "top_color": "#8c649c", "top_trim": "#ffe078", "vee": 0.05, "sleeve": 0.5, "legs_color": "#f0ece0", "trouser": 0.5, "boot": 0.1, "shoe_color": "#2c2430", "wear": [["beret", "#6c4c74"], ["tuba", "#ffd860", "#e0a038"]]}, BAND],
	"trumpet": [BRASS, {"skin": "#d89870", "hair": "tail", "hair_color": "#40304c", "head": 1.75, "eyes": 2.4, "bust": 0.4, "limb": 1.3, "legs": 0.8, "top": "jacket", "top_color": "#4c6090", "top_trim": "#ffe078", "vee": 0.05, "sleeve": 0.5, "legs_color": "#f0ece0", "trouser": 0.5, "boot": 0.2, "shoe_color": "#2c2430", "gun": "trumpet", "wear": [["beret", "#3c4c6c"]]}, BAND],
	"drum": [BRASS, {"skin": SKIN, "hair": "none", "beard": 0.16, "beard_color": "#e8e4e0", "brow": 1.8, "head": 1.75, "eyes": 2.0, "nose": 1.6, "bulk": 1.1, "limb": 1.3, "legs": 0.76, "top": "jacket", "top_color": "#c06038", "top_trim": "#ffe078", "vee": 0.05, "sleeve": 0.5, "legs_color": "#f0ece0", "trouser": 0.5, "boot": 0.1, "shoe_color": "#2c2430", "wear": [["beret", "#7a3c28"], ["drum", "#c84838", "#fff0d0"]]}, BAND]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var jobs: Dictionary = {}
	for hero: String in ["hero1", "hero2"]:
		jobs[hero + "_p"] = [ALL[hero][0], (ALL[hero][1] as Dictionary).merged({"gun": "pistol"}), HERO_AIM]
		jobs[hero + "_g"] = [ALL[hero][0], (ALL[hero][1] as Dictionary).merged({"gun": "big"}), HERO_AIM]
		jobs[hero + "_x"] = [ALL[hero][0], (ALL[hero][1] as Dictionary).merged({"gun": "knife"}), HERO_ACTS]
	for id: String in ALL:
		if id.begins_with("hero"):
			continue
		var clips: Dictionary = ALL[id][2]
		jobs[id] = [ALL[id][0], ALL[id][1], clips if clips.has("tied") else clips.merged(SOLDIER).merged(DEATHS)]
	var wanted := OS.get_cmdline_user_args()
	for id: String in jobs:
		if not wanted.is_empty() and not id in wanted:
			continue
		var doll := Doll.build(jobs[id][1])
		var job := {"height_px": HEIGHT_PX, "body_m": BODY_M, "views": {"": VIEW}, "clips": jobs[id][2], "palette": Array((jobs[id][0] as String).split(" "))}
		if id.ends_with("_p") or id.ends_with("_g") or id == "soldier":
			_tell_tips(id, doll)
		var made: Dictionary = await SprBake.sheet(self, doll, doll.snap, job)
		var error := SprBake.save(made, OUT + id)
		print("%s: %s, %s" % [id, made.image.get_size(), error_string(error)])
	quit()


## Where the end of the gun is in the picture, for every way of aiming.
func _tell_tips(id: String, doll: Node3D) -> void:
	var view := Basis(Vector3.UP, PI * 0.5 + deg_to_rad(VIEW[0])) * Basis(Vector3.RIGHT, -deg_to_rad(VIEW[1]))
	for clip: String in ["stand~u90", "stand~u45", "stand~f", "stand~d45", "air~d90", "crouch~f"]:
		doll.snap(clip, "loop", 0.0)
		var p: Vector3 = doll.gun.transform * doll.tip
		print("%s %s muzzle %.0f, %.0f" % [id, clip, p.dot(view.x) * HEIGHT_PX / BODY_M, -p.dot(view.y) * HEIGHT_PX / BODY_M])
