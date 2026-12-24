class_name NdUi
extends RefCounted
## Words, buttons and panels in the look of this game.

const INK := Color("#f3ecdf")
const SOFT := Color("#a9b2d0")
const GOLD := Color("#ffc27a")
const MINT := Color("#5ff2c8")
const RED := Color("#ff6b5e")
const DEEP := Color(0.055, 0.075, 0.155, 0.86)

static var _theme: Theme
static var _bold: FontVariation
static var _wide: FontVariation


static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	return _bold


## For titles: heavy, leaning forward, a little apart.
static func wide() -> Font:
	if _wide == null:
		_wide = FontVariation.new()
		_wide.base_font = ThemeDB.fallback_font
		_wide.variation_embolden = 1.5
		_wide.variation_transform = Transform2D(Vector2(1.06, 0), Vector2(0.2, 1), Vector2.ZERO)
		_wide.spacing_glyph = 2
	return _wide


static func flat(color: Color, edge := Color.TRANSPARENT, left: int = 0, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.border_width_left = left
	s.set_content_margin_all(pad)
	s.content_margin_top = pad * 0.55
	s.content_margin_bottom = pad * 0.55
	s.skew = Vector2(0.12, 0)
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	for kind: String in ["Button", "LineEdit"]:
		_theme.set_stylebox("normal", kind, flat(Color(0.10, 0.13, 0.25, 0.80), Color("#46507a"), 4, 16))
		_theme.set_stylebox("hover", kind, flat(Color(0.17, 0.21, 0.37, 0.92), GOLD, 4, 16))
		_theme.set_stylebox("pressed", kind, flat(GOLD, INK, 4, 16))
		_theme.set_stylebox("disabled", kind, flat(Color(0.08, 0.09, 0.16, 0.6), Color("#2a3050"), 4, 16))
		_theme.set_stylebox("read_only", kind, flat(Color(0.08, 0.09, 0.16, 0.6), Color("#2a3050"), 4, 16))
		var on := flat(Color(0, 0, 0, 0), GOLD, 4, 16)
		on.set_border_width_all(2)
		on.border_width_left = 8
		on.bg_color = Color(GOLD, 0.20)
		_theme.set_stylebox("focus", kind, on)
		_theme.set_font_size("font_size", kind, 21)
		_theme.set_font("font", kind, bold())
		_theme.set_color("font_color", kind, INK)
		_theme.set_color("font_focus_color", kind, GOLD)
		_theme.set_color("font_hover_color", kind, INK)
		_theme.set_color("font_pressed_color", kind, Color("#1a1020"))
		_theme.set_color("font_disabled_color", kind, Color("#626b8d"))
	_theme.set_font_size("font_size", "Label", 19)
	_theme.set_color("font_color", "Label", INK)
	_theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	_theme.set_constant("shadow_offset_x", "Label", 1)
	_theme.set_constant("shadow_offset_y", "Label", 2)
	_theme.set_stylebox("panel", "PanelContainer", flat(DEEP, GOLD, 0, 22))
	return _theme


static func label(text: String, size: int = 19, color := INK, heavy: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if heavy:
		l.add_theme_font_override("font", wide() if size >= 30 else bold())
	return l


## A button that makes the menu sounds. `text` may be a Callable that gives the words, for things that change.
static func button(text: Variant, what: Callable, wide_px: float = 400.0) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(wide_px, 42)
	b.text = text.call() if text is Callable else text
	b.focus_entered.connect(func() -> void: SndBox.play("menu"))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.pressed.connect(func() -> void:
		SndBox.play("select")
		what.call()
		if text is Callable and is_instance_valid(b):
			b.text = text.call())
	return b


## "< words >": left and right, or a press, go through the choices. `change` gets -1 or 1, `text` gives the words.
static func choice(text: Callable, change: Callable, wide_px: float = 400.0) -> Button:
	var b := NdUi.button(text, func() -> void: change.call(1), wide_px)
	b.gui_input.connect(func(e: InputEvent) -> void:
		for way: Array in [["ui_left", -1], ["ui_right", 1]]:
			if e.is_action_pressed(way[0], true):
				change.call(way[1])
				SndBox.play("menu")
				b.text = text.call()
				b.accept_event())
	b.set_meta("again", func() -> void: b.text = text.call())
	return b


## Writes centred or left text with a dark rim, for things drawn by hand.
static func write(c: CanvasItem, at: Vector2, text: String, size: int, color: Color, align: int = 0, font: Font = null) -> void:
	font = bold() if font == null else font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= w * [0.0, 0.5, 1.0][align]
	@warning_ignore("integer_division")
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 7), Color(0.04, 0.03, 0.10, 0.85 * color.a))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
