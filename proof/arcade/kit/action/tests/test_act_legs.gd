extends TestKit
## Feet on a hill: the shoes of a picture are on the ground wherever they stand, nothing of the picture is lost, and the rules notice nothing.

const HILL: Array = [
	"##############################",
	"#                            #",
	"#                            #",
	"#                            #",
	"#        ,'##',     /##      #",
	"#      ,'######',  /###      #",
	"##############################"]


class Doll extends Node2D:
	var body := Sprite2D.new()

	func _init() -> void:
		var im := Image.create_empty(70, 60, false, Image.FORMAT_RGBA8)
		im.fill(Color.RED)
		body.texture = ImageTexture.create_from_image(im)
		body.region_enabled = true
		body.region_rect = Rect2(4, 5, 60, 50)
		body.centered = false
		add_child(body)

	func show_state(state: Dictionary) -> void:
		body.flip_h = state.facing < 0
		body.offset = Vector2(-60 + 25 if body.flip_h else -25, -50)

	func look_body() -> CanvasItem:
		return body

	func look_points() -> Dictionary:
		var feet: Vector2 = get_parent().position
		return {"feet": feet, "neck": feet + Vector2(2, -40), "foot_r": feet + Vector2(12, 0)}


var who: ActBody
var doll: Doll


func run() -> void:
	var map := ActMap.make(HILL)
	root.add_child(map)
	who = ActBody.new()
	who.size = Vector2i(16, 50)
	root.add_child(who)
	doll = Doll.new()
	who.set_skin(doll)
	_flat()
	_hill(136, 1, "a gentle hill")
	_hill(136, -1, "the same, turned round")
	_hill(328, 1, "a steep one")
	_hill(184, 1, "the edge of the top")
	_edges()
	who.free()
	map.free()


func _at(x: int, facing: int = 1) -> ActLegs:
	who.facing = facing
	who.on_floor = true
	who.place(Vector2(x, ActWorld.floor_at(x, 40)))
	who.on_floor = true
	who.show_picture()
	return doll.body.get_node_or_null(^"legs")


func _flat() -> void:
	check(_at(60) == null and doll.body.self_modulate.a == 1.0, "on the flat the picture is as it was painted")


func _hill(x: int, facing: int, name: String) -> void:
	var legs := _at(x, facing)
	var stood := who.position
	var bad := 0
	var area := 0.0
	for p in legs.pieces():
		area += p[1].get_area()
		for px in range(int(p[0].position.x), int(p[0].end.x)):
			if absi(px) <= 20 and p[1].end.y == 55:              # a piece with the sole in it
				bad += int(int(who.position.y) + p[0].end.y != ActWorld.floor_at(int(who.position.x) + px, int(who.position.y) - 24))
	check(legs.visible and doll.body.self_modulate.a == 0.0 and bad == 0, "%s: every px of the soles is on the ground, %d are not" % [name, bad])
	check(area == 3000.0 and who.position == stood, "all of the picture is drawn once, and he stands where he stood: %d px" % area)
	var left: Rect2 = legs.pieces()[1][1]
	check((left.position.x > 30.0) == (facing < 0), "turned round it is mirrored")
	var at := who.look_points()
	check(at.foot_r.y == ActWorld.floor_at(int(at.foot_r.x), int(who.position.y) - 24) and at.feet == who.position, "who asks where his foot is, for dust, gets the place on the hill")


func _edges() -> void:
	check(_at(60) != null and not doll.body.get_node("legs").visible and doll.body.self_modulate.a == 1.0, "back on the flat the picture is whole again")
	var legs := _at(376)
	check(legs.down(20) == 0, "over the edge of a step no leg grows down")
	who.on_floor = false
	who.show_picture()
	check(not legs.visible, "in the air nothing bends")
	ActLegs.on = false
	check(not _at(136).visible, "and it can be turned off")
	ActLegs.on = true
