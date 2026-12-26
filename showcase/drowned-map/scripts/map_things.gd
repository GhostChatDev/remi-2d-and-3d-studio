class_name MapThings
extends Node2D
## The small painted things of the game in the light of the place: chest, letter box, nets, the boat of Odo, apples. One sheet for all (tools/make_things.py).
##   var things := MapThings.on(place)       things.show_at("chest", at)       things.show_at("apple_0", at, 0.3, 1.0)       each step anew: things.clear() first
## It stands in the corner of the world, so that the lamps of the place know where each thing is.

const HOME: String = "res://game/things/"

static var _book: Dictionary = {}
static var _light: ImageTexture = null

var place: WldPlace
var paint: Texture2D
var _list: Array[Dictionary] = []


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(HOME + "sheet.json"))
	return _book


static func on(place_: WldPlace, z: int = -20) -> MapThings:
	var t := MapThings.new()
	t.place = place_
	t.paint = load(HOME + "sheet.webp")
	if _light == null:                            # one byte for each px is enough for light
		var gray: Image = (load(HOME + "sheet_light.webp") as Image).duplicate()            # plain data, never read back from the graphics chip
		gray.convert(Image.FORMAT_L8)
		_light = ImageTexture.create_from_image(gray)
	var m := place_.material("wld_mesh")
	m.set_shader_parameter("light", _light)
	t.material = m
	t.z_as_relative = false
	t.z_index = z
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	place_.add_child(t)
	return t


func clear() -> void:
	_list.clear()
	queue_redraw()


## turn: from upright, large: times its size, flip: looks to the left, cover: 1 is whole.
func show_at(word: String, at: Vector2, turn: float = 0.0, large: float = 1.0, flip: bool = false, cover: float = 1.0) -> void:
	_list.append({"word": word, "at": at, "turn": turn, "large": large, "flip": flip, "cover": cover})
	queue_redraw()


## Where a lamp of the thing is, for its glow.
static func lamp_of(word: String, at: Vector2, turn: float, large: float) -> Vector2:
	var row: Dictionary = book()[word]
	return at + (Vector2(row.lamp[0] - row.foot[0], row.lamp[1] - row.foot[1]) * large).rotated(turn)


func _draw() -> void:
	var size := Vector2(paint.get_size())
	for one in _list:
		var row: Dictionary = book()[one.word]
		var b := Rect2(row.box[0], row.box[1], row.box[2], row.box[3])
		var foot := Vector2(row.foot[0], row.foot[1])
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var p: Vector2 = (c * b.size - foot) * one.large
			if one.flip:
				p.x = -p.x
			points.append(one.at + p.rotated(one.turn))
			uvs.append((b.position + c * b.size) / size)
		draw_polygon(points, PackedColorArray([Color(0, 0, 0, one.cover)]), uvs, paint)
