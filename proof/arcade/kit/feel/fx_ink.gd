class_name FxInk
extends RefCounted
## Collects flat shapes and hands them to the picture in one go, in the order they came: fast, and hard pixels in a small picture.
##   var ink := FxInk.new(); ink.quad(a, b, c, d, colour); ink.band(left, right, colour); ink.flush(self)      in _draw

var points: PackedVector2Array = []
var colours: PackedColorArray = []
var places: PackedInt32Array = []


func tri(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	var n := points.size()
	points.append_array([a, b, c])
	colours.append_array([colour, colour, colour])
	places.append_array([n, n + 1, n + 2])


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, colour: Color) -> void:
	tri(a, b, c, colour)
	tri(a, c, d, colour)


## A square of whole pixels.
func dot(at: Vector2, size: int, colour: Color) -> void:
	var a := at.floor()
	quad(a, a + Vector2(size, 0), a + Vector2(size, size), a + Vector2(0, size), colour)


## Any shape that is not hollow anywhere, seen from its first point.
func fan(shape: PackedVector2Array, colour: Color) -> void:
	for i in range(1, shape.size() - 1):
		tri(shape[0], shape[i], shape[i + 1], colour)


## The strip between two lines with the same number of points.
func band(a: PackedVector2Array, b: PackedVector2Array, colour: Color) -> void:
	for i in a.size() - 1:
		quad(a[i], a[i + 1], b[i + 1], b[i], colour)


## What is in it so far gets a dark line of one pixel around it, as one shape: first only the line is drawn, then the shape goes over it.
func line_around(on: CanvasItem, colour: Color) -> void:
	if places.is_empty():
		return
	var dark := PackedColorArray()
	dark.resize(colours.size())
	dark.fill(colour)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), places, Transform2D(0.0, d) * points, dark)


func flush(on: CanvasItem) -> void:
	if not places.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), places, points, colours)
	points = []
	colours = []
	places = []


## A soft line through `p`, `n` places between two points.
static func smooth(p: PackedVector2Array, n: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var before := p[i - 1] if i > 0 else p[0] * 2.0 - p[1]
		var after := p[i + 2] if i + 2 < p.size() else p[i + 1] * 2.0 - p[i]
		for k in n:
			out.append(p[i].cubic_interpolate(p[i + 1], before, after, float(k) / n))
	out.append(p[-1])
	return out
