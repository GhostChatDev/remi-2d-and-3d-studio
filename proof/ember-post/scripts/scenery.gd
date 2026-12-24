class_name Scenery
extends Node2D
## Draws the world: sky, far hills, trees, ground, lamps, dangers. Style 7 (silhouette) from 03:
## a glowing sky, ink-black shapes, and warm light only where someone is.

const T: float = Fox.T
const INK: Color = Fox.INK
const WARM: Color = Color("#ffb44d")

var game: EmberPost
var glow: GradientTexture2D


func _init(p_game: EmberPost) -> void:
	game = p_game


func _ready() -> void:
	glow = GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.gradient = Gradient.new()
	glow.gradient.colors = [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)]
	glow.gradient.offsets = [0.0, 0.35, 1.0]


func _process(_delta: float) -> void:
	queue_redraw()


func _light(at: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


func _draw() -> void:
	var size := get_viewport_rect().size
	var cam := game.camera.get_screen_center_position()
	var view := Rect2(cam - size * 0.5, size)
	# The sky goes from evening to night as the fox gets further.
	var late := clampf(game.fox.position.x / (Level.land().length() * T), 0.0, 1.0)
	var top := Color("#4a2a6a").lerp(Color("#0b1030"), late)
	var middle := Color("#d8607a").lerp(Color("#3a3a78"), late)
	var low := Color("#ffc27a").lerp(Color("#8a78a8"), late)
	var y0 := view.position.y
	var h := size.y
	for band: Array in [[y0, y0 + h * 0.5, top, middle], [y0 + h * 0.5, y0 + h, middle, low]]:
		draw_polygon([Vector2(view.position.x, band[0]), Vector2(view.end.x, band[0]), Vector2(view.end.x, band[1]), Vector2(view.position.x, band[1])], [band[2], band[2], band[3], band[3]])
	for i in 60:   # stars come out late
		var s := Vector2(fposmod(i * 397.0, size.x), fposmod(i * 211.0, h * 0.55))
		draw_circle(view.position + s, 1.0 + (i % 3) * 0.5, Color(1, 1, 1, late * (0.4 + 0.4 * sin(game.clock * 2.0 + i))))
	var sun := view.position + Vector2(size.x * 0.68, h * lerpf(0.52, 0.2, late))
	_light(sun, 330.0, Color("#ffd9a0", lerpf(0.75, 0.35, late)))
	draw_circle(sun, 62.0, Color("#fff0c8").lerp(Color("#dfe6ff"), late))
	for layer: Array in [[0.12, 0.62, 95.0, 0.62], [0.28, 0.72, 75.0, 0.38], [0.5, 0.84, 60.0, 0.24]]:
		_hills(view, layer[0], y0 + h * layer[1], layer[2], INK.lerp(middle, layer[3]), layer[0] > 0.2)
	_ground(view)
	for l in game.lamps:
		_lamp(l.pos, l.lit, 1.0)
	_lamp(game.goal, game.state == EmberPost.State.WON, 1.7)
	for x: int in game.lifts:
		for i in 5:
			var k := fposmod(game.clock * 0.7 + i * 0.2 + sin(x * 3.7) * 0.5, 1.0)
			var at := Vector2((x + 0.5 + 0.2 * sin(k * 9.0 + x)) * T, EmberPost.BASE_Y + 2.0 * T - k * (EmberPost.LIFT_TOP + 2.0 * T))
			draw_line(at, at - Vector2(0, 26), Color(1.0, 0.92, 0.8, 0.5 * sin(k * PI)), 2.0, true)
	for b in game.brambles:
		for i in 7:
			var a := -PI * 0.5 + (i - 3) * 0.33
			var tip := b + Vector2(cos(a) * 26.0, sin(a) * (24.0 + 6.0 * sin(i * 5.0)))
			draw_colored_polygon([b + Vector2((i - 3) * 4.0 - 4.0, 2), b + Vector2((i - 3) * 4.0 + 4.0, 2), tip], INK)
			draw_circle(tip, 2.5, Color("#ff4a4a"))   # danger has its own colour and its own shape
	for i in game.sweepers.size():
		var at := Vector2(game.sweeper_x(i), game.sweepers[i].y)
		for k in 7:
			draw_line(at + Vector2(-15 + k * 5, -14), at + Vector2(-24 + k * 8 + 3.0 * sin(game.clock * 14.0 + k), 0), INK, 4.0, true)
		draw_circle(at - Vector2(0, 22), 17.0, INK)
		draw_rect(Rect2(at - Vector2(4, 48), Vector2(8, 14)), INK)
		_light(at - Vector2(0, 24), 34.0, Color("#ff4a4a", 0.8))
		draw_circle(at - Vector2(0, 24), 5.0, Color("#ff5a4a"))
	var follow := 0
	for e in game.embers:
		var at: Vector2 = e.pos + Vector2(0, 5.0 * sin(game.clock * 3.0 + e.pos.x))
		if e.taken:   # carried embers trail behind the fox
			follow += 1
			at = game.fox.position + Vector2(-game.fox.facing * (24.0 + follow * 17.0), -22.0 + 5.0 * sin(game.clock * 4.0 + follow))
			if game.state == EmberPost.State.WON:
				continue
		_light(at, 58.0, Color(WARM, 0.85))
		draw_circle(at, 7.0, Color("#fff0c0"))


func _hills(view: Rect2, speed: float, y: float, height: float, color: Color, trees: bool) -> void:
	var shift := view.position.x * (1.0 - speed)
	var points: PackedVector2Array = []
	var x := floorf((view.position.x - shift) / 40.0) * 40.0
	while x + shift < view.end.x + 80.0:
		var top := y - height * (0.5 + 0.5 * sin(x * 0.0045 + speed * 40.0) + 0.25 * sin(x * 0.013))
		points.append(Vector2(x + shift, top))
		var n := sin(x * 12.9898 + speed * 9.0) * 43758.5
		n -= floorf(n)
		if trees and n > 0.35:
			var tall := (60.0 + 90.0 * n) * (0.6 + speed)
			for k in 3:
				var w := tall * (0.24 - 0.055 * k)
				var up := top + 8.0 - tall * 0.27 * k
				draw_colored_polygon([Vector2(x + shift - w, up), Vector2(x + shift + w, up), Vector2(x + shift, up - tall * 0.46)], color)
		x += 40.0
	points.append(Vector2(view.end.x + 80.0, view.end.y + 80.0))
	points.append(Vector2(view.position.x - 80.0, view.end.y + 80.0))
	draw_colored_polygon(points, color)


func _ground(view: Rect2) -> void:
	var land := Level.land()
	for x in range(maxi(0, int(view.position.x / T) - 1), mini(land.length(), int(view.end.x / T) + 2)):
		if land[x] == ".":
			continue
		var y := EmberPost.ground_y(x)
		draw_rect(Rect2(x * T - 0.5, y, T + 1.0, view.end.y - y + 40.0), INK)
		for i in 4:   # grass leans away from the fox as it passes
			var gx := x * T + i * 10.0 + 4.0 * sin(x * 7.0 + i * 3.0)
			var away := clampf(1.0 - absf(gx - game.fox.position.x) / 50.0, 0.0, 1.0) * signf(gx - game.fox.position.x) * 9.0
			var tall := 4.0 + 5.0 * absf(sin(x * 3.3 + i * 1.7))
			draw_colored_polygon([Vector2(gx - 3, y + 1), Vector2(gx + 3, y + 1), Vector2(gx + away + 3.0 * sin(game.clock * 1.5 + x), y - tall)], INK)


func _lamp(at: Vector2, lit: bool, k: float) -> void:
	var head := at - Vector2(0, 92.0 * k)
	if lit:
		_light(head, 190.0 * k, Color(WARM, 0.8))
	draw_rect(Rect2(at.x - 3.0 * k, head.y + 12.0 * k, 6.0 * k, at.y - head.y - 12.0 * k), INK)
	draw_rect(Rect2(at.x - 11.0 * k, at.y - 8.0 * k, 22.0 * k, 9.0 * k), INK)
	draw_colored_polygon([head + Vector2(-10, 14) * k, head + Vector2(10, 14) * k, head + Vector2(14, -10) * k, head + Vector2(-14, -10) * k], Color("#ffe9b0") if lit else Color("#3a3048"))
	draw_colored_polygon([head + Vector2(-18, -10) * k, head + Vector2(18, -10) * k, head + Vector2(0, -26) * k], INK)
	for x: float in [-12.0, 0.0, 12.0]:
		draw_line(head + Vector2(x, -10) * k, head + Vector2(x * 0.8, 14) * k, INK, 2.5 * k, true)
