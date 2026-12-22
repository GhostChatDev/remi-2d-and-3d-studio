class_name StrLooks
extends RefCounted
## The four people of Lantern Row as looks for RigBody3 (fields: see RigLooks), drawn for sprites of about 110 px:
## big heads and hands, few and strong colours. ALT holds the cloth colours of the second costume.

static func _c(hex: String) -> Color:
	return Color.html(hex)


static var ALL: Dictionary = {
	# the kite maker: light and upright, short sky-blue jacket, white wide trousers, long ribbons that fly behind her
	"suna": {"name": "Suna Ash", "height": 1.74, "legs": 1.05, "bulk": 0.94, "limb": 0.96, "shoulders": 0.94, "hips": 1.06, "waist": 0.86, "bust": 0.45, "neck_wide": 0.88, "head": 1.20, "hands": 1.16,
		"skin": _c("e3a878"), "hair": "tail", "hair_color": _c("2b2036"), "hair_long": 0.62, "hair_tie": _c("ff6a3c"), "lips": _c("b8483c"), "jaw": 0.88, "chin": 0.85, "brow": 0.9, "nose": 0.85, "eyes": 1.35, "lash": 1.7, "eye_color": _c("2b2036"), "gaunt": 0.3,
		"top": "jacket", "top_color": _c("3f9fd8"), "top_trim": _c("fff2d2"), "vee": 0.16, "loose": 0.012, "waist_y": 1.03, "sleeve": 0.20, "sleeve_loose": 0.040, "cuff": 0.004, "folds": 0.006,
		"wrap": [0.34, 0.555, _c("fff2d2"), 0.004], "glove_color": _c("fff2d2"), "finger_color": _c("e3a878"),
		"legs_color": _c("f0e6d2"), "trouser": 0.72, "trouser_loose": 0.062, "trouser_cuff": 0.004, "trouser_folds": 0.010, "boot": 0.07, "boot_loose": 0.006, "shoe_color": _c("ff6a3c"), "shoe_trim": _c("ffd84a"),
		"belt_color": _c("ff6a3c"), "belt_high": 0.040, "belt_ends": 0.50, "scarf": 0.86, "scarf_color": _c("ff6a3c")},
	# the stone cutter: a wall of a man, bald, grey beard full of dust, one leather strap, rust-red trousers
	"bram": {"name": "Bram Oxley", "height": 1.96, "legs": 0.93, "bulk": 1.62, "limb": 1.44, "shoulders": 1.34, "hips": 1.20, "waist": 1.30, "belly": 0.50, "neck_wide": 1.5, "arms": 1.04, "hands": 1.42, "head": 1.14,
		"skin": _c("b9764e"), "hair": "none", "beard": 0.16, "beard_color": _c("cfc6b4"), "brow_color": _c("cfc6b4"), "brow": 1.9, "brow_tilt": 0.28, "jaw": 1.2, "nose": 1.35, "eyes": 1.1, "eye_color": _c("241a22"),
		"top": "none", "sash": _c("5a3a26"), "wrap": [0.36, 0.555, _c("d8c69a"), 0.010], "glove_color": _c("b9764e"),
		"legs_color": _c("8a3430"), "trouser": 0.66, "trouser_loose": 0.034, "trouser_folds": 0.008, "boot": 0.26, "boot_loose": 0.012, "shoe_color": _c("4a3428"), "shoe_trim": _c("d9a441"), "shoe_big": 1.2,
		"belt_color": _c("5a3a26"), "belt_high": 0.050, "buckle": _c("f0c04a")},
	# the courier: small and quick, crest of red hair, yellow hooded top, short dark trousers, huge green shoes
	"juno": {"name": "Juno Pike", "height": 1.64, "legs": 1.00, "bulk": 0.98, "limb": 0.98, "shoulders": 0.95, "hips": 1.02, "waist": 0.92, "bust": 0.25, "neck_wide": 0.86, "head": 1.30, "hands": 1.30,
		"skin": _c("c07a4c"), "hair": "crest", "hair_color": _c("f2405a"), "brow_color": _c("5a2030"), "eyes": 1.45, "lash": 1.5, "jaw": 0.92, "chin": 0.85, "nose": 0.8, "brow": 1.0, "brow_tilt": 0.20, "eye_color": _c("1c1420"), "gaunt": 0.2,
		"top": "hoodie", "top_color": _c("ffc82e"), "top_trim": _c("e08a1c"), "loose": 0.020, "waist_y": 1.0, "sleeve": 0.26, "sleeve_loose": 0.026, "cuff": 0.004,
		"wrap": [0.42, 0.555, _c("2fae7a"), 0.006], "glove_color": _c("2fae7a"), "finger_color": _c("c07a4c"), "glove_fat": 1.1,
		"legs_color": _c("3a3f7a"), "trouser": 0.44, "trouser_loose": 0.040, "trouser_cuff": 0.004, "boot": 0.10, "boot_loose": 0.014, "shoe_color": _c("2fae7a"), "shoe_trim": _c("f4f1e8"), "sole_color": _c("f4f1e8"), "shoe_big": 1.36,
		"belt_color": _c("f2405a"), "belt_high": 0.024},
	# the glass blower: tall and cold, plum coat with ember trim, white hair up, long glowing gloves
	"vesna": {"name": "Vesna Kolar", "height": 1.88, "legs": 1.06, "bulk": 0.96, "limb": 0.94, "shoulders": 1.00, "hips": 1.04, "waist": 0.84, "bust": 0.42, "neck_wide": 0.88, "head": 1.22, "hands": 1.24,
		"skin": _c("f0c8a8"), "hair": "topknot", "hair_color": _c("eae6f2"), "hair_tie": _c("ff8a2e"), "brow_color": _c("8a7f9a"), "lips": _c("a82a4a"), "jaw": 0.86, "chin": 0.85, "brow": 0.9, "brow_tilt": 0.2, "nose": 0.95, "eyes": 1.25, "lash": 1.8, "eye_color": _c("2a1636"), "gaunt": 0.5,
		"top": "jacket", "top_color": _c("7a4aa4"), "top_trim": _c("38304e"), "vee": 0.15, "loose": 0.006, "collar": 1.4, "sleeve": 0.30, "sleeve_loose": 0.016, "cuff": 0.008,
		"wrap": [0.30, 0.555, _c("ff8a2e"), 0.007], "glove_color": _c("ff8a2e"), "glove_fat": 1.12, "legs_color": _c("38304e"), "trouser": 0.60, "trouser_loose": 0.008, "boot": 0.38, "boot_loose": 0.010, "shoe_color": _c("8c4a34"), "shoe_trim": _c("ffce6a"),
		"coat": 0.60, "coat_color": _c("7a4aa4"), "coat_trim": _c("ff8a2e"), "belt_color": _c("ffce6a"), "belt_high": 0.022},
}

static var ALT: Dictionary = {
	"suna": {"hair_color": _c("8a4a24"), "hair_tie": _c("f2d23c"), "top_color": _c("d84a5c"), "legs_color": _c("4a4668"), "shoe_color": _c("f2d23c"), "shoe_trim": _c("fff2d2"), "belt_color": _c("f2d23c"), "scarf_color": _c("f2d23c")},
	"bram": {"skin": _c("d8a47c"), "glove_color": _c("d8a47c"), "beard_color": _c("6a3420"), "brow_color": _c("6a3420"), "legs_color": _c("2f6a72"), "wrap": [0.36, 0.555, _c("e0d8c4"), 0.010]},
	"juno": {"hair_color": _c("58c8f0"), "top_color": _c("e8632e"), "top_trim": _c("a83a24"), "wrap": [0.42, 0.555, _c("3a6ac8"), 0.006], "glove_color": _c("3a6ac8"), "legs_color": _c("3c5a4a"), "shoe_color": _c("3a6ac8"), "belt_color": _c("58c8f0")},
	"vesna": {"hair_color": _c("30283c"), "hair_tie": _c("5cf0c0"), "brow_color": _c("30283c"), "top_color": _c("d8dce8"), "top_trim": _c("2c4a5e"), "wrap": [0.30, 0.555, _c("2fb89a"), 0.007], "glove_color": _c("2fb89a"), "coat_color": _c("d8dce8"), "coat_trim": _c("2fb89a"), "legs_color": _c("2c4a5e"), "shoe_color": _c("3c4a5c")},
}


static func alt(id: String) -> Dictionary:
	return (ALL[id] as Dictionary).merged(ALT[id], true)
