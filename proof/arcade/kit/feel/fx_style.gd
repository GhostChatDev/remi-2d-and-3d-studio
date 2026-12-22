class_name FxStyle
extends Resource
## How the feel of a game looks: colours from dark to light, and how much of everything. One for the hero, or one for the whole game.
##   var style := FxStyle.from({"blade": ["0f3a52", "23808a", "6fd3be", "c8fbe2", "ffffff"], "signature": ["twelfth_blow"], "loose": [{"kind": "tail"}, {"kind": "coat"}]})
##   FxFeel.wear(hero, style)
## Every ramp has five colours: the dark line around a thing, then shade, body, light, and the brightest spot.
## Sizes follow the hero: all px here are those of a body 60 px tall.

@export var blade: PackedColorArray = ramp(["0f3a52", "23808a", "6fd3be", "c8fbe2", "ffffff"])     # the light a blade leaves
@export var spark: PackedColorArray = ramp(["a8352c", "f2742f", "ffc452", "fff3b8", "ffffff"])     # a hit
@export var guard: PackedColorArray = ramp(["1c2f6e", "3a7af0", "9ae0ff", "d8f6ff", "ffffff"])     # a guarded blow, a parry
@export var ghost: PackedColorArray = ramp(["23808a", "1d5f78", "1f3a5a"])                         # after-images: body, every second row, the last ones
@export var dust: Dictionary = {                 # by the ground that the events name: shade, body, light
	"stone": ramp(["4a4560", "786a86", "b7a7a6"]), "wood": ramp(["5a4038", "8f6b50", "c9a67c"]), "grass": ramp(["2f5a3a", "5f9a4c", "b4d878"]),
	"sand": ramp(["8a6a48", "c09a64", "f0d8a0"]), "snow": ramp(["7f9ac0", "c0d6ec", "ffffff"]), "water": ramp(["2a6a8a", "6fc0d0", "e0fbff"])}
@export var debris: Dictionary = {               # by the material of the foe (its `material_name`, or data.material): line, shade, body, light. Never blood
	"stone": ramp(["1d1330", "43365a", "786a86", "b7a7a6"]), "wood": ramp(["2a1820", "5a4038", "8f6b50", "c9a67c"]), "iron": ramp(["12182a", "3a4a66", "7088a4", "d0e4f0"]),
	"cloth": ramp(["2a1030", "6a2a50", "a8487a", "e890b0"]), "glass": ramp(["1c3a5a", "4a90b0", "9ae0f0", "ffffff"])}
@export var material: String = "stone"           # of a foe that names none
@export var signature: Array[String] = []        # moves that get everything: after-images, camera, light on the wall. Weight 4 gets the camera and the light by itself
@export var way: Dictionary = {}                 # move -> "over" or "under": which way round the blade goes, if one picture jumps more than half a turn to the next
@export var loose: Array[Dictionary] = []        # hair and cloth: each is a word for FxRope ("tail", "scarf", "braid") or FxCloth ("coat", "cape"), with what is different
@export var amount: Dictionary = {}              # layer -> 0..2: less or more of it than usual (see FxFeel.LAYERS)


static func from(data: Dictionary) -> FxStyle:
	var s := FxStyle.new()
	for key: String in data:
		var v: Variant = data[key]
		if not key in s:
			push_error("FxStyle: nobody knows '%s'" % key)
		elif s.get(key) is PackedColorArray:
			s.set(key, ramp(v))
		elif s.get(key) is Dictionary:
			for k: Variant in v:
				s.get(key)[k] = ramp(v[k]) if v[k] is Array else v[k]
		elif s.get(key) is Array:
			(s.get(key) as Array).assign(v)
		else:
			s.set(key, v)
	return s


## Colours from words like "ff8a3c"; colours stay as they are.
static func ramp(words: Variant) -> PackedColorArray:
	var out := PackedColorArray()
	for w: Variant in words:
		out.append(w if w is Color else Color(w as String))
	return out


## The colours of dust or debris, those of stone for a ground nobody knows.
static func of(table: Dictionary, name: String) -> PackedColorArray:
	return table.get(name, table.stone)
