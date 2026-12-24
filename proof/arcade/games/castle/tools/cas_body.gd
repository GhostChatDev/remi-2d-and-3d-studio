class_name CasBody
extends Node3D
## A person of the castle for the bake: the kit's body with a look of ours and the house's own arms in the hands.
## Only the bake tool uses it; the game shows the finished sheets.

const _BLADE := Color("#dfe8f4")
const _GOLD := Color("#d8a848")
const _WOOD := Color("#7a5236")
const _IRON := Color("#6f7c92")

static func _c(hex: String) -> Color:
	return Color.html(hex)


static var LOOKS: Dictionary = {
	# the warden of the candles: a lamplighter's saffron coat, a flat hat and a copper braid (braid and coat tails are drawn by the game, so they follow)
	"hero": {"height": 1.82, "legs": 1.05, "bulk": 0.98, "limb": 0.95, "shoulders": 1.0, "waist": 0.88, "head": 1.16, "hands": 1.08, "skin": _c("d89c78"),
		"hair": "swept", "hair_color": _c("b8502c"), "hat": "wide", "hat_color": _c("4a7090"), "brow_color": _c("6a3420"), "eye_color": _c("3a5a7a"), "top": "jacket", "top_color": _c("eaa62c"), "top_trim": _c("fff0cc"), "vee": 0.22,
		"loose": 0.010, "collar": 1.5, "sleeve": 0.44, "sleeve_loose": 0.020, "cuff": 0.012, "glove_color": _c("34506a"), "legs_color": _c("34506a"), "trouser": 0.60, "trouser_loose": 0.010,
		"boot": 0.36, "boot_loose": 0.012, "shoe_color": _c("5a3a34"), "shoe_trim": _c("d8a848"), "coat": 0.22, "coat_color": _c("eaa62c"), "coat_trim": _c("fff0cc"), "belt_color": _c("5a3a34"), "belt_high": 0.022},
	"footman": {"height": 1.74, "bulk": 0.55, "limb": 0.62, "shoulders": 0.98, "waist": 0.62, "hips": 0.8, "neck_wide": 0.55, "head": 1.1, "hands": 1.15, "skin": _c("e2d8bc"), "hair": "none", "mask": "full", "mask_color": _c("f2ead2"), "mask_trim": _c("8a7a5c"), "glow": _c("ff6a3a"),
		"top": "tank", "top_color": _c("5a4a78"), "neckline": 1.36, "glove_color": _c("e2d8bc"), "legs_color": _c("4a4066"), "trouser": 0.36, "trouser_loose": 0.03, "shoes": "bare", "shoe_color": _c("e2d8bc"), "belt_color": _c("a8763e"), "belt_ends": 0.3},
	"archer": {"height": 1.72, "bulk": 0.55, "limb": 0.62, "shoulders": 0.92, "waist": 0.62, "neck_wide": 0.55, "head": 1.1, "hands": 1.15, "skin": _c("e2d8bc"), "hair": "none", "mask": "full", "mask_color": _c("f2ead2"), "mask_trim": _c("8a7a5c"), "glow": _c("7affc0"),
		"hat": "wide", "hat_color": _c("3f7a5a"), "top": "shirt", "top_color": _c("3f7a5a"), "top_trim": _c("c8b070"), "loose": 0.01, "sleeve": 0.2, "glove_color": _c("e2d8bc"), "legs_color": _c("5a4a3a"), "trouser": 0.5, "trouser_loose": 0.03, "shoes": "bare", "shoe_color": _c("e2d8bc"), "cape": 0.3, "cape_color": _c("2f5a4a")},
	"plate": {"height": 1.90, "legs": 0.96, "bulk": 1.3, "limb": 1.2, "shoulders": 1.25, "hands": 1.3, "skin": _c("20242e"), "hair": "none", "mask": "machine", "mask_color": _c("8fa0b8"), "mask_trim": _c("c89a48"), "glow": _c("ff4040"), "top": "shirt", "top_color": _c("3a4458"), "top_trim": _c("c89a48"),
		"glove_color": _c("6a7a92"), "machine": true, "pads": 1.35, "plate_color": _c("8fa0b8"), "plate_trim": _c("c89a48"), "legs_color": _c("3a4458"), "trouser": 0.8, "boot": 0.3, "boot_loose": 0.02, "shoe_color": _c("8fa0b8"), "shoe_big": 1.25, "cape": 0.2, "cape_color": _c("7a2a34")},
	"maid": {"height": 1.70, "bulk": 0.8, "limb": 0.75, "shoulders": 0.84, "waist": 0.74, "bust": 0.4, "neck_wide": 0.75, "skin": _c("b8d4dc"), "hair": "bob", "hair_color": _c("3a4a66"), "eyes": 1.4, "eye_color": _c("e8405a"), "top": "jacket", "top_color": _c("40587c"), "top_trim": _c("e8f4f4"), "vee": 0.1, "collar": 1.8,
		"loose": 0.008, "sleeve": 0.44, "sleeve_loose": 0.03, "glove_color": _c("b8d4dc"), "legs_color": _c("30405e"), "trouser": 0.8, "trouser_loose": 0.06, "coat": 0.72, "coat_color": _c("40587c"), "coat_trim": _c("e8f4f4"), "coat_wide": 2.9, "belt_color": _c("e8f4f4"), "belt_high": 0.035},
	"cook": {"height": 1.70, "legs": 0.86, "bulk": 1.35, "limb": 1.25, "shoulders": 1.1, "belly": 1.0, "waist": 1.4, "hips": 1.2, "hands": 1.35, "head": 1.12, "skin": _c("8aa868"), "hair": "none", "beard": 0.05, "beard_color": _c("5a4030"), "jaw": 1.25, "nose": 1.5, "brow": 1.6, "brow_tilt": 0.3, "top": "tank", "top_color": _c("e8dcc4"), "neckline": 1.42,
		"loose": 0.02, "glove_color": _c("8aa868"), "legs_color": _c("7a4438"), "trouser": 0.6, "trouser_loose": 0.03, "boot": 0.2, "shoe_color": _c("4a2e2a"), "belt_color": _c("a83a34"), "belt_ends": 0.4, "coat": 0.0},
	"butler": {"height": 1.98, "legs": 0.95, "bulk": 1.5, "limb": 1.35, "shoulders": 1.35, "hips": 1.1, "hands": 1.5, "head": 0.86, "skin": _c("c0a8c8"), "hair": "swept", "hair_color": _c("241c30"), "jaw": 1.3, "brow": 1.8, "brow_tilt": 0.35, "gaunt": 2.0, "eyes": 0.8, "eye_color": _c("ffb040"), "top": "jacket", "top_color": _c("3c3858"), "top_trim": _c("f0e8d8"), "vee": 0.34,
		"collar": 1.8, "sleeve": 0.5, "sleeve_loose": 0.01, "glove_color": _c("f0e8d8"), "legs_color": _c("58546c"), "trouser": 0.8, "trouser_loose": 0.01, "shoe_color": _c("241c30"), "coat": 0.55, "coat_color": _c("3c3858"), "coat_trim": _c("a83a4a")},
	# the lords of the house
	"doorman": {"height": 1.96, "legs": 0.92, "bulk": 1.5, "limb": 1.4, "shoulders": 1.45, "hands": 1.5, "head": 0.95, "skin": _c("241c28"), "hair": "none", "mask": "machine", "mask_color": _c("d8a848"), "mask_trim": _c("7a2030"), "glow": _c("ff5030"), "top": "shirt", "top_color": _c("5a2030"), "top_trim": _c("d8a848"), "glove_color": _c("a87a30"),
		"machine": true, "pads": 1.7, "plate_color": _c("8a2c3c"), "plate_trim": _c("e8bc58"), "knee_pads": _c("d8a848"), "legs_color": _c("40202c"), "trouser": 0.8, "boot": 0.36, "boot_loose": 0.03, "shoe_color": _c("8a2c3c"), "shoe_big": 1.35, "cape": 0.62, "cape_color": _c("34284c"), "cape_trim": _c("d8a848")},
	"archivist": {"height": 1.90, "legs": 1.05, "bulk": 0.7, "limb": 0.7, "shoulders": 1.05, "waist": 0.7, "neck_wide": 0.7, "head": 1.08, "hands": 1.4, "skin": _c("d4ccb4"), "hair": "tail", "hair_color": _c("b8b0c8"), "hair_long": 0.5, "beard": 0.24, "beard_color": _c("d8d0e0"), "age": 1.0, "gaunt": 2.5, "nose": 1.5, "eyes": 1.5, "eye_color": _c("40ffc0"), "top": "jacket", "top_color": _c("2f6a5c"), "top_trim": _c("e0c070"),
		"vee": 0.12, "collar": 2.2, "loose": 0.03, "sleeve": 0.52, "sleeve_loose": 0.11, "glove_color": _c("d4ccb4"), "legs_color": _c("224a44"), "trouser": 0.8, "trouser_loose": 0.09, "coat": 0.9, "coat_color": _c("2f6a5c"), "coat_trim": _c("e0c070"), "coat_wide": 3.0, "belt_color": _c("e0c070"), "belt_ends": 0.6, "scarf": 0.7, "scarf_color": _c("8a3a6a")},
	# not a pale lord with a cape: a porcelain face and a peacock green evening coat, all buttons and long tails
	"host": {"height": 1.98, "legs": 1.08, "bulk": 0.95, "limb": 0.9, "shoulders": 1.2, "waist": 0.74, "head": 1.08, "hands": 1.3, "skin": _c("f4ecd8"), "hair": "none", "mask": "full", "mask_color": _c("fff6e4"), "mask_trim": _c("e8b040"), "glow": _c("ffb030"), "top": "jacket", "top_color": _c("1f8a78"), "top_trim": _c("f4d070"),
		"vee": 0.4, "collar": 2.2, "loose": 0.01, "sleeve": 0.52, "sleeve_loose": 0.03, "cuff": 0.03, "glove_color": _c("fff6e4"), "legs_color": _c("2a4a5c"), "trouser": 0.8, "boot": 0.12, "shoe_color": _c("1c1c2c"), "shoe_trim": _c("e8b040"), "coat": 0.9, "coat_color": _c("1f8a78"), "coat_trim": _c("f4d070"), "belt_color": _c("e8b040"), "scarf": 0.3, "scarf_color": _c("f4ecd8")},
	"librarian": {"height": 1.62, "bulk": 0.8, "limb": 0.8, "shoulders": 0.86, "waist": 0.8, "bust": 0.4, "head": 1.1, "skin": _c("a87858"), "hair": "topknot", "hair_color": _c("8a90a8"), "age": 0.5, "eyes": 1.4, "eye_color": _c("2a3a2a"), "top": "jacket", "top_color": _c("4a7a5a"), "top_trim": _c("f0e0b0"), "vee": 0.16, "collar": 1.6, "loose": 0.015, "sleeve": 0.46, "sleeve_loose": 0.05,
		"legs_color": _c("3a4a3a"), "trouser": 0.8, "trouser_loose": 0.05, "coat": 0.6, "coat_color": _c("4a7a5a"), "coat_trim": _c("f0e0b0"), "belt_color": _c("c86a3a"), "belt_high": 0.03, "scarf": 0.4, "scarf_color": _c("c86a3a")},
}

const LONG: Dictionary = {"sword": 1.03, "knife": 0.59, "chime": 1.29, "spear": 1.53, "maul": 1.0}     # metres from the fist to the end

var rig: RigBody3
var names: Dictionary = {}       # our clip name -> [clip of the kit, thing in the right hand, thing in the left hand]
var _held: Array[Node3D] = []
var _now: String = "?"


static func build(id: String, clips: Dictionary) -> CasBody:
	var b := CasBody.new()
	b.rig = RigBody3.build(LOOKS[id])
	b.add_child(b.rig)
	b.names = clips
	return b


func key_places(clip: String, phase: String, n: int) -> PackedFloat32Array:
	return rig.key_places(names[clip][0], phase, n)


## Where a joint is; "tip" is the end of what the right hand holds, or the hand itself.
func joint(id: String) -> Vector3:
	var thing := _now.get_slice(" ", 0)
	if id != "tip" or not LONG.has(thing):
		return rig.joint("hand_r" if id == "tip" else id)
	var grip := _held[0].get_child(0) as Node3D
	return rig.transform * rig.skeleton.transform * rig.skeleton.get_bone_global_pose(RigBones.HAND_R) * grip.transform * Vector3(0, 0, -LONG[thing])


func snap(clip: String, phase: String, t: float) -> void:
	var spec: Array = names[clip]
	var things: String = "%s %s" % [spec[1], spec[2] if spec.size() > 2 else ""]
	if things != _now:
		_now = things
		for h in _held:
			h.free()
		_held.clear()
		if spec[1] != "":
			_give(RigBones.HAND_R, spec[1])
		if spec.size() > 2:
			_give(RigBones.HAND_L, spec[2])
	rig.snap(spec[0], phase, t)
	if spec.size() > 3 and not _held.is_empty():       # the arm of a punch, but the thing in the hand points this way
		var bone := rig.skeleton.get_bone_global_pose(RigBones.HAND_R).basis.orthonormalized()
		var ways: Array = spec[3]
		var i: int = {"startup": 0, "active": 1, "recovery": 2}.get(phase, 1)
		var way: Vector3 = (ways[mini(i, ways.size() - 1)] as Vector3).normalized()
		var up := Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK
		(_held[0].get_child(0) as Node3D).basis = bone.inverse() * Basis.looking_at(way, up)


func _give(bone: int, kind: String) -> void:
	var hook := BoneAttachment3D.new()
	rig.skeleton.add_child(hook)
	hook.bone_idx = bone
	_held.append(hook)
	var side := 1.0 if bone == RigBones.HAND_R else -1.0
	var d: Vector3 = RigBones.arm_dir(side)
	var a := deg_to_rad(RigBones.ARM_REST_DEG)
	var palm := Vector3(-cos(a) * side, -sin(a), 0)
	var grip := Node3D.new()
	hook.add_child(grip)
	grip.transform = Transform3D(Basis(palm, d, Vector3.BACK * side).orthonormalized(), d * 0.088 + palm * 0.03)
	match kind:                    # -Z runs out of the fist on the side of the thumb; nothing thinner than 1.5 small pixels
		"sword": _blade(grip, 0.92, 0.075, _BLADE, _GOLD)
		"knife": _blade(grip, 0.48, 0.07, _BLADE, _IRON)
		"chime": _blade(grip, 1.18, 0.12, _c("a8f0e0"), _GOLD)
		"cleaver":
			_box(grip, Vector3(0, 0, 0.02), Vector3(0.06, 0.06, 0.2), _WOOD)
			_box(grip, Vector3(0, 0.05, -0.28), Vector3(0.06, 0.24, 0.38), _BLADE)
		"spear":
			_box(grip, Vector3(0, 0, -0.35), Vector3(0.06, 0.06, 1.7), _WOOD)
			_box(grip, Vector3(0, 0, -1.2), Vector3(0.10, 0.10, 0.1), _GOLD)
			_box(grip, Vector3(0, 0, -1.38), Vector3(0.07, 0.13, 0.3), _BLADE)
		"maul":
			_box(grip, Vector3(0, 0, -0.3), Vector3(0.07, 0.07, 1.0), _WOOD)
			_box(grip, Vector3(0, 0, -0.86), Vector3(0.26, 0.5, 0.28), _IRON)
			_box(grip, Vector3(0, 0, -0.86), Vector3(0.28, 0.1, 0.3), _GOLD)
		"hammer":
			_box(grip, Vector3(0, 0, -0.35), Vector3(0.08, 0.08, 1.2), _WOOD)
			_box(grip, Vector3(0, 0, -1.0), Vector3(0.36, 0.66, 0.36), _GOLD)
			_box(grip, Vector3(0, 0, -1.0), Vector3(0.38, 0.2, 0.38), _c("7a2030"))
		"rope":
			_box(grip, Vector3(0, 0, -0.06), Vector3(0.07, 0.07, 0.26), _GOLD)
		"cane":
			_box(grip, Vector3(0, 0, -0.42), Vector3(0.055, 0.055, 1.2), _c("50406a"))
			_box(grip, Vector3(0, 0, 0.2), Vector3(0.11, 0.11, 0.11), _GOLD)
		"bow":
			_box(grip, Vector3(0, 0.02, -0.2), Vector3(0.07, 0.07, 0.6), _WOOD)
			_box(grip, Vector3(0, 0.02, -0.42), Vector3(0.6, 0.07, 0.07), _IRON)
		"shield":
			_box(grip, Vector3(-0.08, 0, 0), Vector3(0.08, 0.62, 0.62), _c("5a6a88"))
			_box(grip, Vector3(-0.10, 0, 0), Vector3(0.09, 0.2, 0.2), _GOLD)
		"plate": _box(grip, Vector3(0, 0.05, -0.12), Vector3(0.05, 0.3, 0.3), _c("f0f4f4"))
		"book":
			_box(grip, Vector3(0, 0.04, -0.12), Vector3(0.12, 0.32, 0.4), _c("8a3a6a"))
			_box(grip, Vector3(0, 0.0, -0.12), Vector3(0.08, 0.32, 0.36), _c("f0e6cc"))
		"lamp":
			_box(grip, Vector3(0, 0.12, 0), Vector3(0.16, 0.22, 0.16), _c("ffe08a"))
			_box(grip, Vector3(0, 0.25, 0), Vector3(0.2, 0.05, 0.2), _GOLD)
			_box(grip, Vector3(0, 0.0, 0), Vector3(0.2, 0.05, 0.2), _GOLD)


func _blade(at: Node3D, long: float, wide: float, steel: Color, guard: Color) -> void:
	_box(at, Vector3(0, 0, 0.03), Vector3(0.05, 0.05, 0.18), _c("4a3038"))
	_box(at, Vector3(0, 0, -0.10), Vector3(0.06, 0.22, 0.06), guard)
	_box(at, Vector3(0, 0, -0.12 - long * 0.42), Vector3(0.06, wide, long * 0.84), steel)
	_box(at, Vector3(0, 0, -0.12 - long * 0.9), Vector3(0.055, wide * 0.6, long * 0.2), steel)


static func _box(at: Node3D, where: Vector3, size: Vector3, colour: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	b.material = paint
	m.mesh = b
	m.position = where
	at.add_child(m)
