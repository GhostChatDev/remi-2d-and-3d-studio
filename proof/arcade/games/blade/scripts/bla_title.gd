class_name BlaTitle
extends Node2D
## The picture behind the title: she stands on a cliff under the black sun, the scarf in the wind. dawn() is the same place in the morning.

const LINES: Array[String] = [
	"....................", "....................", "....................", "....................", "....................", "....................", "....................",
	"....................", "...............P....", "..............######", ".............#######", "............########"]

var hero: BlaHero
var place: BlaPlace
var map: ActMap
var morning: bool = false
var steps: int = 0


static func dawn() -> BlaTitle:
	var t := BlaTitle.new()
	t.morning = true
	return t


func _ready() -> void:
	ActStep.reset()
	place = BlaPlace.build("spires" if morning else "dusk")
	place.layers = 3
	add_child(place)
	map = ActMap.make(LINES)
	var look := "spires" if morning else "dusk"
	map.painter = func(c: Node2D, m: ActMap, cell: Vector2i, _kind: int, at: Vector2) -> bool:
		var solid := func(x: int, y: int) -> bool: return x < 0 or x >= m.cols or y >= m.rows or m.kind(x, y) == ActMap.SOLID
		c.draw_texture_rect_region(BlaTiles.texture(look), Rect2(at, Vector2(16, 16)), Rect2(SprPaint.coords(SprPaint.mask(solid, cell.x, cell.y)) * 16, Vector2(16, 16)))
		return true
	add_child(map)
	hero = BlaHero.new()
	hero.control = func() -> int: return 0
	hero.facing = 1
	var fx := BlaFx.new()
	hero.fx = fx
	add_child(hero)
	add_child(fx)
	add_child(ActJuice.new())
	hero.place(Vector2(252, 144))
	hero.breeze = -0.55


func _physics_process(_delta: float) -> void:
	steps += 1
	hero.breeze = -0.55 - 0.3 * sin(steps * 0.021)
	place.follow(Vector2(steps * (0.0 if ActJuice.calm else 0.25), 0), 180.0)
	place.position = Vector2.ZERO
	if steps % 9 == 0:          # embers go up
		ActJuice.current.sparks.append({"at": Vector2(fmod(steps * 37.0, 320.0), 182), "v": Vector2(0.3, -0.7), "left": 200, "all": 200, "colour": Color("#ffb850"), "size": 1 + steps % 2, "fall": 0.0})
