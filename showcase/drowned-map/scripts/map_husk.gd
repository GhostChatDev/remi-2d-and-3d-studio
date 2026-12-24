class_name MapHusk
extends Node2D
## What is left of a flitter in the rotor: a short spark of its light and bits of dry husk that turn down to the water.

const LIVES: int = 54
const BITS: int = 11
const TONES: Array[Color] = [Color("#a8483a"), Color("#d98a4a"), Color("#6b2f3c")]

const GLASS: Array[Color] = [Color("#cfeee0"), Color("#ffe6a8"), Color("#8fc9bd")]

var _t: int = 0
var _bits: Array[Dictionary] = []


static func bursts(stage: MapStage, at: Vector2, tones: Array[Color] = TONES) -> void:
	var h := MapHusk.new()
	h.position = at
	h.z_as_relative = false
	h.z_index = 8
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(at)
	var on := signf(stage.remi.vel.x)
	for i in BITS:
		var a := TAU * i / BITS + dice.randf_range(-0.2, 0.2)
		h._bits.append({"at": Vector2.ZERO, "vel": Vector2(cos(a) * dice.randf_range(3.0, 9.0) - on * 2.0, sin(a) * dice.randf_range(3.0, 8.0) - 2.0), "turn": dice.randf() * TAU, "spin": dice.randf_range(-0.3, 0.3), "size": dice.randf_range(7.0, 17.0), "tone": tones[i % 3] * stage.tone_at(at).lerp(Color.WHITE, 0.45)})
	stage.place.add_child(h)


func _physics_process(_delta: float) -> void:
	_t += 1
	if _t > LIVES:
		return queue_free()
	for b in _bits:
		b.vel = b.vel * 0.93 + Vector2(0.10 * sin(_t * 0.2 + b.turn), 0.17)
		b.at += b.vel
		b.turn += b.spin
	queue_redraw()


func _draw() -> void:
	var glow := 1.0 - smoothstep(0.0, 13.0, _t)
	if glow > 0.0:
		for i in 7:
			draw_circle(Vector2.ZERO, 96.0 - i * 13.0, Color(1.0, 0.70, 0.30, 0.075 * glow), true, -1.0, true)
		for i in 8:
			var ray := Vector2.from_angle(TAU * i / 8 + 0.3)
			var far := 22.0 + _t * 8.0
			var long := (34.0 if i % 2 == 0 else 20.0) * glow
			draw_line(ray * far, ray * (far + long), Color(1.0, 0.88, 0.58, 0.95 * glow), 5.0 * glow + 1.0, true)
	var fades := 1.0 - smoothstep(LIVES * 0.55, float(LIVES), _t)
	for b in _bits:
		draw_set_transform(b.at, b.turn, Vector2(1.0, 0.45 + 0.4 * absf(sin(_t * 0.13 + b.size))))
		var s: float = b.size
		draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(-s * 0.2, -s * 0.55), Vector2(s, -s * 0.1), Vector2(s * 0.1, s * 0.5)]), Color(b.tone, fades))
	draw_set_transform(Vector2.ZERO)
