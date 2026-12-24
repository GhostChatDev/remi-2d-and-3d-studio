class_name StrUi
extends RefCounted
## Colours, panels, arrows and commands drawn the same way on every page of Lantern Row.

const INK: Color = Color("#0c0816")
const NIGHT: Color = Color("#1a1230")
const PANEL: Color = Color("#2a1d49")
const EDGE: Color = Color("#6a4c93")
const PALE: Color = Color("#f6efdc")
const DIM: Color = Color("#a79cc4")
const GOLD: Color = Color("#ffcf4a")
const FIRE: Color = Color("#ff7a3c")
const SIDE: Array[Color] = [Color("#ffb84a"), Color("#6ec8ff")]
const BUTTONS: Dictionary = {"LP": ["LP", Color("#5aa8f0")], "RP": ["HP", Color("#e8485a")], "LK": ["LK", Color("#4ac48a")], "RK": ["HK", Color("#f08a30")], "AUX1": ["LAN", Color("#ffcf4a")], "AUX2": ["SUP", Color("#c878f0")]}
const ARROW: Dictionary = {
	6: ["....#..", "....##.", "#######", "....##.", "....#.."],
	3: ["##.....", "###...#", ".###..#", "..###.#", "...####", "....###", ".######"]}
const TURNS: Dictionary = {6: [6, 0], 2: [6, 1], 4: [6, 2], 8: [6, 3], 3: [3, 0], 1: [3, 1], 7: [3, 2], 9: [3, 3]}

static var _arrows: Dictionary = {}


static func panel(on: CanvasItem, r: Rect2, color: Color = PANEL, edge: Color = EDGE) -> void:
	on.draw_rect(r.grow(2), INK)
	on.draw_rect(r.grow(1), edge)
	on.draw_rect(r, color)
	on.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), color.lightened(0.18))
	for corner: Vector2 in [r.position + Vector2(-2, -2), Vector2(r.end.x + 1, r.position.y - 2), Vector2(r.position.x - 2, r.end.y + 1), r.end + Vector2.ONE]:
		on.draw_rect(Rect2(corner, Vector2.ONE), edge)


static func text(on: CanvasItem, what: String, at: Vector2, color: Color = PALE, align: float = 0.0, small: bool = false) -> float:
	return SprFont.draw(on, what, at.floor(), color, {"align": align, "shadow": INK, "small": small})


## A line on a dark strip across the picture: what the buttons do on this page.
static func foot(on: CanvasItem, what: String) -> void:
	on.draw_rect(Rect2(0, 256, 480, 14), Color(INK, 0.86))
	text(on, what, Vector2(240, 260), DIM, 0.5)


static func arrow(dir: int) -> Texture2D:
	if not _arrows.has(dir):
		var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
		var rows: Array = ARROW[TURNS[dir][0]]
		var full: Array[Vector2i] = []
		for y in rows.size():
			for x in 7:
				if rows[y][x] == "#":
					var p := Vector2i(x - 3, y - rows.size() / 2)
					for k: int in TURNS[dir][1]:
						p = Vector2i(-p.y, p.x)
					full.append(p + Vector2i(4, 4))
		for p in full:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not full.has(p + d):
					image.set_pixelv(p + d, INK)
		for p in full:
			image.set_pixelv(p, Color.WHITE)
		_arrows[dir] = ImageTexture.create_from_image(image)
	return _arrows[dir]


## A button as a coloured plate. `name` as in the data: LP RP LK RK AUX1 AUX2. Gives its width.
static func button(on: CanvasItem, name: String, at: Vector2) -> int:
	var entry: Array = BUTTONS[name]
	var wide := int(SprFont.measure(entry[0], 1.0, true).x) + 5
	on.draw_rect(Rect2(at + Vector2(1, 0), Vector2(wide - 2, 9)), INK)
	on.draw_rect(Rect2(at + Vector2(0, 1), Vector2(wide, 7)), INK)
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(wide - 2, 7)), entry[1])
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(wide - 2, 1)), (entry[1] as Color).lightened(0.5))
	SprFont.draw(on, entry[0], at + Vector2(3, 2), INK, {"small": true})
	return wide


## "236+LP" to its signs: [["dir", 2], ["dir", 3], ["dir", 6], ["btn", "LP"]]; a held direction is ["hold", 4].
static func signs(cmd: String) -> Array:
	var out: Array = []
	for part in cmd.split("+", false):
		if BUTTONS.has(part):
			out.append(["btn", part])
			continue
		var hold := false
		for c in part:
			if c == "[" or c == "]":
				hold = c == "["
			elif c != "5":
				out.append(["hold" if hold else "dir", int(c)])
	return out


## Draws a command with arrows and buttons; looks_right false turns the arrows round. Gives its width.
static func command(on: CanvasItem, cmd: String, at: Vector2, looks_right: bool = true) -> int:
	var x := 0
	var last := ""
	for s: Array in signs(cmd):
		if s[0] == "btn":
			if last != "":
				if last == "btn":
					on.draw_rect(Rect2(at + Vector2(x, 4), Vector2(3, 1)), DIM)
					on.draw_rect(Rect2(at + Vector2(x + 1, 3), Vector2(1, 3)), DIM)
					x += 4
				else:
					x += 1
			x += button(on, s[1], at + Vector2(x, 0)) + 1
		else:
			var dir: int = s[1]
			if not looks_right and dir % 3 != 2:
				dir += 2 if dir % 3 == 1 else -2
			if s[0] == "hold":
				on.draw_rect(Rect2(at + Vector2(x - 1, -1), Vector2(11, 11)), GOLD)
				on.draw_rect(Rect2(at + Vector2(x, 0), Vector2(9, 9)), NIGHT)
			on.draw_texture(arrow(dir), at + Vector2(x, 0), GOLD if s[0] == "hold" else PALE)
			x += 11 if s[0] == "hold" else 9
		last = s[0]
	return x


## A soft diagonal pattern that slides slowly, behind menus.
static func night_sky(on: CanvasItem, step: int, tint: Color = NIGHT) -> void:
	on.draw_rect(Rect2(0, 0, 480, 270), tint)
	var slide := step / 4 % 48
	for i in range(-6, 12):
		var x := i * 48 + slide
		on.draw_colored_polygon([Vector2(x + 24, 0), Vector2(x + 48, 0), Vector2(x - 87, 270), Vector2(x - 111, 270)], tint.lightened(0.035))


## A paper lamp, `size` px wide; lit 0..1.
static func lamp(on: CanvasItem, at: Vector2, lit: float, color: Color = Color("#ff9a3c")) -> void:
	for k in 3:
		on.draw_circle(at, 13.0 - k * 3.0, Color(color, 0.12 * lit))
	on.draw_rect(Rect2(at + Vector2(-4, -6), Vector2(9, 13)), INK)
	on.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(13, 9)), INK)
	var body := Color("#4a3560").lerp(color, lit)
	on.draw_rect(Rect2(at + Vector2(-3, -5), Vector2(7, 11)), body)
	on.draw_rect(Rect2(at + Vector2(-5, -3), Vector2(11, 7)), body)
	on.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(5, 7)), Color("#6a5080").lerp(Color("#fff2b8"), lit))
	on.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(7, 2)), Color("#8a5a34"))
