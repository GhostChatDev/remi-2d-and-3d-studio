class_name MapMarks
extends Node2D
## Who has something to say wears a small slip of paper over the head, with a pencil mark on it: three points for a talk, ! for a job, a tick for something to hand over.
##   MapMarks.over(game)          it hides the marks of kit tale and draws these instead

const SEEN: float = 1100.0               # px from him
const HIGH: Dictionary = {"person": 292.0, "post": 318.0, "dorrit": 262.0, "note": 250.0, "frost": 262.0, "mote": 372.0}       # px over the foot
const LEAD := Color("#2b2a30")
const HEART := Color("#c4541a")

var game: MapGame
var _t: int = 0
var _paper: Texture2D = load("res://game/ui/key.webp")


static func over(g: MapGame) -> MapMarks:
	var m := MapMarks.new()
	m.game = g
	m.z_as_relative = false
	m.z_index = 6
	return m


func _physics_process(_delta: float) -> void:
	_t += 1
	if game.room != null:
		for t in game.room.things:                     # also while somebody speaks and new ones come
			t.self_modulate.a = 0.0
	if _t % 2 == 0:
		queue_redraw()


func _draw() -> void:
	if game.room == null or game.is_quiet() or game.is_fighting():
		return
	for t in game.room.things:
		var far := absf(t.position.x - game.stage.remi.position.x)
		if t.sign == "" or far > SEEN or t.position.x < -1000.0:
			continue
		var high: float = HIGH.get(t.what, HIGH.get(t.kind, 170.0))
		_mark(t.position + Vector2(0, -high), t.sign, clampf((SEEN - far) / 200.0, 0.0, 1.0), t.near, float(t.id.hash() % 60))


func _mark(at: Vector2, sign: String, a: float, near: bool, own: float) -> void:
	var sway := 0.0 if ActJuice.calm else sin(_t * 0.045 + own)
	draw_set_transform(at + Vector2(0, 4.0 * sway), 0.05 * sway, Vector2.ONE * (1.12 if near else 1.0))
	draw_texture_rect(_paper, Rect2(-30, -30, 60, 60), false, Color(1, 1, 1, a))
	if sign == "done":
		for way: Array in [[Vector2(-13, 1), Vector2(-4, 11)], [Vector2(-4, 11), Vector2(14, -13)]]:
			draw_line(way[0], way[1], Color(HEART, a), 6.0, true)
	elif sign == "job":
		draw_line(Vector2(1, -15), Vector2(0, 5), Color(HEART, a), 7.0, true)
		draw_circle(Vector2(0, 14), 4.5, Color(HEART, a))
	else:
		for i in 3:
			draw_circle(Vector2(-12 + i * 12, 1.0 + 3.0 * maxf(sin(_t * 0.12 - i * 0.9), 0.0)), 4.2, Color(LEAD, a))
	draw_set_transform(Vector2.ZERO)
