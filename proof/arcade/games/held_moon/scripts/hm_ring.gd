class_name HmRing
extends Node2D
## The one thing on the screen: a ring of twelve parts, the hours of HmClock. `position` is its middle.

const OUT: float = 13.5
const IN: float = 6.5
const RIM := Color("#0a0818")
const OFF := Color("#333a70")
const LIT := Color("#f4662f")
const HOT := Color("#fff3b0")

var clock: HmClock


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var grown := 1.0 if clock.since < 6 and clock.hours > 0 else 0.0
	for y in range(-15, 16):
		for x in range(-15, 16):
			var p := Vector2(x, y)
			var r := p.length()
			if r > OUT + grown:
				continue
			var turn := fposmod(p.angle() + PI * 0.5, TAU) / TAU * HmClock.HOURS
			var part := fposmod(turn, 1.0)
			var gap: bool = minf(part, 1.0 - part) * r * TAU / HmClock.HOURS < 0.55
			var c := RIM
			if r < IN - 2.0:
				c = Color("#fbe6b4") if clock.hours == HmClock.HOURS - 1 and Engine.get_physics_frames() / 6 % 2 == 0 else Color("#eebf7e")
			elif r > IN and r < OUT - 1.0 + grown and not gap:
				var bright := clock.light(int(turn))
				c = OFF if bright == 0 else (HOT if bright == 5 else LIT)
			draw_rect(Rect2(x, y, 1, 1), c)
