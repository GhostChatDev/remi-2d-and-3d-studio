class_name MapHud
extends Control
## What is seen while one plays, in pencil on paper: his health is a pencil that gets shorter, beside it the cake when he needs one, at the right what is to be done now.
##   hud.shows = 1.0 .. 0.0 fades all of it, for a quiet moment

const LEAD := Color("#2b2a30")
const WOOD: Array[Color] = [Color("#b3561a"), Color("#e6872c"), Color("#f7ae55")]
const JOBS: Array[String] = ["pencils", "road", "ferry", "crossing", "cold", "market", "lantern", "paper"]                  # the main story: one of them is always said at the top
const LEFT: float = 3.9                   # letters from the edge: there the bars begin, beside his level
const MANA := Color("#2f86f0")
const XP := Color("#5fae4a")
const STAYS: int = 420                    # steps a new line stays

var screens: TalScreens
var tale: TalGame
var skill: RemiSkill = null               # his mana; null: there is none yet
var _mana: float = 0.0
var _xp: float = 0.0
var _no: int = 0                          # it shakes: not enough
var shows: float = 1.0
var _seen: float = 1.0
var _was: float = 1.0                    # what the pencil shows, running after the truth
var _lost: float = 1.0                    # where the pencil ended before the bite: the piece goes after a moment
var _hold: int = 0
var _bits: Array = []                     # wood that flies off it: {"at", "vel", "turn", "spin", "size", "colour", "life"}
var _last: float = 1.0
var _shakes: int = 0
var _job: String = ""
var _job_t: int = 0
var _t: int = 0
var _paper: Texture2D = load("res://game/ui/slip.webp")
var _calm: float = 1.0                    # what is to be done now is not said while they bite


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	add_to_group(TchPad.BESIDE)


## The same tap made while the other thumb steers: the engine makes no mouse of it.
func tapped_beside(at: Vector2) -> void:
	if is_visible_in_tree() and _tap != null and _tap.get_global_rect().has_point(at):
		_changes()
		return
	for slot: String in _slot_taps:
		if is_visible_in_tree() and screens.top == null and (_slot_taps[slot] as Control).get_global_rect().has_point(at):
			drinks(slot)


func _changes() -> void:
	if screens.top == null and _form() != null:
		_form().swaps()


func _part() -> float:
	return clampf(float(tale.now.health) / maxi(tale.most_health(), 1), 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	_t += 1
	visible = tale.now.room != ""
	if not visible:
		return
	_seen = move_toward(_seen, 0.0 if screens.top != null and screens.top.what != "ask" else shows, 0.06)
	modulate.a = _seen
	var now := _part()
	if now < _last - 0.004:
		_shakes = 18
		_hold = 24
		_lost = maxf(_lost, _last)
		_chips(now, _last)
	_last = now
	_was = move_toward(_was, now, 0.035 if now < _was else 0.012)
	_hold = maxi(_hold - 1, 0)
	if _hold == 0:
		_lost = move_toward(_lost, _was, 0.012)
	_lost = maxf(_lost, _was)
	_fly()
	_shakes = maxi(_shakes - 1, 0)
	_no = maxi(_no - 1, 0)
	if is_instance_valid(skill):
		_mana = move_toward(_mana, skill.mana / maxf(skill.most, 1.0), 0.02)
		if not skill.refused.is_connected(_refused):
			skill.refused.connect(_refused)
	_xp = move_toward(_xp, float(tale.now.xp) / maxf(tale.levels.to_next(), 1.0), 0.02)
	var words := _to_do()
	if words != _job:
		_job = words
		_job_t = 0
	var fights := screens.is_fighting()
	_calm = move_toward(_calm, 0.0 if fights else 1.0, 0.08)
	if shows > 0.5 and not fights:
		_job_t += 1
	if _t % 2 == 0:
		if not ActStep.spares():
			queue_redraw()


## The open job of the main story, in the words of its file.
func _to_do() -> String:
	for id: String in JOBS:
		if tale.quests.is_in(id, "on"):
			return tale.quests.says(id)
	return ""


func _draw() -> void:
	var u := screens.look.size
	var font := screens.look.theme.default_font
	if _form() == null:
		_level(Vector2(u * 1.75, u * 2.15), u, font)
	else:
		_faces(u, font)
	_pencil(Vector2(u * _left(), u * 1.3) + Vector2(sin(_t * 2.1), cos(_t * 1.7)) * (_shakes * 0.35), u)
	_draw_bits(u)
	if _has_mana():
		_ink(Vector2(u * (_left() - 0.5), u * 2.32) + Vector2(sin(_t * 2.6) * _no * 0.25, 0), u)
	if _mate() != null:                                 # how much cold Nerin has gathered: from the ring on she can do what he chose
		var full := _mate().meter / float(NerinMate.book().meter.most)
		var ready_ := _mate().meter >= float(NerinMate.row(_mate().chosen).get("cost", 0))
		MapPageNerin.drop(self, Vector2(pencil_end() + u * 1.25, u * 1.75), u * (0.86 + (0.05 * sin(_t * 0.12) if ready_ else 0.0)), full, Color("#35b4c6") if ready_ else Color("#5d8f9c"))
	_experience(Vector2(u * (_left() - 0.5 if _form() == null else BACK.x + BACK.z + 0.2), u * (3.18 if _has_mana() else 2.4)), u, font)       # beside her face, not on it
	_slots(u, font)
	var a := clampf(minf(_job_t / 20.0, (STAYS - _job_t) / 30.0), 0.0, 1.0) * _calm
	if _job != "" and a > 0.0:
		var w := font.get_string_size(_job, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u)).x
		_slip(job_at(w), _job, font, u, a)


## Two of them now: who is played in front, the other behind. A tap on them changes the two.
const FRONT: Vector3 = Vector3(2.15, 2.15, 1.75)       # letters: where, and how large
const BACK: Vector3 = Vector3(4.05, 3.75, 1.12)
const CUT: Dictionary = {"remi": Rect2(0.24, 0.0, 0.74, 0.74), "nerin": Rect2(0.26, 0.07, 0.72, 0.72)}      # of the pictures in faces/
const BEHIND: Dictionary = {"remi": Color("#f0c98a"), "nerin": Color("#8fd9dc")}

var _tap: Control = null
var _turn: float = 1.0                    # 0 to 1: they are changing
var _front: String = ""
static var _pictures: Dictionary = {}


func _form() -> NerinForm:
	return skill.hero.form if is_instance_valid(skill) and is_instance_valid(skill.hero) and is_instance_valid(skill.hero.form) else null


func _left() -> float:
	return LEFT if _form() == null else 5.0


func _faces(u: float, font: Font) -> void:
	var lead := "nerin" if _form().leads else "remi"
	if lead != _front:
		_turn = 0.0 if _front != "" else 1.0
		_front = lead
	_turn = minf(_turn + 0.09, 1.0)
	var k := _turn * _turn * (3.0 - 2.0 * _turn)
	var other := "remi" if lead == "nerin" else "nerin"
	var to := BACK.lerp(FRONT, k)
	var from := FRONT.lerp(BACK, k)
	_face(other, Vector2(from.x, from.y) * u, from.z * u, Color(0.80, 0.80, 0.84))
	_face(lead, Vector2(to.x, to.y) * u, to.z * u, Color.WHITE)
	draw_arc(Vector2(to.x, to.y) * u, to.z * u + u * 0.02, -PI * 0.5, -PI * 0.5 + TAU * clampf(_xp, 0.0, 1.0), 44, XP, u * 0.19, true)
	var at := Vector2(FRONT.x - 1.15, FRONT.y + 1.45) * u             # his level, a small round slip at the edge
	draw_circle(at, u * 0.74, LEAD, true, -1.0, true)
	draw_circle(at, u * 0.62, Color("#f3e6c4"), true, -1.0, true)
	var said := str(tale.now.level)
	var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.92)).x
	draw_string(font, at + Vector2(-w * 0.5, u * 0.32), said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.92), LEAD)
	if SkillBook.points(tale) > 0:
		_bud(Vector2(FRONT.x + 1.30, FRONT.y - 1.25) * u, u)
	if _tap == null:
		_tap = Control.new()
		_tap.mouse_filter = MOUSE_FILTER_STOP
		_tap.gui_input.connect(_tapped)
		add_child(_tap)
	_tap.position = Vector2.ZERO
	_tap.size = Vector2(u * 5.3, u * 5.1)


func _tapped(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and screens.top == null and _form() != null:
		_changes()
		_tap.accept_event()


func _face(who: String, at: Vector2, r: float, tone: Color) -> void:
	if not _pictures.has(who):
		_pictures[who] = load("res://game/faces/%s_calm.webp" % who)
	draw_circle(at, r + r * 0.13, LEAD, true, -1.0, true)
	draw_circle(at, r, BEHIND[who] * tone, true, -1.0, true)
	var cut: Rect2 = CUT[who]
	var edge := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		edge.append(at + d * r)
		uv.append(cut.get_center() + d * cut.size * 0.5)
	draw_polygon(edge, PackedColorArray([tone]), uv, _pictures[who])


func _mate() -> NerinMate:
	return skill.mate if is_instance_valid(skill) and is_instance_valid(skill.mate) else null


## The slip lies in the middle at the top; where it would cover the pencil it lies one line lower.
func job_at(wide: float) -> Vector2:
	var u := screens.look.size
	var x := (size.x - wide - u * 1.4) * 0.5
	return Vector2(x, u * (2.8 if TchPad.on() or x < pencil_end() + u * (0.5 if _mate() == null else 2.6) else 0.5))


func pencil_end() -> float:
	var u := screens.look.size
	return u * _left() + _long(u) + u * 0.12


func _long(u: float) -> float:
	return u * clampf(6.0 + tale.most_health() * 0.03, 9.0, 13.0)


func _slip(at: Vector2, words: String, font: Font, u: float, a: float) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u)).x
	var box := StyleBoxTexture.new()
	box.texture = _paper
	box.set_texture_margin_all(26)
	box.modulate_color.a = a
	draw_style_box(box, Rect2(at, Vector2(w + u * 1.4, u * 1.75)))
	draw_string(font, at + Vector2(u * 0.7, u * 1.2), words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u), Color(LEAD, a))


func _refused(_id: String) -> void:
	_no = 16


func _has_mana() -> bool:
	return is_instance_valid(skill)


## Where the two potions lie: under the faces, side by side.
func slot_rect(slot: String) -> Rect2:
	var u := screens.look.size
	var top := u * (4.35 if _form() == null else 5.45)
	return Rect2(u * (0.55 if slot == MapQuick.HP else 3.05), top, u * 2.2, u * 2.2)


var _slot_taps: Dictionary = {}


func _slots(u: float, font: Font) -> void:
	screens.toasts.below = (slot_rect(MapQuick.HP).end.y / u) + 0.45
	for slot: String in [MapQuick.HP, MapQuick.MP]:
		var r := slot_rect(slot)
		var id := MapQuick.which(tale, slot)
		var many := tale.bag.count(id) if id != "" else 0
		var needs := slot == MapQuick.HP and _part() < 0.35 and many > 0
		draw_circle(r.get_center(), r.size.x * 0.52, Color(LEAD, 0.9), true, -1.0, true)
		draw_circle(r.get_center(), r.size.x * 0.45, Color("#f3e6c4").lerp(Color("#ffb3a0"), 0.5 + 0.5 * sin(_t * 0.2) if needs else 0.0), true, -1.0, true)
		var colour := Color(str(tale.book.items[id].colour)) if id != "" else Color("#a8a29a")
		var c := r.get_center() + Vector2(0, u * 0.12)
		draw_circle(c + Vector2(0, u * 0.14), u * 0.48, LEAD, true, -1.0, true)          # a round flask
		draw_rect(Rect2(c + Vector2(-u * 0.20, -u * 0.66), Vector2(u * 0.40, u * 0.55)), LEAD)
		draw_circle(c + Vector2(0, u * 0.14), u * 0.39, Color(colour, 1.0 if many > 0 else 0.45), true, -1.0, true)
		draw_rect(Rect2(c + Vector2(-u * 0.11, -u * 0.58), Vector2(u * 0.22, u * 0.50)), Color("#dfe7ea"))
		draw_rect(Rect2(c + Vector2(-u * 0.17, -u * 0.74), Vector2(u * 0.34, u * 0.18)), Color("#8a5a34"))
		draw_circle(c + Vector2(-u * 0.14, -u * 0.02), u * 0.09, Color(1, 1, 1, 0.75), true, -1.0, true)
		var at := r.position + Vector2(r.size.x - u * 0.55, r.size.y - u * 0.05)
		draw_string_outline(font, at, str(many), HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.85), int(u * 0.3), LEAD)
		draw_string(font, at, str(many), HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.85), Color("#ffe9b0") if many > 0 else Color("#c9c2b4"))
		if not TchPad.on() and not screens.by_pad:
			var key := "Q" if slot == MapQuick.HP else "R"
			draw_string_outline(font, r.position + Vector2(u * 0.05, u * 0.55), key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.7), int(u * 0.25), LEAD)
			draw_string(font, r.position + Vector2(u * 0.05, u * 0.55), key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.7), Color("#f3e6c4"))
		if not _slot_taps.has(slot):
			var tap := Control.new()
			tap.mouse_filter = MOUSE_FILTER_STOP
			tap.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and screens.top == null:
					drinks(slot)
					tap.accept_event())
			add_child(tap)
			_slot_taps[slot] = tap
		_slot_taps[slot].position = r.position
		_slot_taps[slot].size = r.size


func drinks(slot: String) -> void:
	MapQuick.drink(screens, slot, skill if is_instance_valid(skill) else null)


## The bite takes a piece off: wood shavings and splinters fly from the new end.
func _chips(now: float, before: float) -> void:
	var u := screens.look.size
	var most := _long(u)
	var from := Vector2(u * _left() + most * now, u * 1.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = _t
	var many := clampi(int((before - now) * 60.0), 5, 16)
	for i in many:
		var shaving := i % 3 != 0
		_bits.append({"at": from + Vector2(rng.randf_range(-0.2, maxf(most * (before - now) / u, 0.2)) * u, rng.randf_range(-0.3, 0.3) * u),
			"vel": Vector2(rng.randf_range(-1.0, 3.2), rng.randf_range(-3.6, -0.6)) * u * 0.06, "turn": rng.randf() * TAU, "spin": rng.randf_range(-0.35, 0.35),
			"size": u * rng.randf_range(0.16, 0.30), "colour": Color("#f0d3a2") if shaving else WOOD[1], "curl": shaving, "life": rng.randi_range(34, 52)})


func _fly() -> void:
	var u := screens.look.size
	for b: Dictionary in _bits:
		b.at += b.vel
		b.vel += Vector2(0, u * 0.012)
		b.turn += b.spin
		b.life -= 1
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.life > 0)


func _draw_bits(u: float) -> void:
	for b: Dictionary in _bits:
		var a := clampf(b.life / 14.0, 0.0, 1.0)
		if b.curl:
			draw_arc(b.at, b.size * 0.7, b.turn, b.turn + 3.9, 10, Color(LEAD, a), u * 0.17, true)
			draw_arc(b.at, b.size * 0.7, b.turn, b.turn + 3.9, 10, Color(b.colour, a), u * 0.10, true)
		else:
			var d: Vector2 = Vector2.from_angle(b.turn) * float(b.size)
			draw_line(b.at - d * 0.6, b.at + d * 0.6, Color(LEAD, a), u * 0.20, true)
			draw_line(b.at - d * 0.5, b.at + d * 0.5, Color(b.colour, a), u * 0.11, true)


## A round of paper with his level, and a ring of experience about it.
func _level(at: Vector2, u: float, font: Font) -> void:
	draw_circle(at, u * 1.32, Color(LEAD, 0.92), true, -1.0, true)
	draw_circle(at, u * 1.18, Color("#f3e6c4"), true, -1.0, true)
	draw_arc(at, u * 1.25, -PI * 0.5, -PI * 0.5 + TAU * clampf(_xp, 0.0, 1.0), 40, XP, u * 0.17, true)
	var said := str(tale.now.level)
	var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.45)).x
	draw_string(font, at + Vector2(-w * 0.5, u * 0.50), said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.45), LEAD)
	if SkillBook.points(tale) > 0 and "mote" in tale.now.flags:             # a point waits
		_bud(at + Vector2(u * 0.95, u * 0.95), u)


## A point waits: a small flower.
func _bud(bud: Vector2, u: float) -> void:
	for k in 5:
		draw_circle(bud + Vector2.from_angle(TAU * k / 5.0 + _t * 0.01) * u * 0.24, u * 0.22, Color("#e8506a"), true, -1.0, true)
	draw_circle(bud, u * 0.17, Color("#ffd76a"), true, -1.0, true)


## A glass tube of blue ink, with a mark where the first skill can be paid.
func _ink(at: Vector2, u: float) -> void:
	var long := _long(u) * 0.80
	var h := u * 0.30
	draw_rect(Rect2(at - Vector2(u * 0.08, h + u * 0.07), Vector2(long + u * 0.16, h * 2.0 + u * 0.14)), LEAD)
	draw_rect(Rect2(at - Vector2(0, h), Vector2(long, h * 2.0)), Color("#25305e"))
	var full := long * clampf(_mana, 0.0, 1.0)
	draw_rect(Rect2(at - Vector2(0, h), Vector2(full, h * 2.0)), MANA)
	draw_rect(Rect2(at - Vector2(0, h), Vector2(full, h * 0.62)), Color("#8fd6ff"))
	if _mana >= 0.999:
		draw_rect(Rect2(at - Vector2(0, h), Vector2(full, h * 2.0)), Color(1, 1, 1, 0.16 + 0.14 * sin(_t * 0.12)))
	for i in 3:
		if skill.slots[i] != "":
			var x := long * clampf(skill.cost(skill.slots[i]) / maxf(skill.most, 1.0), 0.0, 1.0)
			draw_line(at + Vector2(x, -h), at + Vector2(x, h), Color(1, 1, 1, 0.55), u * 0.06)


func _experience(at: Vector2, u: float, font: Font) -> void:
	var coins := str(tale.now.coins)
	draw_circle(at + Vector2(u * 0.36, 0), u * 0.36, LEAD, true, -1.0, true)
	draw_circle(at + Vector2(u * 0.36, 0), u * 0.28, Color("#f2bd3a"), true, -1.0, true)
	draw_string_outline(font, at + Vector2(u * 0.95, u * 0.34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.95), int(u * 0.28), LEAD)
	draw_string(font, at + Vector2(u * 0.95, u * 0.34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.95), Color("#ffe9b0"))


## Seven strokes: a pencil that was sharpened as often as he was bitten. What is gone stays as a thin line.
func _pencil(at: Vector2, u: float) -> void:
	var most := _long(u)
	var h := u * 0.36
	var long := maxf(most * _was, u * 1.0)
	var end := at.x + long
	draw_line(at + Vector2(0, h * 0.2), Vector2(at.x + most, at.y + h * 0.2), Color(LEAD, 0.55), u * 0.06, true)
	draw_line(Vector2(at.x + most, at.y - h * 0.5), Vector2(at.x + most, at.y + h * 0.9), Color(LEAD, 0.55), u * 0.06, true)
	if _lost > _was + 0.004:                                             # what was just bitten off: still there for a moment, flashing
		var lost_end := at.x + maxf(most * _lost, u * 1.0)
		var flash := 0.75 if _hold > 16 else 0.35 + 0.25 * sin(_t * 0.6)
		draw_rect(Rect2(end - u * 0.62, at.y - h * 1.2, lost_end - end + u * 0.5, h * 2.4), Color(1.0, 0.45 + 0.4 * float(_hold > 16), 0.35 + 0.4 * float(_hold > 16), flash))
	var outline := PackedVector2Array([at + Vector2(-u * 0.62, -h * 1.2), Vector2(end - u * 0.62, at.y - h * 1.2), Vector2(end + u * 0.12, at.y), Vector2(end - u * 0.62, at.y + h * 1.2), at + Vector2(-u * 0.62, h * 1.2)])
	draw_colored_polygon(outline, LEAD)
	var x0 := at.x - u * 0.5
	draw_rect(Rect2(x0, at.y - h, u * 0.42, h * 2.0), Color("#e59a92"))                       # the rubber
	draw_rect(Rect2(x0 + u * 0.42, at.y - h, u * 0.22, h * 2.0), Color("#b9c0bd"))
	draw_rect(Rect2(x0 + u * 0.48, at.y - h, u * 0.05, h * 2.0), Color("#7f8886"))
	var body0 := x0 + u * 0.64
	var body1 := maxf(end - u * 0.62, body0 + 1.0)
	for i in 3:
		draw_rect(Rect2(body0, at.y - h + h * 0.667 * i, body1 - body0, h * 0.70), WOOD[2 - i] if _was > 0.3 or (_t / 16) % 2 == 0 else WOOD[2 - i].lerp(Color("#d2402a"), 0.6))
	draw_colored_polygon(PackedVector2Array([Vector2(body1, at.y - h), Vector2(end - u * 0.12, at.y - h * 0.20), Vector2(end - u * 0.12, at.y + h * 0.20), Vector2(body1, at.y + h)]), Color("#f0d3a2"))
	draw_colored_polygon(PackedVector2Array([Vector2(end - u * 0.20, at.y - h * 0.32), Vector2(end + u * 0.04, at.y), Vector2(end - u * 0.20, at.y + h * 0.32)]), LEAD)
