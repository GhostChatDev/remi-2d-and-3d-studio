class_name ActLegs
extends Node2D
## Feet on a hill. The picture of an actor stands on one line, a hill does not: beside slopes the part of the picture below the hip is drawn in columns,
## each as long as the way to the ground under it, the shoes as they are. So a sheet needs no pictures for slopes. Only the picture bends: the rules know
## `position` and nothing else. ActBody does it by itself for every skin that shows a Sprite2D (look_body(), look_over()). ActLegs.on = false: as it was painted.

const HIP: float = 0.56                # of his height: from here down
const SHOE: float = 0.15               # and so high are the shoes
const STANCE: float = 0.4              # to each side his feet are not farther from the middle
const LONGER: float = 0.17             # more a leg does not grow: then all of him stands lower

static var on: bool = true

var _sprite: Sprite2D
var _by: PackedInt32Array = []         # px down for each column, beginning at -_by.size() / 2
var _lower: int = 0
var _tall: int = 0


## Once a step, after his skin has shown its picture.
static func stand(who: ActBody) -> void:
	var by := grounds(who) if on and who.on_floor else PackedInt32Array()
	for item: CanvasItem in [who.look_body(), who.look_over()]:
		var s := item as Sprite2D
		if s == null:
			continue
		var legs := s.get_node_or_null(^"legs") as ActLegs
		if by.is_empty():
			if legs != null and legs.visible:
				legs.visible = false
				s.self_modulate.a = 1.0
			continue
		if legs == null:
			legs = ActLegs.new()
			legs.name = "legs"
			legs.use_parent_material = true
			legs._sprite = s
			s.add_child(legs)
		legs.visible = true
		s.self_modulate.a = 0.0
		legs._by = by
		legs._tall = who.size.y
		legs._lower = maxi(Array(by).max() - int(who.size.y * LONGER), 0)
		legs.queue_redraw()


## Where hand, tip, neck ... are in the picture as it is drawn now: for ActBody.look_points().
static func moved(who: ActBody, points: Dictionary) -> Dictionary:
	var s := who.look_body() as Sprite2D
	var legs := s.get_node_or_null(^"legs") as ActLegs if s != null else null
	if legs == null or not legs.visible:
		return points
	var out := points.duplicate()
	for id: String in points:
		if id != "feet":
			out[id].y += legs.down(roundi(points[id].x - points.feet.x)) if id.begins_with("foot") else legs._lower
	return out


## How many px lower than under his middle the ground is, for each column from -n to n; nothing if it is flat. A step or an edge is no hill.
static func grounds(who: ActBody) -> PackedInt32Array:
	var wide := int(who.size.y * STANCE)
	var at := Vector2i(who.position)
	var out := PackedInt32Array()
	if not ActWorld.has_slope(Rect2i(at - Vector2i(wide, wide), Vector2i(wide * 2 + 1, wide * 2))):
		return out
	out.resize(wide * 2 + 1)
	var flat := true
	for side: int in [-1, 1]:
		var last := 0
		for i in range(1, wide + 1):
			var by := ActWorld.floor_at(at.x + i * side, at.y + last - 3) - at.y
			last = by if absi(by - last) <= 2 else last
			out[wide + i * side] = last
			flat = flat and last == 0
	return PackedInt32Array() if flat else out


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		for p in pieces():
			draw_texture_rect_region(_sprite.texture, Rect2(p[0].position, Vector2(-p[0].size.x if _sprite.flip_h else p[0].size.x, p[0].size.y)), p[1])


## His picture, cut up: [Rect2 where it is drawn, Rect2 of the texture] each.
func pieces() -> Array[Array]:
	var out: Array[Array] = []
	var all := _sprite.get_rect()
	var hip := -roundi(_tall * HIP)
	var shoe := -roundi(_tall * SHOE)
	_piece(out, all, all.position.x, all.end.x, all.position.y, hip, all.position.y + _lower, hip + _lower)
	var from := int(all.position.x)
	while from < int(all.end.x):
		var by := down(from)
		var to := from + 1
		while to < int(all.end.x) and down(to) == by:
			to += 1
		_piece(out, all, from, to, hip, shoe, hip + _lower, shoe + by)
		_piece(out, all, from, to, shoe, all.end.y, shoe + by, all.end.y + by)
		from = to
	return out


## px a column of the picture is lower. What is farther out than his feet, a cloak or a blade, comes back to the line it was painted on.
func down(x: int) -> int:
	var n := _by.size() / 2
	if absi(x) <= n:
		return _by[x + n]
	return roundi(lerpf(_by[0 if x < 0 else n * 2], _lower, clampf((absi(x) - n) / float(n), 0.0, 1.0)))


## x and y as painted, drawn from `top` to `foot`.
func _piece(out: Array[Array], all: Rect2, x0: float, x1: float, y0: float, y1: float, top: float, foot: float) -> void:
	y0 = maxf(y0, all.position.y)
	y1 = minf(y1, all.end.y)
	if y1 <= y0 or foot <= top:
		return
	var from := _sprite.region_rect.position if _sprite.region_enabled else Vector2.ZERO
	var left := all.end.x - x1 if _sprite.flip_h else x0 - all.position.x
	out.append([Rect2(x0, top, x1 - x0, foot - top), Rect2(from + Vector2(left, y0 - all.position.y), Vector2(x1 - x0, y1 - y0))])
