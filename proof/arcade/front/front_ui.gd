class_name FrontUi
extends RefCounted
## Colours, letters and buttons of the front page.

const BACK := Color("#120e1c")
const INK := Color("#f6f0ff")
const SOFT := Color("#b4a9cc")
const LIGHT := Color("#ffc65c")
const DEEP := Color("#231a36")

static var _fonts: Dictionary = {}


static func bold(weight: float = 0.8, apart: int = 0) -> Font:
	var id := "%s %d" % [weight, apart]
	if not _fonts.has(id):
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = weight
		f.spacing_glyph = apart
		_fonts[id] = f
	return _fonts[id]


static func label(text: String, px: int, color: Color = INK, weight: float = 0.0, apart: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	if weight > 0.0 or apart != 0:
		l.add_theme_font_override("font", bold(weight, apart))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func box(color: Color, edge: Color = Color.TRANSPARENT, line: int = 0, pad: int = 26, round_by: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.set_border_width_all(line)
	s.set_corner_radius_all(round_by)
	s.content_margin_left = pad
	s.content_margin_right = pad
	return s


## `main` is the one button the page wants you to press.
static func button(text: String, tall: float, px: int, main: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(tall, tall)
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_font_override("font", bold(0.9 if main else 0.5, 1))
	var ink := BACK if main else INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	var plain := box(LIGHT if main else Color(DEEP, 0.85), Color(INK, 0.22), 0 if main else 2)
	var over := box(LIGHT.lightened(0.35) if main else DEEP.lightened(0.12), LIGHT if not main else Color.TRANSPARENT, 0 if main else 2)
	b.add_theme_stylebox_override("normal", plain)
	b.add_theme_stylebox_override("hover", over)
	b.add_theme_stylebox_override("pressed", over)
	var ring := box(Color.TRANSPARENT, INK, 3, 26, 18)
	ring.draw_center = false
	ring.set_expand_margin_all(6)
	b.add_theme_stylebox_override("focus", ring)
	return b
