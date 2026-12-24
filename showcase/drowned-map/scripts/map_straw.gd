class_name MapStraw
extends Node2D
## The straw man in the mown field: he stands there to be hit. He swings back, loses straw, and at the fourth stroke in a row his hat goes up into the air and comes down again on his head.
##   MapStraw.stands(game, 1040)            straw.struck.connect(func(in_a_row): ...)

signal struck(in_a_row: int)

const BOX: Vector2 = Vector2(200, 330)
const APART: int = 6                     # steps: one stroke counts once
const IN_ROW: int = 60
const HAT: int = 74                      # steps the hat is away
const BITS: int = 60
const KEEPS: float = 125.0             # px between them while he strikes

var game: MapGame
var things: MapThings
var row: int = 0                         # strokes in a row
var all: int = 0
var lean: float = 0.0
var _speed: float = 0.0
var _since: int = 999
var _hat: int = 0
var _bits: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()


static func stands(g: MapGame, x: float) -> MapStraw:
	var s := MapStraw.new()
	s.game = g
	s.position = g.stage.floor_at(x) + Vector2(0, 6)
	s._dice.seed = 3
	s.things = MapThings.on(g.stage.place, -21)
	s.z_as_relative = false
	s.z_index = 3
	g.view.world.add_child(s)
	g.stage.place.ground.struck.connect(s._hit)
	return s


func _hit(r: Rect2i) -> void:
	if _since < APART or not Rect2(position + Vector2(-BOX.x * 0.5, -BOX.y), BOX).intersects(Rect2(r)):
		return
	row = row + 1 if _since < IN_ROW else 1
	_since = 0
	all += 1
	var way := signf(position.x - game.stage.remi.position.x)
	way = way if way != 0.0 else 1.0
	var much := 1.0 if row % 4 != 0 else 2.1
	_speed += way * 0.062 * much
	var at := Vector2(clampf(game.stage.remi.position.x + way * 130.0, position.x - 60.0, position.x + 60.0), position.y - _dice.randf_range(120.0, 220.0))
	game.stage.feel.scratch(at, 2 if row % 4 != 0 else 4, Vector2(way, -0.2))
	MapSounds.play("straw", at, 0.10)
	ActJuice.shake(0.10 * much)
	for i in roundi(7 * much):
		if _bits.size() < BITS:
			_bits.append({"at": at - position, "vel": Vector2(way * _dice.randf_range(1.0, 7.0) * much, _dice.randf_range(-7.0, -1.0) * much), "turn": _dice.randf() * TAU, "spin": _dice.randf_range(-0.25, 0.25), "long": _dice.randf_range(12.0, 30.0), "t": 0})
	if row % 4 == 0 and _hat == 0:
		_hat = 1
		MapSounds.play("boing", at)
	struck.emit(row)


## His strokes carry him forward; here somebody stands in the way.
func _holds_him() -> void:
	var remi := game.stage.remi
	var far := remi.position.x - position.x
	if remi.st == "attack" and remi.on_floor and absf(far) < KEEPS and float(remi.facing) * far < 0.0:
		remi.pushed(Vector2i(roundi(signf(far) * minf(KEEPS - absf(far), 14.0)), 0))


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_holds_him()
	_since += 1
	_speed += -lean * 0.055
	_speed *= 0.935
	lean = clampf(lean + _speed, -0.5, 0.5)
	if _hat > 0:
		_hat += 1
		if _hat > HAT:
			_hat = 0
			_speed += 0.02
			MapSounds.play("straw", position, 0.2)
	for b in _bits:
		b.t += 1
		b.vel = Vector2(b.vel.x * 0.96, b.vel.y + 0.20)
		b.at += b.vel
		b.turn += b.spin
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < 60 and b.at.y < 6.0)
	things.clear()
	var body := "straw" if _hat == 0 else "straw_bare"
	things.show_at(body, position, lean)
	if _hat > 0:
		var u := float(_hat) / HAT
		things.show_at("straw_hat", position + Vector2(-4.0, -318.0 - 330.0 * 4.0 * u * (1.0 - u)).rotated(lean), lean + TAU * 2.0 * smoothstep(0.0, 1.0, u))
	queue_redraw()


func _draw() -> void:
	var tone := game.stage.tone_at(position + Vector2(0, -150)).lerp(Color.WHITE, 0.15) * Color("#e2c67e")
	for b in _bits:
		var a := clampf((60.0 - b.t) / 18.0, 0.0, 1.0)
		var along: Vector2 = Vector2.from_angle(b.turn) * b.long * 0.5
		draw_line(b.at - along, b.at + along, Color(tone, a), 3.4, true)
