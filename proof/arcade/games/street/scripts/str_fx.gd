class_name StrFx
extends Node2D
## Short-lived pictures of a fight: sparks by strength, block flashes, dust, rings, lines, floating words. Places are
## in the world (px, before the camera); three nodes draw them: behind the fighters, before them, and as light.

enum { BEHIND, FRONT, LIGHT }
const LOOKS: Dictionary = {          # core, middle, edge
	"hit": [Color("#ffffff"), Color("#ffe27a"), Color("#ff7a2c")], "heavy": [Color("#ffffff"), Color("#ffd04a"), Color("#f0383c")],
	"block": [Color("#ffffff"), Color("#9ae0ff"), Color("#3a7af0")], "counter": [Color("#ffffff"), Color("#ff9ad0"), Color("#d83a9a")],
	"clash": [Color("#ffffff"), Color("#c8ffd8"), Color("#3ac48a")]}

var layer: int = FRONT
var bits: Array[Dictionary] = []
var cam := Vector2.ZERO
var _rng := RandomNumberGenerator.new()          # only for the picture


static func make(which: int) -> StrFx:
	var fx := StrFx.new()
	fx.layer = which
	fx._rng.seed = 5 + which
	if which == LIGHT:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = add
	return fx


func add(kind: String, at: Vector2, life: int, more: Dictionary = {}) -> void:
	var b := {"kind": kind, "at": at, "v": Vector2.ZERO, "g": 0.0, "t": 0, "life": life, "size": 8.0, "look": "hit", "turn": 0.0, "color": Color.WHITE}
	b.merge(more, true)
	bits.append(b)
	if bits.size() > 160:
		bits.pop_front()


func step(camera: Vector2) -> void:
	cam = camera
	for b in bits:
		b.t += 1
		b.v.y += b.g
		b.at += b.v
	bits = bits.filter(func(b: Dictionary) -> bool: return b.t < b.life)
	queue_redraw()


func one(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


func _draw() -> void:
	if layer == BEHIND and get_parent() is StrMatch:
		(get_parent() as StrMatch).draw_under(self, cam)
	for b in bits:
		var p: Vector2 = (b.at + cam).floor()
		var k: float = b.t / float(b.life)
		match b.kind:
			"star": _star(p, b, k)
			"ring":
				draw_arc(p, lerpf(3.0, b.size, 1.0 - pow(1.0 - k, 2.0)), 0, TAU, 20, Color(b.color, 0.8 * (1.0 - k)), maxf(1.0, roundf(3.0 * (1.0 - k))))
			"guard": _guard(p, b, k)
			"bit":
				var long: Vector2 = b.v * 1.6 * (1.0 - k)
				draw_line(p, p - long, LOOKS[b.look][1 if k < 0.5 else 2], 2.0 if b.size > 2.0 and k < 0.5 else 1.0)
			"puff":
				var r := roundf(b.size * (0.45 + 0.75 * sqrt(k)))
				var c: Color = b.color
				if k < 0.65 or int(b.t) % 2 == 0:
					draw_circle(p, r, Color(c.darkened(0.18), 0.85 * (1.0 - k)))
					draw_circle(p + Vector2(-1, -1), maxf(1.0, r - 2.0), Color(c, 0.9 * (1.0 - k)))
			"glow":
				for i in 3:
					draw_circle(p, roundf(b.size * (1.0 - i * 0.27)), Color(b.color, 0.16 * (1.0 - k)))
			"word":
				var y := -minf(b.t, 8.0) * 1.5
				SprFont.draw(self, b.text, p + Vector2(0, y), b.color if b.t > 5 or b.t % 2 == 0 else Color.WHITE, {"align": 0.5, "outline": StrUi.INK})
			"leaf":
				var sway := sin(b.t * 0.15 + b.turn) * 5.0
				draw_rect(Rect2(p + Vector2(sway, 0), Vector2(3, 1) if int(b.t / 5.0) % 2 else Vector2(2, 2)), b.color)


## A spiky star that jumps to its full size at once, turns to a hollow shape and is gone: three drawings, like by hand.
func _star(p: Vector2, b: Dictionary, k: float) -> void:
	var colors: Array = LOOKS[b.look]
	var size: float = b.size * (0.75 if b.t <= 1 else 1.0 + 0.25 * k)
	var spikes := 6 + int(b.size / 7.0)
	for ring in 3:
		if k > 0.4 and ring == 0 or k > 0.7 and ring == 1:
			continue
		var points := PackedVector2Array()
		for i in spikes * 2:
			var a: float = b.turn + TAU * i / (spikes * 2.0)
			var out := (1.0 if i % 4 == 0 else 0.68) if i % 2 == 0 else lerpf(0.50, 0.16, k)
			points.append(p + Vector2(cos(a), sin(a)) * maxf(1.5, size * out * [1.0, 0.76, 0.52][ring] * (1.0 - 0.35 * k * ring)))
		draw_colored_polygon(points, colors[2 - ring])


## Two curved plates before the guarding arm and a cross of light.
func _guard(p: Vector2, b: Dictionary, k: float) -> void:
	var colors: Array = LOOKS.block
	var side: float = b.turn
	var grow: float = b.size * (0.6 + 0.6 * k)
	var middle := p - Vector2(side * grow * 0.7, 0)
	for ring in 3 if k < 0.5 else 1:
		draw_arc(middle, grow - ring * 2.0, -1.05 if side > 0 else PI - 1.05, 1.05 if side > 0 else PI + 1.05, 12, colors[2 - ring], maxf(1.0, 4.0 * (1.0 - k)))
	if k < 0.6:
		var arm := roundf(b.size * 0.9 * (1.0 - k))
		draw_rect(Rect2(p - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), colors[1])
		draw_rect(Rect2(p - Vector2(0, arm), Vector2(1, arm * 2 + 1)), colors[1])
		draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), colors[0])
