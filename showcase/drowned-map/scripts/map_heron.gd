class_name MapHeron
extends Node2D
## Ardith, who drew the Great Map: a heron as neat as a folded sheet, with ink on the tips of her wings and shears at her side. Flat facets like MapPaper; she stands, breathes, looks at him.

const HIGH: float = 330.0
const WHITE: Color = Color("#eef1f4")
const GREY: Color = Color("#8fa3b5")
const DARK: Color = Color("#2b2a36")
const GOLD: Color = Color("#d9a441")

var game: MapGame
var _t: int = 0
var _way: float = -1.0
var _pack := ActBatch.new()


static func at(g: MapGame, where: Vector2) -> MapHeron:
	var h := MapHeron.new()
	h.game = g
	h.position = where
	h.z_index = -2
	g.view.world.add_child(h)
	return h


func _physics_process(_delta: float) -> void:
	_t += 1
	if game == null:
		return
	var far := game.stage.remi.position.x - position.x if game.stage != null else -1.0
	if absf(far) > 50.0:
		_way = move_toward(_way, signf(far), 0.12)
	queue_redraw()


func _lit(c: Color) -> Color:
	return game.stage.remi.skill._light(c) if game != null else c


func _p(x: float, y: float) -> Vector2:
	return Vector2(x * _way, -y) * HIGH


func _facet(points: Array, colour: Color, light: float) -> void:
	var c := _lit(colour.lerp(Color("#3b4766"), (1.0 - light) * 0.62))
	var own := PackedVector2Array(points)
	_pack.poly(own, c)
	for i in own.size():
		_pack.line(own[i], own[(i + 1) % own.size()], _lit(Color("#4a5566", 0.8)), 2.2)


func _draw() -> void:
	var b := 0.006 * sin(_t * 0.05)
	var nod := 0.010 * sin(_t * 0.031)
	var body := [_p(0.10, 0.60 + b), _p(-0.12, 0.62 + b), _p(-0.40, 0.42), _p(-0.10, 0.36), _p(0.08, 0.44)]
	for leg: Array in [[-0.10, 0.5], [0.00, 0.9]]:
		_pack.line(_p(leg[0], 0.40), _p(float(leg[0]) - 0.03, 0.20), _lit(DARK.lerp(GREY, float(leg[1]) * 0.6)), 7.0)
		_pack.line(_p(float(leg[0]) - 0.03, 0.20), _p(leg[0], 0.0), _lit(DARK.lerp(GREY, float(leg[1]) * 0.6)), 6.0)
		_pack.line(_p(leg[0], 0.005), _p(float(leg[0]) + 0.07, 0.0), _lit(DARK), 5.0)
	_facet([_p(-0.40, 0.42), _p(-0.52, 0.30), _p(-0.18, 0.38)], DARK, 0.9)
	_facet([body[0], body[1], body[4]], WHITE, 1.0)
	_facet([body[1], body[2], body[3], body[4]], WHITE, 0.72)
	_facet([_p(-0.02, 0.58 + b), _p(-0.30, 0.46), _p(-0.46, 0.33), _p(-0.08, 0.42)], GREY, 0.95)          # her wing, with ink at its tips
	_facet([_p(-0.30, 0.46), _p(-0.50, 0.36), _p(-0.46, 0.31)], DARK, 1.0)
	var bend := _p(0.02, 0.76 + b)
	var top := _p(0.13, 0.90 + nod)
	_facet([body[0], body[4], _p(-0.02, 0.74 + b), bend], WHITE, 0.86)
	_facet([bend, _p(-0.03, 0.78 + b), _p(0.09, 0.93 + nod), top], WHITE, 0.98)
	_facet([_p(0.09, 0.93 + nod), _p(0.20, 0.95 + nod), _p(0.22, 0.89 + nod), top], WHITE, 1.0)
	_facet([_p(0.20, 0.95 + nod), _p(0.44, 0.88 + nod), _p(0.22, 0.89 + nod)], GOLD, 0.95)
	_facet([_p(0.18, 0.955 + nod), _p(-0.10, 1.00 + nod), _p(0.09, 0.925 + nod)], DARK, 1.0)
	_pack.round(_p(0.175, 0.925 + nod), 5.0, DARK)
	_pack.round(_p(0.178, 0.928 + nod), 1.8, WHITE)
	for s: float in [-1.0, 1.0]:                               # the shears, shut
		_pack.line(_p(0.03 + 0.012 * s, 0.46), _p(0.05 - 0.004 * s, 0.24), _lit(Color("#aeb9c6")), 6.0)
		_pack.round(_p(0.03 + 0.022 * s, 0.485), 8.0, _lit(GOLD))
	_pack.flush(self)
