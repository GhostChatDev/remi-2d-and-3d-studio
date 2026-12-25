class_name MapPageMap
extends TalPage
## Odo's map as it is drawn, with the hole in it. Where Remi has been he has drawn himself: a crooked line, a cross for each place, his head where he is. Lamps that burn are filled, and the shavings he found lie in the hole.

const SHEET: Vector2 = Vector2(900, 500)
const WAY: Dictionary = {"landing": Vector2(116, 268), "field": Vector2(74, 408), "willow_bank": Vector2(158, 452), "broken_lamp": Vector2(236, 436), "ditch": Vector2(300, 392), "jetties": Vector2(402, 318), "toll_house": Vector2(506, 378), "nets": Vector2(612, 372), "market": Vector2(706, 336), "mill_wall": Vector2(806, 292)}
const NAMES: Dictionary = {"field": Vector2(15, 1), "willow_bank": Vector2(-54, 27), "broken_lamp": Vector2(14, 16), "ditch": Vector2(14, 14), "jetties": Vector2(-6, 48), "toll_house": Vector2(14, 16), "nets": Vector2(4, 34), "market": Vector2(-20, -18), "mill_wall": Vector2(-30, 32)}
const LAMP: Vector2 = Vector2(318, 281)              # the ferry post: the first lamp that burns again
const LEAD: Color = Color("#2b2a30")
const HEART: Color = Color("#c4541a")
const LAMPS: Array[String] = ["lamp_lit"]              # flags, one for each lamp that burns

static var _at: Array = []

var _sheet: Control
var _paper: Texture2D = load("res://game/ui/map_hole.webp")
var _head: Texture2D = load("res://game/faces/remi_calm.webp")
var _pieces: Dictionary = {}
var _font: Font = load("res://game/ui/remi_hand.ttf")


func first() -> String:
	return "close"


func build() -> void:
	if _at.is_empty():
		_at = JSON.parse_string(FileAccess.get_file_as_string("res://game/ui/map_pieces.json")).at
	for n: int in MapScraps.has(g):
		_pieces[n] = load("res://game/ui/map_piece_%d.webp" % n)
	var halves := HBoxContainer.new()
	halves.set_anchors_preset(PRESET_FULL_RECT)
	halves.add_theme_constant_override("separation", look.px(0.7))
	add_child(halves)
	_sheet = Control.new()
	_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet.draw.connect(_draws)
	halves.add_child(TalLook.fill(_sheet, 3.0))
	var side := VBoxContainer.new()
	halves.add_child(TalLook.fill(look.scroll(side), 1.0))
	side.add_child(look.label(t("map_ui.map_of"), 1.3, look.gold))
	side.add_child(look.label(t("ui.you_are", {"what": t("room." + g.now.room)}), 1.0, look.ink, true))
	side.add_child(look.label(t("map_ui.map_lamps", {"n": lamps()}), 1.0, look.ink, true))
	var n := _pieces.size()
	side.add_child(look.label(t("map_ui.map_none" if n == 0 else "map_ui.map_all" if n == MapScraps.COUNT else "map_ui.map_some", {"n": n}), 1.0, look.soft, true))
	for m in g.quests.on():
		side.add_child(look.label(g.quests.says(m), 0.95, look.ink, true))


func lamps() -> int:
	return LAMPS.filter(func(f: String) -> bool: return f in g.now.flags).size()


## All of it in the measures of Odo's sheet, 900 x 500.
func _draws() -> void:
	var k := minf(_sheet.size.x / SHEET.x, _sheet.size.y / SHEET.y)
	var from := (_sheet.size - SHEET * k) * 0.5
	_sheet.draw_set_transform(from, 0.0, Vector2.ONE * k)
	_sheet.draw_texture_rect(_paper, Rect2(Vector2.ZERO, SHEET), false)
	for n: int in _pieces:
		var r: Array = _at[n]
		_sheet.draw_texture_rect(_pieces[n], Rect2(r[0], r[1], r[2], r[3]), false)
	var rooms := WAY.keys()
	for i in rooms.size():
		var room: String = rooms[i]
		if not g.now.seen.has(room):
			continue
		if i > 0:
			_line(WAY[rooms[i - 1]], WAY[room], i)
			_cross(WAY[room], i)
			_sheet.draw_string(_font, WAY[room] + NAMES[room], t("room." + room), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, LEAD)
	if lamps() > 0:
		_line(WAY.ditch, LAMP + Vector2(-2, 12), 9)
		for j in 7:
			_sheet.draw_circle(LAMP, 34.0 - j * 4.4, Color(1.0, 0.66, 0.22, 0.10), true, -1.0, true)
		_sheet.draw_circle(LAMP, 7.0, HEART, true, -1.0, true)
		_sheet.draw_circle(LAMP + Vector2(-1.6, -1.8), 2.8, Color("#ffd98a"), true, -1.0, true)
	var here: Vector2 = WAY.get(g.now.room, WAY.landing)
	if g.now.room == "ditch" and lamps() > 0:
		here = LAMP + Vector2(30, 26)
	_him(here + Vector2(0, -30))
	_sheet.draw_set_transform(Vector2.ZERO)


## Two strokes beside each other that never quite meet: his lines are crooked.
func _line(a: Vector2, b: Vector2, own: int) -> void:
	var across := (b - a).normalized().orthogonal()
	for s in 2:
		var line := PackedVector2Array()
		for i in 19:
			var u := i / 18.0
			line.append(a.lerp(b, u) + across * (13.0 * sin(u * PI) * (1.0 if own % 2 == 0 else -1.0) + 2.2 * sin(u * 17.0 + own * 2.0 + s) + 1.6 * s))
		_sheet.draw_polyline(line, Color(LEAD, 0.72 - 0.3 * s), 2.6 - s, true)


func _cross(at: Vector2, own: int) -> void:
	for w: Array in [[Vector2(-8, -7), Vector2(8, 8)], [Vector2(8, -8), Vector2(-7, 7)]]:
		_sheet.draw_line(at + w[0] + Vector2(own % 3, 0), at + w[1], Color(HEART, 0.92), 3.4, true)


## His own small head, cut out round, on a scrap of paper.
func _him(at: Vector2) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 28:
		var way := Vector2.from_angle(TAU * i / 28)
		points.append(at + way * (21.0 + 0.8 * sin(i * 2.3)))
		uvs.append(Vector2(0.5, 0.5) + way * 0.5)
	_sheet.draw_circle(at + Vector2(1.5, 2.5), 25.0, Color(0.1, 0.06, 0.08, 0.35), true, -1.0, true)
	_sheet.draw_circle(at, 24.5, Color("#f6e8c4"), true, -1.0, true)
	_sheet.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, _head)
