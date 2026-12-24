class_name BlaScarf
extends RefCounted
## Her long scarf: a rope of points that hangs from the neck, is dragged by speed and waves a little when she stands. Only a picture.

const POINTS: int = 10
const LINK: float = 3.6              # px between two points
const EMBER: Color = Color("#ff8a3c")

var rope: PackedVector2Array = []
var _old: PackedVector2Array = []


func _init() -> void:
	rope.resize(POINTS)
	_old.resize(POINTS)


## At once behind her, without swinging there.
func hang(neck: Vector2, facing: int) -> void:
	for i in POINTS:
		rope[i] = neck + Vector2(-facing * i * LINK, 0)
		_old[i] = rope[i]


## `floor_y` is the ground it may lie on, INF in the air.
func step(neck: Vector2, facing: int, time: int, wind: float, lift: float, floor_y: float) -> void:
	rope[0] = neck
	for i in range(1, POINTS):
		var now := rope[i]
		var flow := Vector2(-facing * (0.42 + 0.1 * sin(time * 0.13 + i * 0.7)) + wind, 0.13 + 0.22 * sin(time * 0.16 - i * 0.75) - lift * 0.12)
		rope[i] += (now - _old[i]) * 0.8 + flow
		_old[i] = now
	for pass_ in 3:                      # three times is enough to keep its length
		for i in range(1, POINTS):
			var d := rope[i] - rope[i - 1]
			var long := maxf(d.length(), 0.01)
			var fix := d * ((long - LINK) / long)
			if i == 1:
				rope[i] -= fix
			else:
				rope[i] -= fix * 0.5
				rope[i - 1] += fix * 0.5
		rope[0] = neck
	for i in range(1, POINTS):
		rope[i].y = minf(rope[i].y, floor_y - 1.0)


func draw(c: CanvasItem, from: Vector2, hot: bool) -> void:
	var base := Color("#ffd86a") if hot else EMBER
	for pass_ in 2:                      # dark rim first
		for i in range(POINTS - 1, 0, -1):
			var wide := 4.0 if i < 4 else (3.0 if i < 8 else 2.0)
			var a := (rope[i - 1] - from).round()
			var b := (rope[i] - from).round()
			if pass_ == 0:
				c.draw_line(a, b, Color("#5a1c24"), wide + 2.0)
			else:
				c.draw_line(a, b, base if i % 4 != 3 else base.darkened(0.18), wide)
