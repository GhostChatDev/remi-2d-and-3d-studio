class_name MapThumbs
extends RefCounted
## The buttons for thumbs as torn paper with brush letters, in place of the plain circles of kit touch: where they are and what they do stays with the kit.
##   MapThumbs.dress(screens)          once, after TchPad.begin

const INK := Color("#2b2a30")
const PRESSED := Color("#ffd27a")
const PAPER: float = 0.86                       # how thick the paper lies over the picture
const TURNS: Array[float] = [-0.05, 0.06, -0.08, 0.04, 0.07, -0.04]

var pad: TchPad
var screens: TalScreens
var _paper: Texture2D = load("res://game/ui/card.webp")


static func dress(s: TalScreens) -> MapThumbs:
	var pad_ := TchPad._one
	if not is_instance_valid(pad_):
		return null
	if pad_._face == null:                                       # it comes in a moment later
		pad_.ready.connect(func() -> void: dress(s))
		return null
	var t := MapThumbs.new()
	t.pad = pad_
	t.screens = s
	pad_.set_meta("paper", t)                                    # lives as long as the pad
	pad_._face.draw.disconnect(pad_._draw_face)
	pad_._face.draw.connect(t._draw)
	return t


## Beside the picture lies paper too, dark, so that nobody looks there.
static func margins(view: ActPixelView) -> void:
	var paper := Margins.new()
	paper.view = view
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	view._layer.add_child(paper)
	view._layer.move_child(paper, 0)
	view._back.visible = false                                   # the paper is where the dark ground was


## The paper beside the picture: only the strips that are seen are painted, not the whole screen under the game.
class Margins extends Control:
	var view: ActPixelView
	var _sheet: Texture2D = load("res://game/ui/sheet.webp")
	var _seen: Rect2 = Rect2()

	func _process(_delta: float) -> void:
		var now := Rect2(view._picture.position, view._picture.size)
		if now != _seen:
			_seen = now
			queue_redraw()

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		var whole := _sheet.get_size()
		var part := Rect2(whole * 0.2, whole * 0.6)              # from its middle: its torn edge would be seen as a line
		var by := maxf(size.x / part.size.x, size.y / part.size.y)
		var from := (size - part.size * by) * 0.5
		var shown := Rect2(view._picture.position, view._picture.size).intersection(all)
		for strip: Rect2 in [Rect2(0, 0, size.x, shown.position.y), Rect2(0, shown.end.y, size.x, size.y - shown.end.y),
				Rect2(0, shown.position.y, shown.position.x, shown.size.y), Rect2(shown.end.x, shown.position.y, size.x - shown.end.x, shown.size.y)]:
			if strip.size.x >= 1.0 and strip.size.y >= 1.0:
				draw_texture_rect_region(_sheet, strip, Rect2(part.position + (strip.position - from) / by, strip.size / by), Color(0.30, 0.25, 0.24))


func _draw() -> void:
	var f := pad._face
	if not pad.spots.pad.is_empty():
		if pad.layout.get("move", "") == "joy":
			_joystick(f)
		else:
			_cross(f)
	var i := 0
	for b: Dictionary in pad.spots.buttons:
		i += 1
		var lit: bool = pad._down.has(b.code)
		var r: float = b.r * (0.92 if lit else 1.0)
		_sheet(f, b.at, r * Vector2(1.95, 1.62), TURNS[i % TURNS.size()], lit)
		if b.name == "START":
			for x: float in [-0.30, 0.08]:
				f.draw_line(b.at + Vector2(x + 0.12, -0.34) * r, b.at + Vector2(x + 0.09, 0.34) * r, INK, r * 0.17, true)
			continue
		_word(f, b.word if b.word != "" else b.name, b.at, r * 0.70, r * 1.5)
	f.draw_set_transform(Vector2.ZERO)


func _sheet(f: Control, at: Vector2, size: Vector2, turn: float, lit: bool) -> void:
	f.draw_set_transform(at, turn)
	f.draw_texture_rect(_paper, Rect2(-size * 0.5 + Vector2(0, size.y * 0.05), size), false, Color(0.05, 0.03, 0.06, 0.35))
	f.draw_texture_rect(_paper, Rect2(-size * 0.5, size), false, Color(PRESSED, 1.0) if lit else Color(1, 1, 1, PAPER))
	f.draw_set_transform(Vector2.ZERO)


func _cross(f: Control) -> void:
	var r: float = pad.spots.pad.r
	for way: String in TchPad.WAYS:
		var d: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[way]
		var at: Vector2 = pad._middle + d * r * 0.66
		_sheet(f, at, Vector2.ONE * r * 0.72, 0.05 * d.x + 0.06 * d.y, pad._down.has(TchPad.WAYS[way]))
		var side := d.orthogonal()
		var line := PackedVector2Array([at - d * r * 0.10 + side * r * 0.15, at + d * r * 0.13, at - d * r * 0.10 - side * r * 0.15])
		f.draw_polyline(line, INK, r * 0.055, true)


## A round slip of paper lies in a ring of pencil lines and goes where the thumb goes.
func _joystick(f: Control) -> void:
	var r: float = pad.spots.pad.r
	var m: Vector2 = pad.spots.pad.at if TchPad.editing else pad._middle
	f.draw_circle(m, r, Color(0.10, 0.07, 0.09, 0.38), true, -1.0, true)
	f.draw_arc(m, r, 0.0, TAU, 56, Color(1.0, 0.97, 0.88, 0.80), r * 0.045, true)
	f.draw_arc(m + Vector2(r * 0.012, -r * 0.010), r * 0.925, 0.4, 5.9, 48, Color(1.0, 0.97, 0.88, 0.32), r * 0.022, true)
	for way: String in TchPad.WAYS:
		var d: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[way]
		var side := d.orthogonal()
		var at := m + d * r * 0.76
		f.draw_polyline(PackedVector2Array([at - d * r * 0.05 + side * r * 0.11, at + d * r * 0.07, at - d * r * 0.05 - side * r * 0.11]), PRESSED if pad._down.has(TchPad.WAYS[way]) else Color(1.0, 0.97, 0.88, 0.75), r * 0.05, true)
	var knob := m + pad._thumb * r * 0.55
	f.draw_circle(knob + Vector2(0, r * 0.05), r * 0.43, Color(0.05, 0.03, 0.06, 0.35), true, -1.0, true)
	f.draw_circle(knob, r * 0.42, PRESSED if pad._thumb != Vector2.ZERO else Color("#f6ecd4", 0.95), true, -1.0, true)
	f.draw_arc(knob, r * 0.40, 0.0, TAU, 40, INK, r * 0.035, true)
	f.draw_arc(knob, r * 0.27, 0.6, 5.6, 32, Color(INK, 0.45), r * 0.022, true)


func _word(f: Control, text: String, middle: Vector2, tall: float, most: float) -> void:
	var font: Font = screens.look.theme.default_font
	var full := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(tall), 6)).x
	var px := maxi(int(tall * minf(1.0, most / full)), 6)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	f.draw_string(font, middle + Vector2(-wide * 0.5, px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
