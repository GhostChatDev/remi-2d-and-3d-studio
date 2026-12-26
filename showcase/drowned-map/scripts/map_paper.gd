class_name MapPaper
extends Node2D
## Foes that are folded: a fox, a crane, a stag, all of flat facets with a crease between them, and the blot, which is only ink with teeth. No figure to load, all of it is reckoned and
## painted in one packet. They fight like the other foes (MapFoe); this is only how they look. Out of a sheet they come, and a flat sheet is left of them.
##   MapPaper.dress(foe)            MapFoe.put does it for foes whose "looks" stand in KINDS

const KINDS: Array[String] = ["paper_fox", "paper_crane", "folded_stag", "blot"]
const PAPER: Color = Color("#f1e9d4")
const BACK: Color = Color("#c4533c")          # the other side of the sheet
const CREASE: Color = Color("#6b5a58")
const MAP: Color = Color("#5b8fa8")           # what was drawn on it: a river, a road
const INK: Color = Color("#1d1a2a")
const EYE: Color = Color("#ffb640")
const FOLDS: float = 26.0                     # steps until it has unfolded out of its sheet, and into it again
const LINE: Color = Color("#241d2e")          # the ink around it, as around everybody painted here
const SUN: Color = Color("#fff3d2")           # light from above, and the cool of what turns away from it
const SHADE: Color = Color("#3d3760")

var foe: MapFoe
var what: String
var size: float
var age: int = 0
var _p: Dictionary = {}                       # name -> where a corner is, x ahead, y up, in its own body heights
var _flat: float = 0.0                        # 0 folded, 1 a sheet
var _turn: float = 0.0
var _spin: float = 0.0
var _flash: float = 0.0
var _hp: int = 0
var _pack := ActBatch.new()
var _tint: Color = PAPER
var _over: Vector2 = Vector2.ZERO
var _sheets: Array[Dictionary] = []           # the facets of this picture: the ink goes under all of them, so it shows only around the whole
var _eyes_at: Array = []


static func dress(f: MapFoe) -> MapPaper:
	var me := MapPaper.new()
	me.name = "dress"
	me.foe = f
	me.what = str(f.data.looks)
	me.size = f.hero_px * float(f.manner.get("figure", 0.8)) * (1.0 if f.leads() else 0.94 + 0.12 * f.nature)
	me._tint = PAPER if f.leads() else PAPER.lerp([Color("#dfe6ea"), Color("#f3dcc0"), Color("#e6e2c6")][int(f.nature * 97.0) % 3], 0.6)
	me._hp = f.hp
	f.self_modulate.a = 0.0
	f.add_child(me)
	return me


func _process(_delta: float) -> void:
	if not is_instance_valid(foe):
		return
	if ActStep.running():
		age += 1
		_flash = maxf(_flash - 0.10, 0.0)
		if foe.hp < _hp:
			_flash = 0.75
		_hp = foe.hp
		match foe.st:
			"fly":
				_spin = clampf(foe.vel.x * foe.facing / foe.hero_px * -2.4, -0.30, 0.30)
				_turn += _spin
			"dead": _turn = lerpf(_turn, 0.0, 0.08)
			_: _turn = lerp_angle(_turn, 0.0, 0.25)
	visible = foe.on_picture()
	if visible:
		queue_redraw()


func _lit(c: Color) -> Color:
	var he := ActWorld.hero as RemiHero
	return he.skill._light(c) if he != null and he.skill != null else c


func _draw() -> void:
	_flat = 0.0
	if what != "blot":
		_flat = 1.0 - smoothstep(4.0, FOLDS, age)
		if foe.st == "dead":
			_flat = smoothstep(4.0, 24.0, foe.t)
	_over = Vector2.ZERO
	_sheets.clear()
	_eyes_at.clear()
	_shadow()
	match what:
		"paper_fox": _fox()
		"paper_crane": _crane()
		"folded_stag": _stag()
		"blot": _blot()
	_paper()
	_pack.flush(self)


## Where it stands: a soft dark pool, so that it is on the ground and not on the picture.
func _shadow() -> void:
	if foe.flies() or not foe.on_floor or foe.st == "dead":
		return
	var wide := size * (0.56 if what == "folded_stag" else 0.44) * (1.0 - _flat * 0.6)
	for ring in 3:
		var edge := PackedVector2Array()
		var k := 1.0 - ring * 0.26
		for i in 14:
			var a := TAU * i / 14.0
			edge.append(Vector2(cos(a) * wide * k, sin(a) * size * 0.055 * k + 2.0))
		_pack.poly(edge, Color(0.07, 0.05, 0.14, 0.12), Vector2(0, 2.0))


## The folded ones: first the ink of all of them, then the sheets with their light, creases, drawn map and grain, then the eyes.
func _paper() -> void:
	if _sheets.is_empty():
		_paint_eyes()
		return
	var thick := maxf(size * 0.034, 4.0)
	for s in _sheets:
		var p: PackedVector2Array = s.points
		for i in p.size():
			_pack.line(p[i], p[(i + 1) % p.size()], s.ink, thick)
			_pack.round(p[i], thick * 0.5, s.ink)
	for s in _sheets:
		var p: PackedVector2Array = s.points
		var colours := PackedColorArray()
		var low := INF
		var high := -INF
		for q in p:
			low = minf(low, q.y)
			high = maxf(high, q.y)
		var middle := Vector2.ZERO
		for q in p:
			var up := 1.0 - (q.y - low) / maxf(high - low, 1.0)          # 1 at its upper corner
			var c: Color = (s.colour as Color).lerp(_lit(SHADE), (1.0 - up) * 0.30).lerp(_lit(SUN), up * 0.20)
			colours.append(Color(c, s.colour.a))
			middle += q
		middle /= p.size()
		_pack.shade(p, colours, s.colour)
		for i in p.size():                          # creases: a dark fold with a light beside it
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			_pack.line(a, b, s.crease, maxf(size * 0.008, 1.2))
			_pack.line(a.lerp(middle, 0.07), b.lerp(middle, 0.07), Color(1.0, 0.97, 0.88, 0.22 * s.colour.a), maxf(size * 0.007, 1.0))
		var h := int(s.grain)
		for k in 4:                                 # fibres of the paper
			var at := middle.lerp(p[(h + k) % p.size()], 0.20 + 0.14 * ((h >> (k * 3)) % 4))
			_pack.line(at, at + Vector2.from_angle(float((h >> k) % 63) * 0.1) * size * 0.026, Color(LINE, 0.16 * s.colour.a), maxf(size * 0.006, 1.0))
		if s.map and p.size() >= 3:                 # a piece of the map is on it
			var a := p[0].lerp(p[1], 0.45)
			var b := p[1].lerp(p[2], 0.55)
			var d := p[2].lerp(p[0], 0.40)
			var fade: float = s.colour.a
			_pack.lines(PackedVector2Array([a, (a + b) * 0.5 + Vector2(0, size * 0.025), b]), _lit(Color(MAP, 0.80 * fade)), size * 0.016)
			_pack.line((a + b) * 0.5, d, _lit(Color(MAP, 0.45 * fade)), size * 0.009)
			for k in 3:
				_pack.round(a.lerp(d, 0.25 + 0.25 * k), size * 0.007, _lit(Color(BACK, 0.7 * fade)))
	_paint_eyes()


## Eyes that glow: who bites is seen in the dark, and where it looks.
func _paint_eyes() -> void:
	for e: Array in _eyes_at:
		var p: Vector2 = e[0]
		var r: float = e[1]
		var colour := EYE if foe.st != "dizzy" else Color("#8fa0a8")
		var burns := 1.0 + 0.9 * _winds() + 0.08 * sin(age * 0.21)
		_pack.round(p, r * 4.2 * burns, Color(colour, 0.10))
		_pack.round(p, r * 2.5 * burns, Color(colour, 0.18))
		_pack.round(p, r * 1.55, LINE)
		_pack.round(p, r, colour)
		_pack.round(p, r * 0.46, LINE)
		_pack.round(p + Vector2(-r * 0.34, -r * 0.36), r * 0.28, Color(1, 1, 1, 0.9))


# --- facets ----------------------------------------------------------------------------------------------------------------------------------------

## A corner on the picture: folded, or on its way to its place in the sheet.
func _at(name_: String) -> Vector2:
	var p: Vector2 = _p[name_]
	if _flat > 0.0:
		var h := absf(float(hash(name_ + what) % 1000)) / 1000.0
		var g := absf(float(hash(what + name_ + "y") % 1000)) / 1000.0
		var edge := Vector2(lerpf(-0.46, 0.46, h), 0.46 + 0.10 * sin(age * 0.09 + h * 5.0) + lerpf(-0.10, 0.10, g))
		if foe.st == "dead":                    # it sails down like a page
			edge.y = 0.10 + 0.42 * (1.0 - smoothstep(18.0, 50.0, foe.t)) + 0.05 * sin(h * 7.0 + foe.t * 0.16)
		p = p.lerp(edge, _flat)
	p = (p - Vector2(0, 0.45)).rotated(_turn) + Vector2(0, 0.45) + _over
	return Vector2(p.x * foe.facing, -p.y) * size


## One facet. light: how much of the light it catches; back: the red side is seen.
func _facet(names: Array, light: float, back: bool = false, ink: bool = false) -> void:
	var points := PackedVector2Array()
	for n: String in names:
		points.append(_at(n))
	var fade := 1.0 - smoothstep(36.0, 50.0, foe.t) if foe.st == "dead" else 1.0
	var c := (BACK if back else _tint).lerp(Color("#4a4766"), (1.0 - light) * 0.58)
	c = _lit(Color(c.lerp(Color.WHITE, _flash), fade))
	c = Color(c.lerp(Color(0.96, 0.94, 0.90), 0.16 * light), c.a)          # paper keeps some light of its own
	_sheets.append({"points": points, "colour": c, "crease": _lit(Color(CREASE, 0.80 * fade)), "ink": _lit(Color(LINE, fade)), "map": ink, "grain": absi(hash("".join(PackedStringArray(names)) + what))})


func _eye(at: Vector2, r: float) -> void:
	if _flat < 0.35:
		var p := (at - Vector2(0, 0.45)).rotated(_turn) + Vector2(0, 0.45) + _over
		p = Vector2(p.x * foe.facing, -p.y) * size
		_eyes_at.append([p, size * r])


## 0 to 1: how far it has wound up; and how far it leaps.
func _winds() -> float:
	return smoothstep(0.0, 1.0, foe.t / maxf(float(foe.pattern.get("warn", 30)), 1.0)) if foe.st == "warn" else 0.0


func _leaps() -> float:
	return sin(PI * clampf(foe.t / maxf(float(foe.pattern.get("active", 14)), 1.0), 0.0, 1.0)) if foe.st == "attack" else 0.0


func _step_of(phase: float, stride: float) -> Vector2:
	var fast := clampf(absf(foe.vel.x) / foe.hero_px * 60.0 / 1.6, 0.0, 1.0) if foe.st in ["move", "hop"] else 0.0
	var a := foe.paced / (foe.hero_px * stride) * TAU + phase
	return Vector2(cos(a) * 0.11, maxf(sin(a), 0.0) * 0.09) * fast


# --- the fox ---------------------------------------------------------------------------------------------------------------------------------------

func _fox() -> void:
	var w := _winds()
	var l := _leaps()
	var breath := 0.010 * sin(age * 0.08 + foe.nature * 6.0)
	var low := -0.09 * w + 0.04 * l
	var jaw := 0.04 + 0.12 * w + 0.16 * (1.0 if foe.st == "attack" and foe.t < 9 else 0.0)
	var ahead := -0.07 * w + 0.14 * l
	var down := 0.18 if foe.st in ["down", "dizzy"] else 0.0
	_p = {"nose": Vector2(0.60 + ahead, 0.42 + low + breath), "brow": Vector2(0.36 + ahead, 0.60 + low + breath), "ear_a": Vector2(0.27 + ahead * 0.8 - 0.05 * w, 0.90 + low), "ear_b": Vector2(0.13 + ahead * 0.8 - 0.07 * w, 0.84 + low),
		"cheek": Vector2(0.20 + ahead, 0.46 + low), "jaw": Vector2(0.50 + ahead, 0.40 - jaw + low), "neck": Vector2(0.10 + ahead * 0.6, 0.62 + low), "chest": Vector2(0.18 + ahead * 0.5, 0.26 + low - down * 0.5),
		"back": Vector2(-0.18, 0.60 + breath - low * 0.6), "rump": Vector2(-0.42, 0.46 - low * 0.8), "belly": Vector2(-0.10, 0.27 + low * 0.4 - down * 0.5),
		"tail": Vector2(-0.66, 0.52 + 0.05 * sin(age * 0.12)), "tip": Vector2(-0.94, 0.80 + 0.09 * sin(age * 0.12 + 0.6) + 0.12 * w), "under": Vector2(-0.70, 0.36 + 0.04 * sin(age * 0.12))}
	for leg: Array in [["fa", 0.16, 0.0], ["fb", 0.06, PI], ["ba", -0.30, PI * 0.6], ["bb", -0.38, PI * 1.6]]:
		var s := _step_of(leg[2], 0.62)
		var out := Vector2(0.16 * l * signf(leg[1]), 0.14 * l)
		_p[leg[0]] = Vector2(float(leg[1]) + s.x + 0.03, s.y) + out
		_p[leg[0] + "1"] = Vector2(float(leg[1]) + 0.07, 0.36 + low * 0.5 - down)
		_p[leg[0] + "2"] = Vector2(float(leg[1]) - 0.07, 0.36 + low * 0.5 - down)
	_facet(["fb1", "fb", "fb2"], 0.32)
	_facet(["bb1", "bb", "bb2"], 0.30)
	_facet(["rump", "tip", "tail"], 0.85, true)
	_facet(["rump", "tail", "under"], 0.50, true)
	_facet(["tail", "tip", "under"], 0.66)
	_facet(["neck", "back", "belly", "chest"], 0.92, false, true)
	_facet(["back", "rump", "belly"], 0.70, false, true)
	_facet(["ba1", "ba", "ba2"], 0.62)
	_facet(["fa1", "fa", "fa2"], 0.74)
	_facet(["cheek", "jaw", "chest"], 0.48, true)
	_facet(["neck", "cheek", "chest"], 0.60)
	_facet(["brow", "ear_a", "neck"], 0.88, true)
	_facet(["ear_a", "ear_b", "neck"], 0.55)
	_facet(["brow", "nose", "cheek"], 1.0)
	_facet(["neck", "brow", "cheek"], 0.80)
	_eye(Vector2(0.36 + ahead, 0.52 + low), 0.020 + 0.012 * w)


# --- the crane -------------------------------------------------------------------------------------------------------------------------------------

func _crane() -> void:
	var dive := foe.st == "attack"
	var flap := sin(age * (0.34 if foe.st == "warn" else 0.20) + foe.nature * 6.0)
	flap = lerpf(flap, 0.75, 0.85) if dive else flap
	var up := 0.46 + 0.05 * flap
	_p = {"beak": Vector2(0.72, 0.66 - 0.22 * float(dive)), "head": Vector2(0.52, 0.74 - 0.18 * float(dive)), "nape": Vector2(0.44, 0.66 - 0.14 * float(dive)), "breast": Vector2(0.20, up - 0.02), "top": Vector2(0.0, up + 0.13), "keel": Vector2(0.0, up - 0.17),
		"rear": Vector2(-0.22, up), "tail": Vector2(-0.74, up + 0.20), "tail_b": Vector2(-0.60, up + 0.02),
		"wing_a": Vector2(-0.16, up + 0.12 + 0.62 * flap), "wing_a2": Vector2(-0.34, up + 0.06 + 0.34 * flap), "wing_b": Vector2(0.20, up + 0.14 + 0.52 * flap), "wing_b2": Vector2(0.02, up + 0.08 + 0.24 * flap)}
	_facet(["breast", "wing_b", "wing_b2", "top"], 0.42)
	_facet(["rear", "tail", "tail_b"], 0.60, true)
	_facet(["breast", "nape", "head"], 0.82)
	_facet(["head", "beak", "nape"], 0.70, true)
	_facet(["breast", "top", "keel"], 0.96, false, true)
	_facet(["top", "rear", "keel"], 0.66)
	_facet(["top", "wing_a", "wing_a2", "rear"], 0.98 - 0.25 * absf(flap), false, true)
	_eye(Vector2(0.52, 0.70 - 0.18 * float(dive)), 0.016)


# --- the stag --------------------------------------------------------------------------------------------------------------------------------------

func _stag() -> void:
	var w := _winds()
	var l := _leaps()
	var stuck := foe.st == "recover" and foe.stuck
	var roar := sin(PI * clampf(foe.t / maxf(float(foe.manner.get("roars", 60)), 1.0), 0.0, 1.0)) if foe.st == "roar" else 0.0
	var bow := 0.42 * smoothstep(0.2, 1.0, w) + 0.46 * l + (0.40 if stuck else 0.0) - 0.22 * roar        # he lowers his antlers before he runs
	var b := 0.008 * sin(age * 0.06)
	var neck := Vector2(0.26, 0.66 + b)
	var head := neck + Vector2(0.20, 0.24).rotated(-bow * 1.7)
	var way := Vector2(1, 0).rotated(-0.35 - bow * 1.5)
	var over := way.rotated(PI * 0.5)
	_over = Vector2(-0.05 * w + 0.05 * l, 0.03 * l)
	_p = {"neck": neck, "wither": Vector2(0.10, 0.74 + b), "chest": Vector2(0.28, 0.44), "back": Vector2(-0.14, 0.68 + b), "rump": Vector2(-0.38, 0.70), "hip": Vector2(-0.42, 0.46), "belly": Vector2(-0.06, 0.42), "tail": Vector2(-0.52, 0.62),
		"poll": head, "muzzle": head + way * 0.22, "chin": head + way * 0.14 - over * 0.09, "throat": head - way * 0.02 - over * 0.12, "ear": head - way * 0.12 + over * 0.05}
	for side in 2:                                      # antlers: each a comb of narrow triangles
		var s := "a" if side == 0 else "b"
		var off := way * (0.05 * side) + over * 0.0
		_p[s + "0"] = head + off + over * 0.02
		_p[s + "1"] = head + off + over * 0.26 - way * (0.16 + 0.06 * side)
		_p[s + "2"] = head + off + over * 0.50 - way * (0.08 + 0.10 * side)
		_p[s + "3"] = head + off + over * 0.36 + way * 0.10
		_p[s + "4"] = head + off + over * 0.20 + way * 0.14
		_p[s + "5"] = head + off + over * 0.46 - way * (0.30 + 0.04 * side)
	for leg: Array in [["fa", 0.24, 0.0], ["fb", 0.12, PI], ["ba", -0.30, PI * 0.7], ["bb", -0.40, PI * 1.7]]:
		var s := _step_of(leg[2], 0.95) * 0.9
		if w > 0.0 and leg[0] == "fa":                     # and paws the ground
			s += Vector2(-0.10 + 0.10 * sin(foe.t * 0.42), 0.05 + 0.05 * sin(foe.t * 0.42 + 1.0)) * w
		var out := Vector2(0.14 * l * signf(leg[1]), 0.10 * l)
		_p[leg[0]] = Vector2(float(leg[1]) + s.x, s.y) + out
		_p[leg[0] + "k"] = Vector2(float(leg[1]) + s.x * 0.5 + (0.03 if leg[1] > 0.0 else -0.04), 0.23 + s.y * 0.5) + out * 0.5
		_p[leg[0] + "1"] = Vector2(float(leg[1]) + 0.08, 0.50)
		_p[leg[0] + "2"] = Vector2(float(leg[1]) - 0.07, 0.50)
	for far: String in ["fb", "bb"]:
		_facet([far + "1", far + "k", far + "2"], 0.34)
		_facet([far + "k", far, far + "2"], 0.26)
	for s: String in ["b", "a"]:
		var bright := 0.86 if s == "a" else 0.46
		_facet([s + "0", s + "1", s + "4"], bright, true)
		_facet([s + "1", s + "2", s + "3"], bright * 0.9, true)
		_facet([s + "1", s + "5", s + "2"], bright * 0.7, true)
	_facet(["rump", "tail", "hip"], 0.55, true)
	_facet(["wither", "back", "belly", "chest"], 0.96, false, true)
	_facet(["back", "rump", "hip", "belly"], 0.72, false, true)
	_facet(["wither", "neck", "chest"], 0.62)
	_facet(["neck", "poll", "throat"], 0.88, false, true)
	_facet(["neck", "throat", "chest"], 0.66)
	_facet(["poll", "muzzle", "chin", "throat"], 1.0)
	_facet(["poll", "ear", "throat"], 0.58, true)
	for near: String in ["ba", "fa"]:
		_facet([near + "1", near + "k", near + "2"], 0.80)
		_facet([near + "k", near, near + "2"], 0.60)
	_eye(head + way * 0.07 - over * 0.035, 0.013 + 0.008 * w + 0.006 * roar)


# --- the blot --------------------------------------------------------------------------------------------------------------------------------------

func _blot() -> void:
	var w := _winds()
	var l := _leaps()
	var dead := smoothstep(0.0, 34.0, foe.t) if foe.st == "dead" else 0.0
	var fast := clampf(absf(foe.vel.x) / foe.hero_px * 60.0 / 1.4, 0.0, 1.0)
	var tall := 0.78 * (1.0 - 0.26 * w + 0.24 * l) * (1.0 - 0.94 * dead) * (0.62 if foe.st in ["down", "dizzy"] else 1.0)
	var wide := 0.42 * (1.0 + 0.24 * w - 0.10 * l + 1.1 * dead)
	var lean := 0.10 * fast + 0.20 * l - 0.10 * w
	var fade := 1.0 - smoothstep(38.0, 50.0, foe.t) if foe.st == "dead" else 1.0
	var skin := _lit(Color(INK.lerp(Color("#5b5480"), _flash), fade))
	var edge := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26.0
		var wob := 1.0 + 0.055 * sin(a * 3.0 + age * 0.11 + foe.nature * 9.0) + 0.035 * sin(a * 5.0 - age * 0.17)
		var p := Vector2(cos(a) * wide * wob, tall * (0.5 + 0.5 * sin(a) * wob))
		p.x *= 1.0 + 0.36 * (1.0 - clampf(p.y / maxf(tall, 0.01), 0.0, 1.0))      # it sits broadly in itself
		p.x += lean * p.y
		edge.append(Vector2(p.x * foe.facing, -maxf(p.y, 0.0)) * size)
	var thick := maxf(size * 0.030, 3.5)
	for i in edge.size():                        # the rim of light that runs round wet ink
		_pack.line(edge[i], edge[(i + 1) % edge.size()], _lit(Color(Color("#9a8fe0"), 0.85 * fade)), thick)
	var colours := PackedColorArray()
	for q in edge:
		var up := clampf(-q.y / maxf(tall * size, 1.0), 0.0, 1.0)
		colours.append(Color(skin.lerp(_lit(Color("#453c78")), up * 0.85), skin.a))
	_pack.shade(edge, colours, _lit(Color(Color("#2b2546").lerp(Color.WHITE, _flash * 0.5), fade)), Vector2(lean * tall * 0.4 * foe.facing, -tall * 0.55) * size)
	for shine: Array in [[-0.45, 0.78, 0.090, 0.040, 0.42], [-0.28, 0.86, 0.035, 0.020, 0.75], [0.55, 0.30, 0.030, 0.060, 0.18]]:
		var at := Vector2(float(shine[0]) * wide + lean * tall * float(shine[1]), tall * float(shine[1]))
		var oval := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0
			oval.append(_own(at + Vector2(cos(a) * float(shine[2]), sin(a) * float(shine[3]))))
		_pack.poly(oval, Color(0.86, 0.84, 1.0, float(shine[4]) * fade), _own(at))
	for k in 3:                                          # it drips upwards and falls back
		var v := fposmod(age * 0.018 + k * 0.37 + foe.nature, 1.0)
		var x := (fposmod(k * 0.61 + foe.nature, 1.0) - 0.5) * wide * 1.3
		_pack.round(Vector2(x * foe.facing, -(tall * 0.92 + 0.50 * v * (1.0 - v))) * size, size * 0.030 * (1.0 - 0.4 * v), skin)
	if dead > 0.5:
		return
	var gape := 0.085 + 0.11 * w + 0.13 * l + 0.015 * sin(age * 0.09)
	var m := Vector2(0.10 + lean * tall * 0.45, tall * 0.40)
	var half := 0.27
	var mouth := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		mouth.append(_own(m + Vector2(cos(a) * half, sin(a) * gape)))
	_pack.shade(mouth, _mouth_paint(mouth.size()), _lit(Color("#3a0d1c")))
	for side: float in [1.0, -1.0]:
		for i in 6:
			var x := lerpf(-half * 0.86, half * 0.70, i / 5.0)
			var y := gape * sqrt(maxf(1.0 - pow(x / half, 2.0), 0.0))
			_pack.poly(PackedVector2Array([_own(m + Vector2(x, y * side)), _own(m + Vector2(x + half * 0.30, y * side)), _own(m + Vector2(x + half * 0.16, y * side - side * (0.045 + 0.35 * gape)))]), _lit(Color("#f3ead6")))
	for e: Array in [[0.02, 0.055], [0.22, 0.042]]:
		var at := Vector2(float(e[0]) + lean * tall * 0.8, tall * 0.74)
		_eyes_at.append([_own(at), size * float(e[1]) * 0.86])


## Dark above, the red of the tongue below.
func _mouth_paint(n: int) -> PackedColorArray:
	var out := PackedColorArray()
	for i in n:
		out.append(_lit(Color("#4a1020").lerp(Color("#c4405a"), clampf(sin(TAU * i / float(n)), 0.0, 1.0))))
	return out


func _own(p: Vector2) -> Vector2:
	return Vector2(p.x * foe.facing, -p.y) * size
