class_name MurFx
extends RefCounted
## What a move looks like: the user jumps at the foe or sends something over, in the shape and colour of its type.

const HITS_AT: int = 22          # step at which the thing arrives
const SHAPES: Dictionary = {
	"plain": ["..#..", ".###.", "#####", ".###.", "..#.."], "flame": ["..#..", ".##..", ".###.", "##o##", ".###."],
	"moss": ["...##", ".###.", "##o#.", ".###.", "#...."], "stone": [".###.", "#o###", "#####", "####.", ".##.."],
	"frost": ["..#..", "#.#.#", ".#o#.", "#.#.#", "..#.."], "rain": ["..#..", "..#..", ".###.", ".#o#.", ".###."],
	"spark": ["...#.", "..#..", ".####", "...#.", "..#.."], "gale": ["..###", ".#...", "#..##", ".#...", "..###"]}

static var _white: Dictionary = {}


## How far the user of a move moves at a step.
static func lunge(move: Dictionary, t: int, who: int) -> Vector2:
	var to := Vector2(14, -6) if who == 0 else Vector2(-14, 6)
	if move.kind == "body":
		if t < 10:
			return -to * 0.35 * (t / 10.0)
		if t < 16:
			return to * ((t - 10) / 6.0)
		return to * maxf(0.0, 1.0 - (t - 16) / 10.0)
	return Vector2(0, -absf(sin(t * 0.35)) * 3.0) if t < 18 else Vector2.ZERO


static func paint(c: CanvasItem, battle: MurBattle, e: Dictionary, t: int) -> void:
	var from := MurBattle.MY_AT + Vector2(52, 28)
	var to := MurBattle.FOE_AT + Vector2(32, 34)
	match e.get("id", ""):
		"move":
			var move: Dictionary = battle.game.book.rules.moves[e.move]
			if e.who == 1:
				var keep := from
				from = to
				to = keep
			_move(c, move, from, to, t)
		"sing":
			for n in 5:
				var at := (t - n * 6) / 26.0
				if at > 0.0 and at < 1.0:
					var p := from.lerp(to, at) + Vector2(0, sin(at * 9.0 + n) * 8.0 - 10.0)
					c.draw_rect(Rect2(p.round(), Vector2(4, 4)), Color("#ffd848"))
					c.draw_rect(Rect2(p.round() + Vector2(3, -6), Vector2(1, 7)), Color("#ffd848"))
		"mend", "level", "stage":
			var target := from if e.get("who", 0) == 0 else to
			var up: bool = e.get("up", true)
			if t < 34:
				for n in 9:
					var y := fposmod(t * 1.6 + n * 11.0, 44.0)
					var colour := Color("#80f0a0") if e.id == "mend" else (Color("#ffd848") if up else Color("#8060c0"))
					c.draw_rect(Rect2((target + Vector2(n * 7 - 30, (22 - y) if up else (y - 22))).round(), Vector2(2, 4)), colour)
		"damage":
			if t < 9:
				var target := from + Vector2(-8, 0) if e.who == 0 else to
				var far := 4.0 + t * 2.5
				var strong: bool = int(e.quarters) > 4 or e.crit
				for n in (12 if strong else 8):
					var p := target + Vector2.from_angle(n * TAU / (12 if strong else 8) + 0.3) * far
					c.draw_rect(Rect2(p.round(), Vector2(3, 3) if t < 5 else Vector2(2, 2)), Color("#fff0a0") if n % 2 else Color("#ffffff"))


static func _move(c: CanvasItem, move: Dictionary, from: Vector2, to: Vector2, t: int) -> void:
	var type: String = move.type if SHAPES.has(move.type) else "plain"
	if move.kind == "body":
		if t >= 14 and t < 26:
			for n in 4:
				stamp(c, type, to + Vector2.from_angle(n * TAU / 4 + t * 0.12) * (t - 10.0), 1.0)
			_slash(c, to, t - 14)
	elif move.kind == "voice":
		for n in 7:
			var at := (t - n * 2) / float(HITS_AT - 4)
			if at > 0.0 and at < 1.0:
				var wave := Vector2(0, sin(at * 7.0 + n * 1.7) * 10.0 * sin(at * PI))
				stamp(c, type, from.lerp(to, at) + wave, 1.0)
			elif at >= 1.0 and at < 1.5:
				stamp(c, type, to + Vector2.from_angle(n * 0.9) * (at - 1.0) * 60.0, 1.0)
	else:
		var on_me: bool = move.get("fx", []).all(func(f: Dictionary) -> bool: return f.get("to", "foe") == "me" or f.has("mend"))
		var target := from if on_me else to
		for n in 6:
			var turn := n * TAU / 6 + t * 0.14
			var far := (34.0 - t * 0.8) if not on_me else (6.0 + t * 0.8)
			stamp(c, type, target + Vector2(cos(turn) * far, sin(turn) * far * 0.45 - t * 0.3), 1.0)


static func _slash(c: CanvasItem, at: Vector2, t: int) -> void:
	for n in 3:
		var from := at + Vector2(-14 + n * 9, -16)
		var long := minf(t * 6.0, 26.0)
		for k in int(long):
			if k > t * 3 - 14:
				c.draw_rect(Rect2((from + Vector2(k * 0.5, k)).round(), Vector2(2, 1)), Color("#ffffff") if k % 3 else Color("#ffe8a0"))


static func stamp(c: CanvasItem, type: String, at: Vector2, alpha: float) -> void:
	var rows: Array = SHAPES[type]
	var ink: Color = MurUi.TYPES[type]
	var p := (at - Vector2(5, 5)).round()
	for y in 5:
		for x in 5:
			if rows[y][x] != ".":
				var colour := ink.lightened(0.6) if rows[y][x] == "o" else (ink.lightened(0.2) if y < 2 else ink)
				c.draw_rect(Rect2(p + Vector2(x, y) * 2.0, Vector2(2, 2)), Color(colour, alpha))


## The filled shape of a creature in white, for the moment it changes.
static func shape_of(kind: String) -> Texture2D:
	if not _white.has(kind):
		var img := MurCreatures.image(kind)
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					img.set_pixel(x, y, Color.WHITE)
		_white[kind] = ImageTexture.create_from_image(img)
	return _white[kind]
