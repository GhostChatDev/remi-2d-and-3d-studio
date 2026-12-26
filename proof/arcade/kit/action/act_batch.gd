class_name ActBatch
extends RefCounted
## Many small painted shapes of one node in a single packet for the graphics card. draw_colored_polygon(), draw_line() and draw_circle() send one packet each:
## a cloud of dust was a hundred of them in every picture, and a phone stumbles over that.
##   _pack.poly(points, colour)   _pack.line(a, b, colour, wide)   _pack.lines(points, colour, wide)   _pack.round(at, r, colour)
##   _pack.flush(self)                                             at the end of _draw(); what came first lies lowest, as always

var lies: Transform2D = Transform2D.IDENTITY          # all points go through it, as with draw_set_transform()
var _points: PackedVector2Array = []
var _colours: PackedColorArray = []
var _index: PackedInt32Array = []


## A shape that can be seen whole from one place in it: its middle, or `eye`.
func poly(points: PackedVector2Array, colour: Color, eye: Vector2 = Vector2.INF) -> void:
	var n := points.size()
	if n < 3 or colour.a <= 0.0:
		return
	var first := _points.size()
	_points.append_array(lies * points if lies != Transform2D.IDENTITY else points)
	if n <= 4:                                    # 1 and 3 are the corners at its sides: a leaf that bends is cut there
		for k: int in ([0, 1, 2] if n == 3 else [1, 2, 3, 1, 3, 0]):
			_index.append(first + k)
	else:
		if eye == Vector2.INF:
			eye = Vector2.ZERO
			for p in points:
				eye += p
			eye /= n
		_points.append(lies * eye)
		for k in n:
			_index.append(first + n)
			_index.append(first + k)
			_index.append(first + (k + 1) % n)
	var last := _colours.size()
	_colours.resize(_points.size())
	for k in range(last, _points.size()):
		_colours[k] = colour


## The same with a colour at each corner: paint that runs from light to dark. With more than four corners `middle` is the colour at the eye.
func shade(points: PackedVector2Array, colours: PackedColorArray, middle: Color = Color.WHITE, eye: Vector2 = Vector2.INF) -> void:
	var n := points.size()
	if n < 3 or colours.size() != n:
		return
	var last := _colours.size()
	poly(points, middle, eye)
	if _colours.size() < last + n:                # nothing to see: poly() left it out
		return
	for k in n:
		_colours[last + k] = colours[k]


func line(a: Vector2, b: Vector2, colour: Color, wide: float) -> void:
	var side := (b - a).orthogonal().normalized() * wide * 0.5
	poly(PackedVector2Array([a - side, a + side, b + side, b - side]), colour)


func lines(points: PackedVector2Array, colour: Color, wide: float) -> void:
	for i in points.size() - 1:
		line(points[i], points[i + 1], colour, wide)


func round(at: Vector2, r: float, colour: Color) -> void:
	var edge := PackedVector2Array()
	for i in 10:
		edge.append(at + Vector2.from_angle(TAU * i / 10.0) * r)
	poly(edge, colour, at)


func count() -> int:
	return _index.size() / 3


func flush(on: CanvasItem) -> void:
	lies = Transform2D.IDENTITY
	if _index.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _index, _points, _colours)
	_points = PackedVector2Array()
	_colours = PackedColorArray()
	_index = PackedInt32Array()
