class_name FxGhosts
extends Node2D
## After-images: flat pictures of the body where it was, for a dash, a launcher, a signature move. They hang behind the hero and are never put
## where they would lie on him, or on the place where a blow lands.
##   ghosts.leave(hero.look_body(), feet, facing, ramp)      in the steps that shall leave one; ghosts.step() in every step
## A body of sprites needs nothing more. A body drawn by code has a method  look_ghost(on: CanvasItem, colour: Color)  that draws its shape,
## feet at 0,0 and turned as it is now.

const EVERY: int = 3                   # steps between two
const LIFE: int = 12
const APART: float = 0.16              # body heights between two, at least
const SEEN: Array[float] = [0.85, 0.6, 0.35]          # hard steps, no soft fading
const SHADER: Shader = preload("fx_flat.gdshader")

var list: Array[Dictionary] = []       # {at, left, ramp, pictures: [{texture, from, to, turn}]} or {..., item}


func _init() -> void:
	var flat := ShaderMaterial.new()
	flat.shader = SHADER
	material = flat


func leave(body: CanvasItem, who: ActBody, ramp: PackedColorArray) -> void:
	var feet := who.drawn_at()
	if not list.is_empty() and feet.distance_to(list[-1].at) < who.size.y * APART:
		return
	var one := {"at": feet, "left": LIFE, "ramp": ramp, "pictures": [], "item": null}
	if body != null:
		for item: Node in [body] + body.find_children("*", "Sprite2D", true, false):
			var s := item as Sprite2D
			if s != null and s.texture != null and s.is_visible_in_tree():
				var region := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
				one.pictures.append({"texture": s.texture, "from": region, "to": s.get_rect(), "place": s.global_transform, "flip": Vector2(-1.0 if s.flip_h else 1.0, -1.0 if s.flip_v else 1.0)})
	if one.pictures.is_empty() and who.has_method("look_ghost"):
		one.item = _drawn(who, feet)
	if one.item != null or not one.pictures.is_empty():
		list.append(one)


## The shape is drawn once by the hero himself, on a picture of its own; after that it only changes its colour.
func _drawn(who: ActBody, feet: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = feet
	n.use_parent_material = true
	n.draw.connect(func() -> void:
		if is_instance_valid(who):
			who.call("look_ghost", n, Color.WHITE), CONNECT_ONE_SHOT)
	add_child(n)
	return n


## A blow lands here: nothing may lie over it.
func clear_at(place: Vector2, near: float) -> void:
	for g in list:
		if g.at.distance_to(place) < near:
			g.left = 0


func step() -> void:
	for g in list:
		g.left -= 1
		if g.item != null:
			g.item.modulate = _tone(g)
			if g.left <= 0:
				g.item.queue_free()
	list = list.filter(func(g: Dictionary) -> bool: return g.left > 0)
	queue_redraw()


func _tone(g: Dictionary) -> Color:
	var i := clampi((LIFE - g.left) * SEEN.size() / LIFE, 0, SEEN.size() - 1)
	return Color(g.ramp[mini(i, g.ramp.size() - 1)], SEEN[i])


func _draw() -> void:
	for g in list:
		for p: Dictionary in g.pictures:
			draw_set_transform_matrix(p.place * Transform2D(0.0, p.flip, 0.0, Vector2.ZERO))
			var to: Rect2 = p.to
			if p.flip.x < 0.0:
				to.position.x = -to.end.x
			if p.flip.y < 0.0:
				to.position.y = -to.end.y
			draw_texture_rect_region(p.texture, to, p.from, _tone(g))
