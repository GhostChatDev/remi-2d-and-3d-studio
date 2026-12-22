class_name StrShots
extends Node2D
## What flies between the fighters, and the little lamp of a fighter whose lantern burns.

var game: StrMatch


func _draw() -> void:
	for b in game.sim.fighters:
		if b.glow > 0 and (b.glow > 120 or b.glow / 6 % 2 == 0):
			var side := -1.0 if b.looks_right else 1.0
			var at := game.screen(b.x, b.y + 1500) + Vector2(side * 26, roundf(sin(game.steps * 0.09) * 3.0))
			for k in 4:
				draw_circle(at, 26.0 - k * 6.0, Color(1.0, 0.72, 0.3, 0.07))
			StrUi.lamp(self, at, 1.0)
	for s in game.sim.shots:
		var at := game.screen(s.x, s.y)
		var right := 1.0 if s.speed > 0 else -1.0
		if game.ids[s.who] == "vesna":
			_bubble(at, right, s)
		else:
			_kite(at, right, s)


func _kite(p: Vector2, side: float, s: FightShot) -> void:
	var now := game.steps
	var bob := roundf(sin(now * 0.35) * 2.0)
	p.y += bob
	for k in 4:
		draw_circle(p, 24.0 - k * 5.0, Color(0.45, 0.8, 1.0, 0.09))
	for i in range(1, 13):                                 # the tail: a wave with bows
		var q := p + Vector2(-side * (8 + i * 4), roundf(sin(now * 0.4 - i * 0.7) * (1.0 + i * 0.35)))
		draw_rect(Rect2(q, Vector2(4, 1)), Color("#fff2d0"))
		if i % 3 == 0:
			draw_rect(Rect2(q + Vector2(0, -3), Vector2(3, 7)), Color("#ff5a4a") if i % 2 else Color("#ffcf4a"))
	var tip := p + Vector2(side * 17, 0)
	var top := p + Vector2(-side * 1, -12)
	var low := p + Vector2(-side * 1, 12)
	var tail := p + Vector2(-side * 10, 0)
	draw_colored_polygon([tip + Vector2(side * 2, 0), top + Vector2(0, -2), tail + Vector2(-side * 2, 0), low + Vector2(0, 2)], Color("#14204a"))
	draw_colored_polygon([tip, top, tail], Color("#ffffff"))
	draw_colored_polygon([tip, low, tail], Color("#58b4f0"))
	draw_colored_polygon([tip, top, p + Vector2(side * 2, 0)], Color("#ff6a52"))
	draw_line(tip, tail, Color("#14204a"), 1.0)
	for i in 3:                                            # wind
		var far := fmod(now * 3.0 + i * 17.0, 46.0)
		draw_rect(Rect2(p + Vector2(-side * far + (0.0 if side < 0 else -10.0), -15 + i * 14), Vector2(10, 1)), Color(0.8, 0.95, 1.0, 0.7 * (1.0 - far / 46.0)))
	if s.life < 8:
		draw_circle(p, 14, Color(1, 1, 1, 0.3))


func _bubble(p: Vector2, side: float, _s: FightShot) -> void:
	var now := game.steps
	var r := 13.0 + sin(now * 0.3)
	for k in 5:
		draw_circle(p, 32.0 - k * 5.0, Color(1.0, 0.5, 0.15, 0.09))
	for i in 6:                                            # drops of glowing glass behind it
		var t := fmod(now * 0.045 + i / 6.0, 1.0)
		draw_rect(Rect2((p + Vector2(-side * (12 + t * 34), sin(i * 2.3) * 7 + t * t * 12)).floor(), Vector2(3, 3) if t < 0.4 else Vector2(2, 2)), Color("#fff0a8") if t < 0.4 else Color("#ff7a2c"))
	draw_circle(p, r + 1, Color("#6a1a24"))
	draw_circle(p, r, Color("#e4502a"))
	draw_circle(p + Vector2(side, 1), r - 3, Color("#ff9c3a"))
	draw_circle(p + Vector2(side * 2, 2), r - 6, Color("#ffd870"))
	draw_circle(p + Vector2(side * 3, 2), r - 9, Color("#fffbe0"))
	draw_arc(p, r - 2, PI * 1.05, PI * 1.55, 8, Color("#ffffff"), 2.0)
	draw_rect(Rect2(p + Vector2(4, -7), Vector2(2, 2)), Color("#ffffff"))
