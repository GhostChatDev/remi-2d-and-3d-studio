class_name MapBar
extends Node2D
## Something across the way that says "not yet" by itself: the boom of a toll house, a rope before the ferry steps, or Dorrit's net, which is tied to the bough with the apples and goes up with it.
##   MapBar.put(game, "rope", 6540)            MapBar.put(game, "net", 2700, "apples")            bar.opens()

const HIGH: Dictionary = {"rope": 150.0, "net": 330.0, "boom": 190.0}
const WIDE: Dictionary = {"rope": 190.0, "net": 230.0, "boom": 330.0}
const WOOD: Array[Color] = [Color("#4a3325"), Color("#7a5638"), Color("#a67c4e")]
const ROPE: Array[Color] = [Color("#5a4630"), Color("#c0a06a")]
const THREAD: Color = Color("#5d6f73")
const GOES: int = 74                     # steps in which the net flies up

var game: MapGame
var kind: String
var tie: Vector2 = Vector2.INF           # where the net is tied to
var _pack := ActBatch.new()
var _t: int = 0
var _goes: int = 0
var _feet: Array[float] = []
var _paper: Texture2D = load("res://game/ui/key.webp")


static func put(g: MapGame, kind_: String, x: float, tied: String = "") -> MapBar:
	var b := MapBar.new()
	b.game = g
	b.kind = kind_
	b.position = g.stage.stands(x)
	b.z_as_relative = false
	b.z_index = -6
	for side: float in [-0.5, 0.5]:
		b._feet.append(g.stage.stands(x + side * float(WIDE[kind_])).y - b.position.y)
	if tied != "" and g.stage.place.level.spots.has(tied):
		var at: Array = g.stage.place.level.spots[tied][0]
		b.tie = Vector2(at[0], at[1]) + Vector2(MapApples.WIDE * 0.8, 10.0) - b.position
	g.view.world.add_child(b)
	return b


func says() -> String:
	return "map_ui." + kind


## The net flies up to the bough and hangs there, out of the way.
func opens() -> void:
	if _goes == 0:
		_goes = 1
		MapSounds.play("net_up", position)                  # rope through a ring, for both


func _physics_process(_delta: float) -> void:
	_t += 1
	if _goes > 0 and _goes < GOES:
		_goes += 1
	queue_redraw()


func _draw() -> void:
	var tone := game.stage.tone_at(position + Vector2(0, -120)).lerp(Color.WHITE, 0.10)
	var half: float = WIDE[kind] * 0.5
	var high: float = HIGH[kind]
	var sway := 0.0 if ActJuice.calm else sin(_t * 0.028)
	for i in ([1] if kind == "boom" else [0, 1]):
		_post(Vector2(-half if i == 0 else half, _feet[i]), high, tone)
	var a := Vector2(-half, _feet[0] - high + 16.0)
	var b := Vector2(half, _feet[1] - high + 16.0)
	if kind == "boom":
		return _boom(tone)
	if kind == "net":
		return _net(a, b, sway, tone)
	var middle := (a + b) * 0.5 + Vector2(5.0 * sway, 46.0)
	_rope(a, middle, b, tone)
	draw_set_transform(middle + Vector2(0, -4), 0.05 * sway, Vector2.ONE)
	draw_texture_rect(_paper, Rect2(-34, 0, 68, 56), false, tone)
	for way: Array in [[Vector2(-14, 16), Vector2(14, 42)], [Vector2(14, 16), Vector2(-14, 42)]]:            # a crossed out way needs no words
		draw_line(way[0], way[1], Color("#a8400f") * tone, 6.0, true)
	draw_set_transform(Vector2.ZERO)


func _post(foot: Vector2, high: float, tone: Color) -> void:
	var top := foot + Vector2(0, -high)
	draw_line(foot + Vector2(0, 10), top, WOOD[0] * tone, 19.0, true)
	draw_line(foot + Vector2(-2, 8), top + Vector2(-2, 0), WOOD[1] * tone, 12.0, true)
	draw_line(foot + Vector2(-5, 4), top + Vector2(-5, 3), WOOD[2] * tone, 3.5, true)
	draw_circle(top, 9.5, WOOD[1] * tone, true, -1.0, true)


func _rope(a: Vector2, middle: Vector2, b: Vector2, tone: Color) -> void:
	var line := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		line.append(a.lerp(middle, u).lerp(middle.lerp(b, u), u))
	draw_polyline(line, ROPE[0] * tone, 8.0, true)
	draw_polyline(line, ROPE[1] * tone, 4.0, true)


## Threads crosswise between a rope above and a rope below. Going up it folds together towards the bough.
func _net(a: Vector2, b: Vector2, sway: float, tone: Color) -> void:
	var u := _goes / float(GOES)
	var up := smoothstep(0.0, 1.0, u) + 0.12 * sin(u * PI * 3.0) * (1.0 - u)
	var hangs := tie if tie != Vector2.INF else Vector2(0, -900)
	var a1 := a.lerp(hangs + Vector2(-46, 6), up)
	var b1 := b.lerp(hangs + Vector2(46, 0), up)
	var low := lerpf(HIGH.net - 40.0, 150.0, up)
	_rope(hangs, (hangs + b) * 0.5 + Vector2(0, 26.0 * (1.0 - up)), (b * 0.6 + a * 0.4).lerp(hangs + Vector2(0, 6), up) + Vector2(0, 18.0 * (1.0 - up)), tone)
	var rows := 9
	var cols := 10
	var points: Array[PackedVector2Array] = []
	for r in rows:
		var line := PackedVector2Array()
		for c in cols:
			var x := c / float(cols - 1)
			var top := a1.lerp(b1, x) + Vector2(0, 24.0 * sin(PI * x))
			var y := low * r / (rows - 1.0)
			var wave := Vector2(6.0 * sin(r * 0.9 + c * 0.7 + _t * 0.03) * sway + 9.0 * sin(r * 1.7 + c * 2.3), 5.0 * sin(c * 1.9 + r))
			line.append(top + Vector2((0.5 - x) * y * 0.10, y) + wave * (r / float(rows)))
		points.append(line)
	for r in rows - 1:
		for c in cols:
			for d: int in [-1, 1]:
				if c + d >= 0 and c + d < cols and (r + c) % 2 == 0:
					draw_line(points[r][c], points[r + 1][c + d], THREAD * tone, 2.6, true)
	_rope(a1, (a1 + b1) * 0.5 + Vector2(0, 48.0), b1, tone)
	for c in range(1, cols - 1, 2):
		draw_circle(points[0][c] + Vector2(0, 2), 9.0, Color("#c8683e") * tone, true, -1.0, true)


## A long pole with red and white rings on a post; its short end carries a stone, and that lifts it when the toll is paid.
func _boom(tone: Color) -> void:
	var u := _goes / float(GOES)
	var up := smoothstep(0.0, 0.7, u) * 1.30 + 0.07 * sin(u * PI * 5.0) * (1.0 - u)
	var half: float = WIDE.boom * 0.5
	var turns := Vector2(half, _feet[1] - HIGH.boom + 40.0)
	var way := Vector2(-1, 0).rotated(up)
	var side := way.orthogonal() * 11.0
	const RINGS: int = 9
	var long: float = WIDE.boom + 40.0
	for i in RINGS:
		var a := turns + way * long * i / RINGS
		var b := turns + way * long * (i + 1) / RINGS
		var thin := 1.0 - 0.035 * i
		var c := Color("#b5432c") if i % 2 == 0 else Color("#e6dcc4")
		_pack.poly(PackedVector2Array([a - side * thin, b - side * thin, b + side * thin, a + side * thin]), c * tone)
		_pack.line(a + side * thin * 0.55, b + side * thin * 0.55, c.darkened(0.35) * tone, 5.0)
	_pack.line(turns, turns - way * 70.0, WOOD[1] * tone, 20.0)
	_pack.flush(self)
	var stone := turns - way * 78.0
	draw_circle(stone + Vector2(0, 16), 27.0, Color("#5c6168") * tone, true, -1.0, true)
	draw_circle(stone + Vector2(-6, 10), 17.0, Color("#7d838a") * tone, true, -1.0, true)
	draw_circle(turns, 9.0, WOOD[0] * tone, true, -1.0, true)
	var near := turns + way * long * 0.62          # a slip of paper with a coin on it: that is what it costs
	if u <= 0.0:
		draw_set_transform(near + Vector2(0, 8), 0.0 if ActJuice.calm else 0.05 * sin(_t * 0.028), Vector2.ONE)
		draw_texture_rect(_paper, Rect2(-30, 0, 60, 52), false, tone)
		draw_circle(Vector2(0, 27), 13.0, Color("#a8400f") * tone, false, 4.5, true)
		draw_line(Vector2(0, 21), Vector2(0, 33), Color("#a8400f") * tone, 4.5, true)
		draw_set_transform(Vector2.ZERO)
