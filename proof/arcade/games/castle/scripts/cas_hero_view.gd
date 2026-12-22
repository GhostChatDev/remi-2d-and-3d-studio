class_name CasHeroView
extends RefCounted
## The picture of the hero: the baked sheet, and on it what must follow with weight and could not be baked:
## a copper braid, two tails of the coat, the trace of the weapon, and ghosts of himself when he is fast.

const HAIR: Array[Color] = [Color("#3a1418"), Color("#a8442a"), Color("#ee8c4a")]
const COAT: Array[Color] = [Color("#2e1418"), Color("#b06c1c"), Color("#e8a42c")]
const GOLD := Color("#d8a848")
const GHOSTS: int = 4

var art: SprSheet = SprSheet.open("res://games/castle/art/hero")
var joints: Dictionary = {}
var hair: PackedVector2Array = []
var hair_old: PackedVector2Array = []
var tails: Array[PackedVector2Array] = [[], []]
var tails_old: Array[PackedVector2Array] = [[], []]
var ghosts: Array[Dictionary] = []
var steps: int = 0


func _init() -> void:
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://games/castle/art/hero.json"))
	joints = json.joints if json is Dictionary else {}


## The clip as it lies in the sheet; phases that were not baked fall back inside SprSheet.
func _place(id: int, clip: String, phase: String, t: float, facing: int) -> Vector2:
	var phases: Dictionary = joints.get(clip, joints.get("idle", {}))
	if phases.is_empty():
		return Vector2.ZERO
	var list: Array = phases.get(phase, phases.values()[0])
	var j: Array = list[art.which(clip, phase, t, list.size())]
	return Vector2(j[id * 2] * facing, j[id * 2 + 1])


## Once per step: the chains swing. They run in world px, so every movement of the body pulls on them.
func step(h: CasHero) -> void:
	steps += 1
	var s := h.state()
	var neck := h.position + _place(0, s.clip, s.phase, s.t, h.facing) + Vector2(-3 * h.facing, 1)
	var hip := h.position + _place(1, s.clip, s.phase, s.t, h.facing) + Vector2(-3 * h.facing, -2)
	if hair.is_empty() or hair[0].distance_to(neck) > 60.0:
		_lay(neck, hip)
	var back := Vector2(-h.facing, 0)
	_swing(hair, hair_old, neck, 3.2, back * 0.10 + Vector2(0, 0.24), 0.86)
	for i in range(1, hair.size()):                      # a sudden stop throws the braid forward, but never across the face
		var before := (hair[i].x - neck.x) * h.facing - 2.0
		if before > 0.0:
			hair[i].x -= before * h.facing * 0.7
	for i in 2:
		_swing(tails[i], tails_old[i], hip + Vector2(h.facing * (i * 3 - 1), 0), 4.4, back * (0.16 - 0.10 * i) + Vector2(0, 0.34), 0.80)
		for k in tails[i].size():
			tails[i][k].y = minf(tails[i][k].y, h.position.y - 1.0) if h.on_floor else tails[i][k].y
	var fast := h.st in ["backdash", "slide", "roll", "rise", "mist"] or absf(h.vel.x) > 2.9
	if steps % 3 == 0:
		if fast:
			ghosts.push_front({"at": h.position, "clip": s.clip, "phase": s.phase, "t": s.t, "face": h.facing})
		if ghosts.size() > GHOSTS or (not fast and not ghosts.is_empty()):
			ghosts.pop_back()


func _lay(neck: Vector2, hip: Vector2) -> void:
	hair.resize(6)
	hair_old.resize(6)
	for i in 6:
		hair[i] = neck + Vector2(0, i * 3)
		hair_old[i] = hair[i]
	for k in 2:
		tails[k].resize(5)
		tails_old[k].resize(5)
		for i in 5:
			tails[k][i] = hip + Vector2(0, i * 4)
			tails_old[k][i] = tails[k][i]


func _swing(p: PackedVector2Array, old: PackedVector2Array, from: Vector2, long: float, pull: Vector2, keep: float) -> void:
	p[0] = from
	for i in range(1, p.size()):
		var v := (p[i] - old[i]) * keep
		old[i] = p[i]
		var sway := sin(steps * 0.07 + i * 0.8) * 0.03 * i
		p[i] += v.limit_length(6.0) + pull + Vector2(sway, 0)
		p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * long


func draw(h: ActBody, s: Dictionary) -> void:
	var hero := h as CasHero
	for i in range(ghosts.size() - 1, -1, -1):
		var g := ghosts[i]
		art.draw(h, g.clip, g.phase, g.t, g.at - h.position, g.face < 0, Color(0.35, 0.45, 1.0, 0.34 - 0.07 * i))
	if hair.is_empty():
		return
	for k in [1, 0]:
		_band(h, tails[k], [2.0, 3.0, 3.5, 4.0, 3.0], COAT[0], 1.0)
		_band(h, tails[k], [2.0, 3.0, 3.5, 4.0, 3.0], COAT[1] if k == 1 else COAT[2], 0.0)
		var tip: Vector2 = (tails[k][4] - h.position).round()
		h.draw_rect(Rect2(tip - Vector2(3, 1), Vector2(5, 1)), GOLD)
	art.draw(h, s.clip, s.phase, s.t, Vector2.ZERO, h.facing < 0)
	_band(h, hair, [1.5, 2.0, 2.2, 2.0, 1.5, 0.8], HAIR[0], 1.0)
	_band(h, hair, [1.5, 2.0, 2.2, 2.0, 1.5, 0.8], HAIR[1], 0.0)
	for i in range(1, 5):                                 # the strands of the braid cross from side to side
		h.draw_rect(Rect2((hair[i] - h.position).round() + Vector2(-1 + i % 2, 0), Vector2(2, 1)), HAIR[2])
	h.draw_rect(Rect2((hair[5] - h.position).round() + Vector2(-1, -1), Vector2(2, 2)), GOLD)
	h.draw_rect(Rect2((hair[0] - h.position).round() + Vector2(-1, 0), Vector2(3, 2)), GOLD)
	_hat_light(h, s)
	if hero.attack != null:
		_trace(h, hero.attack, hero.t)


## The candle on his hat: it stands where the crown is in every frame, its flame bends back when he runs, and dies with him.
func _hat_light(h: ActBody, s: Dictionary) -> void:
	var head := _place(0, s.clip, s.phase, s.t, h.facing)
	var up := (head - _place(1, s.clip, s.phase, s.t, h.facing)).normalized()
	var foot := (head + up * 5.0).round()
	h.draw_rect(Rect2(foot + Vector2(-2, -4), Vector2(4, 4)), HAIR[0])
	h.draw_rect(Rect2(foot + Vector2(-1, -4), Vector2(2, 4)), Color("#fff4d0"))
	if s.clip in ["ko", "lie"] or (h as CasHero).st == "mist":
		return
	var tall: float = [4.0, 5.0, 4.0, 3.0][steps / 5 % 4]
	var bend := clampf(-h.vel.x * 0.9, -3.0, 3.0)
	h.draw_rect(Rect2(foot + Vector2(-2, -7), Vector2(4, 3)), Color("#ff8a2a"))
	h.draw_rect(Rect2((foot + Vector2(-1 + bend * 0.5, -6 - tall)).round(), Vector2(2, tall)), Color("#ffb040"))
	h.draw_rect(Rect2(foot + Vector2(-1, -6), Vector2(2, 2)), Color("#fff6c8"))


## A soft band along a chain, `grow` px wider for the dark line round it.
func _band(h: ActBody, p: PackedVector2Array, wide: Array, colour: Color, grow: float) -> void:
	for i in p.size() - 1:
		var a := p[i] - h.position
		var b := p[i + 1] - h.position
		var n := (b - a).normalized().orthogonal()
		var wa: float = wide[i] + grow
		var wb: float = wide[i + 1] + grow
		if grow > 0.0:
			b += (b - a).normalized() * (1.0 if i == p.size() - 2 else 0.0)
		h.draw_colored_polygon([a - n * wa, a + n * wa, b + n * wb, b - n * wb], colour)


## What the eye keeps of a blow: the way of the weapon that the sheet knows. The bell rope is drawn whole, it hangs from the baked grip.
const SMEARS: Dictionary = {"blade": {}, "chime": {"wide": 0.9}, "maul": {"wide": 0.7, "from": 0.15, "last": 7}, "knife": {"stab": true, "thin": 0.09, "long": 1.0, "last": 3}, "lance": {"stab": true, "thin": 0.10, "long": 1.45}}


func _trace(h: ActBody, a: ActAttack, t: int) -> void:
	var id := CasArms.of_attack(a.name)
	if SMEARS.has(id):
		SprSmear.draw(h, art, a.clip, t - a.startup, a.active, h.facing < 0, SMEARS[id].merged({"rim": CasArms.colour(id).darkened(0.25)}))
	elif id == "rope" and t >= a.startup and t <= a.startup + a.active + 4:
		_rope(h, a, t - a.startup)


func _rope(h: ActBody, a: ActAttack, i: int) -> void:
	var f := float(h.facing)
	var k := clampf(float(i + 1) / a.active, 0.0, 1.0)
	var fade := clampf(1.0 - float(i - a.active + 1) / 5.0, 0.0, 1.0)
	var box := Rect2(a.box)
	var y := box.get_center().y
	var long := box.end.x * minf(k * 1.5, 1.0) * (0.55 + 0.45 * fade)
	var last := Vector2(f * 8, y + 4)
	for n in range(1, 15):
		var part := n / 14.0
		var p := Vector2(f * (8 + (long - 8) * part), y + sin(part * 9.0 - i * 1.1) * (7.0 * (1.0 - k) + 2.0 * (1.0 - fade) * 6.0) * part + 4.0 * (1.0 - part)).round()
		h.draw_line(last + Vector2(0, 1), p + Vector2(0, 1), Color("#4a3020"), 2.0)
		h.draw_line(last, p, CasArms.colour("rope"), 1.0)
		last = p
	h.draw_circle(last, 3.5, Color("#4a3020"))
	h.draw_circle(last, 2.5, GOLD)
