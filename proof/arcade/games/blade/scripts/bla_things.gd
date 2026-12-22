class_name BlaThings
extends RefCounted
## The things of the stages that move or change: presses, belts, bridges of light, gates.


## A block on a rod: waits, trembles, falls, rests, goes up again. Who is under it is squashed (the hero loses health and starts at her last safe place).
class Press extends ActSolid:
	const WAIT: int = 62
	const TREMBLE: int = 26
	const REST: int = 24
	const FALL: int = 9              # px a step
	const RISE: int = 2
	var state: String = "wait"
	var t: int = 0
	var top: int = 0
	var stage: String = "foundry"

	func _init() -> void:
		super()
		size = Vector2i(32, 32)
		steps = 1                    # "it travels": nobody is put back under it

	func _physics_process(_delta: float) -> void:
		var h := ActWorld.hero
		if not ActStep.running() or h == null or absf(h.position.x - position.x) > 420.0:
			return
		t += 1
		match state:
			"wait": _next("tremble", t >= WAIT)
			"tremble": _next("fall", t >= TREMBLE)
			"fall":
				for i in FALL:
					var r := rect()
					if ActWorld.fixed(Rect2i(r.position.x, r.end.y, r.size.x, 1)):
						ActJuice.dust(Vector2(r.position.x, r.end.y), -1.5)
						ActJuice.dust(Vector2(r.end.x, r.end.y), 1.5)
						if ActWorld.view().intersects(r):
							ActJuice.shake(0.35)
							SndBox.play("hit_heavy", position)
						_next("rest", true)
						break
					if not shift(Vector2i(0, 1)):
						_next("rest", true)
						break
			"rest": _next("rise", t >= REST)
			"rise":
				shift(Vector2i(0, -mini(RISE, int(position.y) - top)))
				_next("wait", int(position.y) <= top)
		queue_redraw()

	func _next(to: String, when: bool) -> void:
		if when:
			state = to
			t = 0

	func _draw() -> void:
		var art := BlaTiles.texture(stage)
		var x := (t % 2) * 2 - 1 if state == "tremble" else 0
		var rod := position.y - top + 16.0
		draw_rect(Rect2(10 + x, -rod, 12, rod), Color("#120a16"))
		draw_rect(Rect2(12 + x, -rod, 5, rod), Color("#6c7c94"))
		draw_rect(Rect2(12 + x, -rod, 2, rod), Color("#a4b4bc"))
		for i in 4:
			draw_texture_rect_region(art, Rect2(x + (i % 2) * 16, (i / 2) * 16, 16, 16), Rect2(BlaTiles.NAMES.press * 16, Vector2(16, 16)))
		var hot := state in ["tremble", "fall"]
		for i in 4:
			draw_rect(Rect2(x + i * 8, 26, 8, 6), (Color("#ffa63a") if not hot or t / 3 % 2 else Color.WHITE) if i % 2 == 0 else Color("#120a16"))


## A floor that carries everyone on it along. Its top is solid.
class Belt extends ActSolid:
	const SPEED: float = 1.1         # px a step
	var way: int = 1
	var stage: String = "foundry"
	var _rest: float = 0.0
	var _t: int = 0

	func _physics_process(_delta: float) -> void:
		if not ActStep.running():
			return
		_t += 1
		_rest += SPEED
		var n := int(_rest)
		_rest -= n
		var r := rect()
		for a in ActWorld.actors:
			var b := a.box()
			if a.on_floor and b.end.y == r.position.y and b.position.x < r.end.x and b.end.x > r.position.x:
				a.pushed(Vector2i(way * n, 0))
		queue_redraw()

	func _draw() -> void:
		var art := BlaTiles.texture(stage)
		for x in range(0, size.x, 16):
			draw_texture_rect_region(art, Rect2(x, 0, 16, 16), Rect2(BlaTiles.NAMES.belt * 16, Vector2(16, 16)))
		var off := posmod(int(_t * SPEED) * way, 16)
		for x in range(-16, size.x, 16):
			var at := x + off
			for i in 3:
				var px := at + (i if way > 0 else 2 - i) * 2
				if px >= 0 and px + 2 <= size.x:
					draw_rect(Rect2(px, 1 + i, 2, 1), Color("#ffe07a"))
					draw_rect(Rect2(px, 5 - i, 2, 1), Color("#ffe07a"))


## A piece of bridge that is there only while its colour is lit.
class Bridge extends ActSolid:
	const FADE: int = 30             # steps the old colour still holds: time to jump
	var kind: String = "A"
	var glow: int = 0
	var fade: int = 0

	func light(now: bool) -> void:
		if now:
			fade = 0
			on = true
		elif on:
			fade = FADE

	func _set_on(value: bool) -> void:
		if value and not on:
			glow = 14
			for a in ActWorld.actors:            # nobody ends up inside: they are lifted on top
				if not a.ghost and a.box().intersects(rect()):
					var up := a.box().end.y - int(position.y)
					if not ActWorld.solid(Rect2i(a.box().position - Vector2i(0, up), a.size)):
						a.position.y -= up
		on = value
		queue_redraw()

	func _physics_process(_delta: float) -> void:
		if not ActStep.running() or glow + fade == 0:
			return
		glow = maxi(glow - 1, 0)
		if fade > 0:
			fade -= 1
			if fade == 0:
				on = false
		queue_redraw()

	func _draw() -> void:
		var c := Color("#6cc8ff") if kind == "A" else Color("#ff70c8")
		var r := Rect2(Vector2.ZERO, size)
		if not on or fade / 3 % 2 == 1:
			for x in range(0, size.x, 8):
				draw_rect(Rect2(x + 1, 0, 4, 1), Color(c, 0.65))
				draw_rect(Rect2(x + 1, size.y - 1, 4, 1), Color(c, 0.3))
			draw_rect(Rect2(0, 0, 1, size.y), Color(c, 0.5))
			draw_rect(Rect2(size.x - 1, 0, 1, size.y), Color(c, 0.5))
			return
		draw_rect(r, c.darkened(0.55))
		draw_rect(Rect2(0, 0, size.x, 3), Color.WHITE if glow > 0 else c.lightened(0.55))
		draw_rect(Rect2(0, 3, size.x, 3), c)
		for x in range(0, size.x, 16):
			draw_colored_polygon([Vector2(x + 3, 6), Vector2(x + 13, 6), Vector2(x + 8, 14)], c.darkened(0.2))
		if glow > 7:
			draw_rect(r.grow(1), Color(1, 1, 1, 0.5))


## Closes an end of a fight: bars of light that grow out of the floor.
class Gate extends ActSolid:
	var t: int = 0

	func _physics_process(_delta: float) -> void:
		t += 1
		queue_redraw()

	func _draw() -> void:
		var high := minf(t * 14.0, size.y)
		for i in 3:
			var x := 1.0 + i * 5.0
			draw_rect(Rect2(x, size.y - high, 4, high), Color("#7a1c3c"))
			draw_rect(Rect2(x + 1, size.y - high, 2, high), Color("#ff5a6c") if (t / 4 + i) % 3 else Color("#ffd0d0"))
