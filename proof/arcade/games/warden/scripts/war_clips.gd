class_name WarClips
extends RefCounted
## Motions only this game needs, in the form of the rig kit, and the looks of its people. install() adds them once.

const ALL: Dictionary = {
	"war_parry": {"kind": "move", "strike": "hand_r", "keys": [
		[0.0, "sword"],
		[1.0, {"blade": [-0.85, 0.5, -0.15], "p": [0.0, -0.13, -0.09], "r": [6, -22, 0], "s": [4, 6, 0], "c": [2, 10, 0], "RW": [0.16, 1.36, -0.60], "er": [0.9, -0.7, 0.2], "L": [-0.14, -0.02, -0.36], "fl": [-0.11, 0, -0.46]}, "hit"],
		[2.0, {"blade": [-0.80, 0.58, -0.12], "p": [0.0, -0.15, -0.06], "RW": [0.18, 1.38, -0.54]}],
		[3.0, "sword"]]},
	"war_ready": {"kind": "loop", "keys": [
		[0.0, "sword"],
		[0.5, {"p": [0.004, -0.118, -0.016], "c": [9, 6, 0], "RW": [0.40, 1.02, -0.34], "blade": [-0.05, 0.50, -0.85]}],
		[1.0, "sword"]]},
	"war_drink": {"kind": "move", "keys": [
		[0.0, "sword"],
		[1.0, {"base": "stand", "p": [0, -0.03, 0], "c": [-4, 0, 0], "h": [-14, 0, 0], "LW": [-0.05, 1.56, -0.20], "el": [-1, -0.5, -0.2], "hl": [0, 20, 40], "F": [0.8, 0.9, 0]}],
		[2.0, {"c": [-10, 0, 0], "h": [-30, 0, 0], "LW": [-0.05, 1.62, -0.19]}],
		[3.0, "sword"]]},
	"war_glide": {"kind": "loop", "air": true, "keys": [
		[0.0, {"base": "air", "p": [0, 0.02, 0.04], "r": [14, 0, 0], "s": [2, 0, 0], "c": [-6, 0, 0], "h": [-6, 0, 0], "LW": [-0.34, 1.98, -0.16], "RW": [0.34, 1.98, -0.16], "el": [-1, -0.3, 0.2], "er": [1, -0.3, 0.2], "F": [1, 1, 0], "flh": [-0.11, -0.80, 0.10], "frh": [0.12, -0.70, 0.02], "tl": [50, 0, 0], "tr": [50, 0, 0]}],
		[0.5, {"p": [0, -0.01, 0.06], "r": [18, 0, 3], "flh": [-0.11, -0.74, 0.16], "frh": [0.12, -0.78, 0.10]}],
		[1.0, {"p": [0, 0.02, 0.04], "r": [14, 0, 0], "flh": [-0.11, -0.80, 0.10], "frh": [0.12, -0.70, 0.02]}]]},
	"war_mantle": {"kind": "move", "air": true, "keys": [
		[0.0, {"base": "stand", "p": [0, 0.0, 0.10], "r": [-2, 0, 0], "h": [-20, 0, 0], "F": [0.6, 0.6, 0.3], "LW": [-0.24, 2.0, -0.26], "RW": [0.24, 2.0, -0.26], "el": [-0.8, -1, 0.5], "er": [0.8, -1, 0.5], "fl": [-0.12, 0.16, -0.14], "fr": [0.12, 0.34, -0.18], "tl": [10, 0, 0], "tr": [0, 0, 0]}],
		[1.0, {"p": [0, 0.02, 0.0], "r": [26, 0, 0], "s": [12, 0, 0], "LW": [-0.30, 1.05, -0.40], "RW": [0.30, 1.05, -0.40], "el": [-1, 0.2, 0.6], "er": [1, 0.2, 0.6], "fl": [-0.12, 0.30, -0.05], "fr": [0.12, 0.52, -0.22]}],
		[2.0, {"p": [0, -0.36, -0.02], "r": [34, 0, 0], "LW": [-0.30, 0.52, -0.42], "RW": [0.30, 0.52, -0.40], "fl": [-0.12, 0.0, 0.16], "tl": [40, 0, 0], "fr": [0.12, 0.0, -0.24]}],
		[3.0, "stand"]]},
	"war_kneel": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0, -0.42, 0.04], "r": [10, 0, 0], "s": [10, 0, 0], "c": [8, 0, 0], "h": [16, 0, 0], "RW": [0.16, 0.72, -0.36], "LW": [-0.16, 0.70, -0.40], "er": [0.8, -0.6, 0.4], "el": [-0.8, -0.6, 0.4], "F": [0.4, 0.9, 0], "fl": [-0.12, 0, -0.36], "fr": [0.14, 0.0, 0.34], "tr": [62, -8, 0], "tl": [0, 4, 0], "blade": [-0.2, -0.8, -0.6]}],
		[0.5, {"p": [0, -0.43, 0.04], "c": [10, 0, 0]}],
		[1.0, {"p": [0, -0.42, 0.04], "c": [8, 0, 0]}]]},
}


## Ready walks with other arms: what the hands do is laid over what the legs do.
static func _with_arms(from: Dictionary, arms: Dictionary) -> Dictionary:
	var out: Dictionary = from.duplicate(true)
	for key: Array in out.keys:
		if key[1] is String:
			key[1] = {"base": key[1]}
		for k: String in ["L", "R", "LW", "RW", "el", "er", "hl", "hr", "blade"]:
			key[1].erase(k)
		key[1].merge(arms, true)
	return out


static func install() -> void:
	if RigClips.has("war_parry"):
		return
	for id: String in ALL:
		RigClips.add(id, ALL[id])
	var hold := {"LW": [-0.24, 1.18, -0.40], "RW": [0.24, 1.18, -0.40], "el": [-0.9, -0.8, 0.2], "er": [0.9, -0.8, 0.2], "hl": [0, 0, 60], "hr": [0, 0, 60], "F": [0.5, 0.5, 0.2]}
	var shield := {"LW": [-0.10, 1.24, -0.44], "RW": [0.34, 1.06, 0.02], "el": [-1, -0.5, 0.1], "er": [0.8, 0, 1], "hl": [0, 0, 40], "blade": [0.0, 0.25, -1.0], "F": [1, 1, 0]}
	# the halves of a walk are mirrored, so a thing in both hands stays where it is; a shield must not change the arm
	var step: Dictionary = RigClipsStand.ALL["walk"]
	RigClips.add("war_carry", _with_arms(RigClipsStand.ALL["idle"], hold))
	RigClips.add("war_carry_walk", _with_arms(step, hold))
	RigClips.add("war_shield", _with_arms(RigClipsStand.ALL["guard_idle"], shield))
	RigClips.add("war_shield_walk", _with_arms(RigClipsStand.ALL["walk_f"], shield))


static func _c(hex: String) -> Color:
	return Color.html(hex)


## The people of Hollow Tor.
static func looks() -> Dictionary:
	var all: Dictionary = {}
	# the new warden: small cape and long scarf the colour of fire, the only warm red on the island
	all["hero"] = {"name": "Wren", "height": 1.74, "legs": 1.03, "bulk": 0.96, "limb": 0.92, "shoulders": 0.98, "hips": 1.04, "waist": 0.90, "bust": 0.30, "neck_wide": 0.88, "hands": 1.04,
		"skin": _c("d8a27e"), "hair": "bob", "hair_color": _c("3a2a30"), "brow_color": _c("2c1f24"), "eye_color": _c("3a5a5a"), "jaw": 0.88, "eyes": 1.12, "lash": 1.3, "nose": 0.9, "gaunt": 0.4,
		"top": "jacket", "top_color": _c("e6dcc4"), "top_trim": _c("2f4a5c"), "vee": 0.10, "loose": 0.010, "sleeve": 0.44, "sleeve_loose": 0.016, "cuff": 0.004,
		"glove_color": _c("5a3c2c"), "legs_color": _c("2f3f50"), "trouser": 0.60, "trouser_loose": 0.024, "trouser_folds": 0.006, "boot": 0.30, "boot_loose": 0.010, "shoe_color": _c("5a3c2c"), "shoe_trim": _c("c99a4a"),
		"belt_color": _c("5a3c2c"), "belt_high": 0.026, "buckle": _c("d9aa54"), "scarf": 0.78, "scarf_color": _c("e2482a"), "coat": 0.30, "coat_color": _c("2f4a5c"), "coat_trim": _c("c99a4a"), "pads": 0.72, "plate_color": _c("8a93a0"), "plate_trim": _c("c99a4a")}
	var sea := {"skin": _c("7f9a94"), "hair": "none", "mask": "full", "mask_color": _c("cfd8cf"), "mask_trim": _c("35504e"), "glow": _c("7dffe0"), "eye_color": _c("0f1a1a")}
	all["drowned"] = sea.merged({"name": "Drowned Hand", "height": 1.76, "bulk": 1.0, "arms": 1.05, "belly": 0.25, "top": "shirt", "top_color": _c("4c6660"), "top_trim": _c("35504e"), "loose": 0.024, "sleeve": 0.36, "sleeve_loose": 0.030,
		"legs_color": _c("43433c"), "trouser": 0.62, "trouser_loose": 0.040, "trouser_folds": 0.009, "shoes": "bare", "belt_color": _c("6b5a3c"), "belt_ends": 0.30, "glove_color": _c("7f9a94")})
	all["reaver"] = sea.merged({"name": "Tide Reaver", "height": 1.80, "legs": 1.07, "bulk": 0.90, "limb": 0.86, "waist": 0.84, "top": "tank", "top_color": _c("2c3d52"), "neckline": 1.38, "wrap": [0.24, 0.555, _c("8c2f3f"), 0.005],
		"legs_color": _c("22303f"), "trouser": 0.70, "trouser_loose": 0.012, "boot": 0.24, "boot_loose": 0.008, "shoe_color": _c("15202b"), "belt_color": _c("8c2f3f"), "belt_ends": 0.42, "scarf": 0.50, "scarf_color": _c("8c2f3f"), "mask_trim": _c("8c2f3f")})
	all["bulwark"] = sea.merged({"name": "Gate Bulwark", "height": 1.90, "bulk": 1.35, "limb": 1.2, "shoulders": 1.22, "waist": 1.15, "neck_wide": 1.2, "hands": 1.15, "top": "shirt", "top_color": _c("56514a"), "loose": 0.010, "sleeve": 0.42, "sleeve_loose": 0.008,
		"pads": 1.25, "plate_color": _c("7d7a70"), "plate_trim": _c("b98a3c"), "knee_pads": _c("7d7a70"), "legs_color": _c("3c3a38"), "trouser": 0.64, "trouser_loose": 0.020, "boot": 0.34, "boot_loose": 0.012, "shoe_color": _c("2b2a2a"), "belt_color": _c("b98a3c"), "belt_high": 0.045, "coat": 0.36, "coat_color": _c("56514a"), "coat_trim": _c("b98a3c")})
	all["witch"] = sea.merged({"name": "Lamp Caller", "height": 1.72, "bulk": 0.84, "limb": 0.80, "shoulders": 0.90, "top": "jacket", "top_color": _c("4a3a66"), "top_trim": _c("d8b45a"), "vee": 0.04, "loose": 0.024, "sleeve": 0.46, "sleeve_loose": 0.080, "cuff": 0.003,
		"legs_color": _c("2f2742"), "trouser": 0.76, "trouser_loose": 0.05, "shoe_color": _c("1c1828"), "coat": 0.66, "coat_color": _c("4a3a66"), "coat_trim": _c("d8b45a"), "coat_wide": 1.8, "hat": "wide", "hat_color": _c("352a4c"), "belt_color": _c("d8b45a"), "glow": _c("ffd27a"), "cape": 0.34, "cape_color": _c("352a4c"), "cape_trim": _c("d8b45a")})
	all["tolman"] = {"name": "Quarry Tolman", "height": 1.92, "legs": 0.88, "arms": 1.12, "bulk": 1.62, "limb": 1.5, "shoulders": 1.36, "hips": 1.2, "waist": 1.35, "belly": 0.4, "neck_wide": 1.5, "hands": 1.5, "head": 0.92,
		"skin": _c("6d6a66"), "hair": "none", "mask": "machine", "mask_color": _c("8b8578"), "mask_trim": _c("4d5a48"), "glow": _c("ffb04a"), "top": "none", "sash": _c("4d5a48"), "machine": true, "pads": 1.6, "plate_color": _c("8b8578"), "plate_trim": _c("4d5a48"),
		"legs_color": _c("4a453e"), "trouser": 0.60, "trouser_loose": 0.012, "boot": 0.30, "boot_loose": 0.02, "shoe_color": _c("6d6a66"), "shoe_big": 1.35, "belt_color": _c("4d5a48"), "belt_high": 0.05, "wrap": [0.30, 0.555, _c("4d5a48"), 0.012]}
	all["boss"] = {"name": "Aldric", "height": 1.92, "legs": 1.05, "bulk": 1.16, "limb": 1.05, "shoulders": 1.16, "waist": 0.92, "skin": _c("b9a596"), "hair": "tail", "hair_color": _c("dcdde2"), "hair_long": 0.46, "beard": 0.12, "beard_color": _c("dcdde2"), "brow": 1.4, "brow_color": _c("b8b9c0"), "age": 0.7, "gaunt": 1.6, "eye_color": _c("ffb04a"),
		"top": "jacket", "top_color": _c("23262f"), "top_trim": _c("d08a34"), "vee": 0.06, "collar": 1.35, "loose": 0.006, "sleeve": 0.48, "sleeve_loose": 0.012, "cuff": 0.006, "pads": 1.2, "plate_color": _c("5b6170"), "plate_trim": _c("d08a34"), "knee_pads": _c("5b6170"),
		"glove_color": _c("3a3030"), "legs_color": _c("1b1d25"), "trouser": 0.60, "trouser_loose": 0.012, "boot": 0.38, "boot_loose": 0.010, "shoe_color": _c("2b2524"), "shoe_trim": _c("d08a34"), "coat": 0.70, "coat_color": _c("23262f"), "coat_trim": _c("d08a34"), "cape": 0.52, "cape_color": _c("4a2320"), "cape_trim": _c("d08a34"), "belt_color": _c("d08a34")}
	all["maud"] = (RigLooks.ALL["oda_ferrin"] as Dictionary).merged({"name": "Maud", "height": 1.60, "beard": 0.0, "hair": "topknot", "hair_color": _c("b9b2ac"), "top_color": _c("7a4a3a"), "coat_color": _c("7a4a3a"), "coat": 0.55, "legs_color": _c("4a4038"), "scarf": 0.30, "scarf_color": _c("4f7f86")}, true)
	all["pell"] = (RigLooks.ALL["pip_arlo"] as Dictionary).merged({"name": "Pell", "top_color": _c("3f7f86"), "top_trim": _c("2a565c"), "hair_color": _c("c9c2a0"), "legs_color": _c("5a4632"), "shoe_color": _c("7a5a34")}, true)
	return all
