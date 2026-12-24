class_name ArnStyle
extends RefCounted
## The look of all words and bars: ink and lamp light, letters that lean forward, plates with cut corners. Sizes are for 1280 x 720.

const INK := Color("#0c0e17")
const PAPER := Color("#f6ecd8")
const SOFT := Color("#a8a7b8")
const LAMP := Color("#ffb648")
const HOT := Color("#ff5a3c")
const COOL := Color("#7fd0ff")
const GOOD := Color("#7ee08c")
const BUTTON_COLORS: Dictionary = {"LP": Color("#ff6a5a"), "RP": Color("#ffb03a"), "LK": Color("#5ab4ff"), "RK": Color("#7ee08c"), "AUX1": Color("#ffd98a"), "AUX2": Color("#c78bff")}
const BUTTON_NAMES: Dictionary = {"LP": "1", "RP": "2", "LK": "3", "RK": "4", "AUX1": "L", "AUX2": "S"}

static var _big: FontVariation
static var _plain: FontVariation


## Heavy, leaning letters for names, numbers and shouts.
static func big() -> Font:
	if _big == null:
		_big = FontVariation.new()
		_big.base_font = ThemeDB.fallback_font
		_big.variation_embolden = 1.25
		_big.variation_transform = Transform2D(Vector2(1.04, 0), Vector2(0.20, 1.0), Vector2.ZERO)
		_big.spacing_glyph = 1
	return _big


static func plain() -> Font:
	if _plain == null:
		_plain = FontVariation.new()
		_plain.base_font = ThemeDB.fallback_font
		_plain.variation_embolden = 0.35
	return _plain


## `side`: -1 the text begins at x, 0 its middle is there, 1 it ends there. Returns its width.
static func text(c: CanvasItem, at: Vector2, words: String, size: int, color: Color, side: int = -1, heavy: bool = false, line: int = 0, line_color := INK) -> float:
	var font: Font = big() if heavy else plain()
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= wide * (side + 1) * 0.5
	if line > 0:
		c.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, line, Color(line_color, line_color.a * color.a))
	c.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return wide


static func width(words: String, size: int, heavy: bool = false) -> float:
	return (big() if heavy else plain()).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Several lines, broken at the width. Returns the height used.
static func block(c: CanvasItem, at: Vector2, words: String, size: int, color: Color, wide: float, side: int = -1) -> float:
	var y: float = 0.0
	for line in lines_of(words, size, wide):
		text(c, at + Vector2(0, y), line, size, color, side)
		y += size * 1.42
	return y


static func lines_of(words: String, size: int, wide: float) -> Array[String]:
	var out: Array[String] = []
	for part in words.split("\n"):
		var line: String = ""
		for word in part.split(" "):
			var more: String = word if line == "" else line + " " + word
			if width(more, size) > wide and line != "":
				out.append(line)
				line = word
			else:
				line = more
		out.append(line)
	return out


## A plate that leans: `lean` px to the right at the top.
static func slant(at: Rect2, lean: float) -> PackedVector2Array:
	return [at.position + Vector2(lean, 0), Vector2(at.end.x + lean, at.position.y), at.end, Vector2(at.position.x, at.end.y)]


static func plate(c: CanvasItem, at: Rect2, lean: float, top: Color, low: Color) -> void:
	c.draw_polygon(slant(at, lean), [top, top, low, low])


static func frame(c: CanvasItem, at: Rect2, lean: float, color: Color, wide: float = 2.0) -> void:
	var p := slant(at, lean)
	p.append(p[0])
	c.draw_polyline(p, color, wide, true)


## A paper lantern as a sign: rounds won, the lantern of the rules.
static func lantern(c: CanvasItem, at: Vector2, r: float, body: Color, burning: float, line := INK) -> void:
	if burning > 0.0:
		for i in 4:
			c.draw_circle(at, r * (1.35 + i * 0.35), Color(LAMP, 0.13 * burning))
	var p: PackedVector2Array = []
	for i in 18:
		var a: float = TAU * i / 18.0
		p.append(at + Vector2(cos(a) * r * 0.80, sin(a) * r))
	c.draw_colored_polygon(p, line)
	var q: PackedVector2Array = []
	for i in 18:
		var a: float = TAU * i / 18.0
		q.append(at + Vector2(cos(a) * r * 0.66, sin(a) * r * 0.86))
	c.draw_colored_polygon(q, body)
	if burning > 0.0:
		c.draw_circle(at + Vector2(0, r * 0.1), r * 0.36, Color(1.0, 0.95, 0.75, burning))
	for y: float in [-0.35, 0.35]:
		c.draw_line(at + Vector2(-r * 0.6, y * r), at + Vector2(r * 0.6, y * r), Color(line, 0.45), maxf(1.0, r * 0.09))
	c.draw_rect(Rect2(at + Vector2(-r * 0.42, -r * 1.12), Vector2(r * 0.84, r * 0.26)), line)
	c.draw_rect(Rect2(at + Vector2(-r * 0.42, r * 0.86), Vector2(r * 0.84, r * 0.26)), line)


## A command such as "66+RP" or "3+LP" as arrows and round buttons. Returns its width.
static func command(c: CanvasItem, at: Vector2, cmd: String, size: float = 22.0) -> float:
	var x: float = at.x
	for part in cmd.split("+", false):
		if FightInput.NAMES.has(part):
			if x > at.x and _pressed_before(cmd, part):
				text(c, Vector2(x + size * 0.12, at.y + size * 0.32), "+", int(size * 0.8), SOFT, 0)
				x += size * 0.30
			button(c, Vector2(x + size * 0.5, at.y), size * 0.46, part)
			x += size * 1.0
		else:
			for letter in part:
				if letter == "[" or letter == "]":
					continue
				if letter == "5":                      # and then
					text(c, Vector2(x + size * 0.32, at.y + size * 0.32), ">", int(size * 0.8), SOFT, 0)
					x += size * 0.55
					continue
				arrow(c, Vector2(x + size * 0.5, at.y), size * 0.44, letter.to_int())
				x += size * 0.95
			x += size * 0.10
	return x - at.x


static func _pressed_before(cmd: String, part: String) -> bool:
	var parts := cmd.split("+", false)
	var i: int = parts.find(part)
	return i > 0 and FightInput.NAMES.has(parts[i - 1])


static func button(c: CanvasItem, at: Vector2, r: float, id: String, strong: float = 1.0) -> void:
	var color: Color = BUTTON_COLORS[id]
	c.draw_circle(at, r, Color(INK, strong), true, -1.0, true)
	c.draw_circle(at, r * 0.84, Color(color, strong), true, -1.0, true)
	c.draw_circle(at - Vector2(0, r * 0.2), r * 0.58, Color(color.lightened(0.25), strong * 0.7), true, -1.0, true)
	text(c, at + Vector2(0, r * 0.48), BUTTON_NAMES[id], int(r * 1.3), Color(INK, strong), 0, true)


## A direction of the number pad as an arrow; 5 is a dot.
static func arrow(c: CanvasItem, at: Vector2, r: float, dir: int, color := PAPER) -> void:
	if dir == 5 or dir < 1 or dir > 9:
		c.draw_circle(at, r * 0.28, Color(color, 0.6))
		return
	@warning_ignore("integer_division")
	var way := Vector2((dir - 1) % 3 - 1, 1 - (dir - 1) / 3).normalized()
	var side := way.orthogonal()
	c.draw_colored_polygon([at + way * r, at + side * r * 0.72 + way * r * 0.05, at + side * r * 0.28 + way * r * 0.05, at + side * r * 0.28 - way * r * 0.85,
		at - side * r * 0.28 - way * r * 0.85, at - side * r * 0.28 + way * r * 0.05, at - side * r * 0.72 + way * r * 0.05], color)


static func arrive(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)
