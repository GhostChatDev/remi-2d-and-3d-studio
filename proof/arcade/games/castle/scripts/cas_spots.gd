class_name CasSpots
extends RefCounted
## Draws what stands in a room and can be used, what lies there, gates and lamps.

const LINE := Color("#140c1c")
const GOLD := Color("#d8a848")
const DEEP := Color("#7a4a28")
const PALE := Color("#f4e8c8")


## What people stand in front of.
static func furniture(stage: CasStage, on: CanvasItem) -> void:
	for l in stage.lamps:
		_lamp(on, l, stage.clock)
	for s in stage.spots:
		match s.sign:
			"s": _rest(on, s.at, stage.clock)
			"w": _mirror(on, s.at, stage.clock)
			"l": _desk(on, s.at, stage.clock, stage.hero)
			"T": _chest(on, s.at, s.get("done", false))
			"S": _goods(on, s, stage.clock)
			"A": _altar(on, s.at, s.get("done", false), stage.clock)
			"H": _fountain(on, s.at, s.get("done", false), stage.clock)


## What lies in front of everybody.
static func draw(stage: CasStage, on: CanvasItem) -> void:
	for t in stage.things:
		CasProps.draw_thing(on, t.sort, t.id, CasStage.feet(t.cell), stage.clock)
	for d in stage.drops:
		var at: Vector2 = d.at.round()
		if d.sort == "wax":
			on.draw_rect(Rect2(at - Vector2(2, 5), Vector2(4, 5)), LINE)
			on.draw_rect(Rect2(at - Vector2(1, 4), Vector2(2, 3)), Color("#8ae0ff") if d.age / 6 % 3 else Color.WHITE)
		else:
			var w: float = [3.0, 2.0, 1.0, 2.0][d.age / 5 % 4]
			on.draw_rect(Rect2(at - Vector2(w * 0.5 + 1, 5), Vector2(w + 2, 5)), LINE)
			on.draw_rect(Rect2(at - Vector2(w * 0.5, 4), Vector2(w, 3)), Color("#ffd860"))
	for g in stage.gates:
		if is_instance_valid(g):
			_bars(on, Rect2(g.rect()), GOLD)
	for g in stage.hero.grates:
		if is_instance_valid(g):
			_bars(on, Rect2(g.rect()), Color("#8a98b8"))
	var near := stage.near_spot()
	if not near.is_empty() and not stage.over:
		var p := (Vector2(near.at) - Vector2(0, 62 + sin(stage.clock * 0.1) * 1.5)).round()
		on.draw_rect(Rect2(p - Vector2(5, 5), Vector2(11, 10)), LINE)
		on.draw_rect(Rect2(p - Vector2(4, 4), Vector2(9, 8)), PALE)
		SprFont.draw(on, "↑", p - Vector2(2, 3), LINE)


static func _bars(on: CanvasItem, r: Rect2, c: Color) -> void:
	on.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), LINE)
	var n := maxi(int(r.size.x) / 5, 2)
	for i in n:
		var x := r.position.x + floorf((i + 0.5) * r.size.x / n) - 1
		on.draw_rect(Rect2(x - 1, r.position.y, 4, r.size.y), LINE)
		on.draw_rect(Rect2(x, r.position.y, 2, r.size.y), c.darkened(0.35))
		on.draw_rect(Rect2(x, r.position.y, 1, r.size.y), c)
	for y in [8, 24, 40]:
		if y < r.size.y:
			on.draw_rect(Rect2(r.position.x, r.position.y + y, r.size.x, 3), LINE)
			on.draw_rect(Rect2(r.position.x, r.position.y + y + 1, r.size.x, 1), c)


static func _lamp(on: CanvasItem, at: Vector2, clock: int) -> void:
	var top := at.y - fmod(at.y, 192.0) + 16.0
	for y in range(int(top), int(at.y) - 6, 4):
		on.draw_rect(Rect2(at.x - 1, y, 2, 3), Color("#4a3a48"))
	on.draw_rect(Rect2(at.x - 17, at.y - 2, 34, 4), LINE)
	on.draw_rect(Rect2(at.x - 16, at.y - 1, 32, 2), GOLD)
	on.draw_rect(Rect2(at.x - 16, at.y - 1, 32, 1), Color("#ffe8a0"))
	on.draw_polyline([at + Vector2(-12, -2), at + Vector2(0, -9), at + Vector2(12, -2)], DEEP, 1.0)
	for i in 4:
		var p := at + Vector2(-13.5 + i * 9.0, -2).round()
		on.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 4)), PALE)
		CasProps.flame(on, p + Vector2(0, -4), clock / 6 + i)


## Where the game is kept: a high chair by a blue candle.
static func _rest(on: CanvasItem, at: Vector2, clock: int) -> void:
	var red := Color("#8a2440")
	on.draw_rect(Rect2(at.x - 12, at.y - 38, 22, 38), LINE)
	on.draw_rect(Rect2(at.x - 11, at.y - 37, 20, 20), red)
	on.draw_rect(Rect2(at.x - 8, at.y - 34, 14, 15), red.lightened(0.18))
	for p: Vector2 in [Vector2(-5, -30), Vector2(2, -30), Vector2(-5, -24), Vector2(2, -24)]:
		on.draw_rect(Rect2(at + p, Vector2(1, 1)), GOLD)
	on.draw_rect(Rect2(at.x - 13, at.y - 17, 24, 8), LINE)
	on.draw_rect(Rect2(at.x - 12, at.y - 16, 22, 5), red.lightened(0.3))
	on.draw_rect(Rect2(at.x - 12, at.y - 39, 3, 39), GOLD)
	on.draw_rect(Rect2(at.x + 7, at.y - 39, 3, 39), DEEP)
	on.draw_rect(Rect2(at.x + 15, at.y - 26, 8, 26), LINE)
	on.draw_rect(Rect2(at.x + 18, at.y - 24, 2, 23), GOLD)
	on.draw_rect(Rect2(at.x + 15, at.y - 2, 8, 2), GOLD)
	on.draw_rect(Rect2(at.x + 16, at.y - 32, 6, 8), LINE)
	on.draw_rect(Rect2(at.x + 17, at.y - 31, 4, 7), PALE)
	CasProps.flame(on, at + Vector2(19, -32), clock / 6, Color("#4aa8ff"))


static func _mirror(on: CanvasItem, at: Vector2, clock: int) -> void:
	for i in 23:
		var y := i * 2 - 48.0
		var half := 13.0 * sqrt(maxf(1.0 - pow((y + 26.0) / 23.0, 2.0), 0.0))
		on.draw_rect(Rect2((at + Vector2(-half - 3, y)).round(), Vector2(roundf(half) * 2 + 6, 2)), LINE)
		on.draw_rect(Rect2((at + Vector2(-half - 2, y)).round(), Vector2(roundf(half) * 2 + 4, 2)), GOLD)
		var c := Color("#2a4a88").lerp(Color("#9ad8ff"), 0.5 + 0.5 * sin(y * 0.22 + clock * 0.05))
		if half > 1.0:
			on.draw_rect(Rect2((at + Vector2(-half, y)).round(), Vector2(roundf(half) * 2, 2)), c)
	on.draw_rect(Rect2(at.x - 12, at.y - 4, 24, 4), LINE)
	on.draw_rect(Rect2(at.x - 11, at.y - 3, 22, 2), GOLD)
	on.draw_rect(Rect2(at.x - 3, at.y - 52, 6, 4), GOLD)


static func _desk(on: CanvasItem, at: Vector2, clock: int, hero: CasHero) -> void:
	SprSheet.open("res://games/castle/art/librarian").draw(on, "idle", "loop", fmod(clock / 70.0, 1.0), at + Vector2(0, -7), hero.position.x < at.x)
	on.draw_rect(Rect2(at.x - 25, at.y - 19, 50, 19), LINE)
	on.draw_rect(Rect2(at.x - 24, at.y - 18, 48, 3), Color("#c08040"))
	on.draw_rect(Rect2(at.x - 22, at.y - 14, 44, 13), Color("#5a3428"))
	for i in 3:
		on.draw_rect(Rect2(at.x - 20 + i * 14, at.y - 12, 12, 9), Color("#7a4a34"))
		on.draw_rect(Rect2(at.x - 15 + i * 14, at.y - 9, 2, 2), GOLD)
	for i in 4:
		on.draw_rect(Rect2(at.x - 22 + i % 2, at.y - 21 - i * 3, 13 - i, 3), [Color("#a83a50"), Color("#3a8a78"), Color("#d8a848"), Color("#5a5aa8")][i])
	on.draw_rect(Rect2(at.x + 15, at.y - 25, 4, 7), PALE)
	CasProps.flame(on, at + Vector2(17, -25), clock / 6)


static func _chest(on: CanvasItem, at: Vector2, open: bool) -> void:
	on.draw_rect(Rect2(at.x - 11, at.y - 14, 22, 14), LINE)
	on.draw_rect(Rect2(at.x - 10, at.y - 8, 20, 7), Color("#8a4a30"))
	if open:
		on.draw_rect(Rect2(at.x - 10, at.y - 13, 20, 4), Color("#3a1c20"))
		on.draw_rect(Rect2(at.x - 11, at.y - 20, 22, 6), LINE)
		on.draw_rect(Rect2(at.x - 10, at.y - 19, 20, 4), Color("#6a3828"))
	else:
		on.draw_rect(Rect2(at.x - 10, at.y - 13, 20, 5), Color("#b06838"))
		on.draw_rect(Rect2(at.x - 2, at.y - 10, 4, 5), GOLD)
	for x: float in [-10.0, 8.0]:
		on.draw_rect(Rect2(at.x + x, at.y - 13, 2, 12), GOLD)


static func _goods(on: CanvasItem, s: Dictionary, clock: int) -> void:
	var at: Vector2 = s.at
	on.draw_rect(Rect2(at.x - 9, at.y - 13, 18, 13), LINE)
	on.draw_rect(Rect2(at.x - 8, at.y - 12, 16, 3), Color("#b84a68"))
	on.draw_rect(Rect2(at.x - 7, at.y - 9, 14, 8), Color("#5a2444"))
	if s.has("item") and not s.get("done", false):
		CasProps.icon(on, s.item.id, (at + Vector2(0, -23 + sin(clock * 0.07 + at.x) * 1.5)).round(), CasArms.colour(s.item.id))
		SprFont.draw(on, str(s.price) if s.price > 0 else "FREE", at + Vector2(1, -8), Color("#ffd860"), {"align": 0.5, "small": true})


static func _altar(on: CanvasItem, at: Vector2, done: bool, clock: int) -> void:
	on.draw_rect(Rect2(at.x - 8, at.y - 22, 16, 22), LINE)
	on.draw_rect(Rect2(at.x - 7, at.y - 21, 14, 3), Color("#cfdcea"))
	on.draw_rect(Rect2(at.x - 5, at.y - 18, 10, 14), Color("#6a769c"))
	on.draw_rect(Rect2(at.x - 5, at.y - 18, 3, 14), Color("#98a6c8"))
	on.draw_rect(Rect2(at.x - 7, at.y - 4, 14, 3), Color("#98a6c8"))
	if not done:
		CasProps.icon(on, "scroll", (at + Vector2(0, -30 + sin(clock * 0.06) * 2)).round(), GOLD)


static func _fountain(on: CanvasItem, at: Vector2, done: bool, clock: int) -> void:
	on.draw_rect(Rect2(at.x - 14, at.y - 14, 28, 9), LINE)
	on.draw_rect(Rect2(at.x - 13, at.y - 13, 26, 7), Color("#98a6c8"))
	on.draw_rect(Rect2(at.x - 11, at.y - 13, 22, 3), Color("#3a4468") if done else Color("#d83a50"))
	on.draw_rect(Rect2(at.x - 5, at.y - 6, 10, 6), LINE)
	on.draw_rect(Rect2(at.x - 4, at.y - 5, 8, 4), Color("#6a769c"))
	on.draw_rect(Rect2(at.x - 2, at.y - 27, 4, 14), LINE)
	on.draw_rect(Rect2(at.x - 1, at.y - 26, 2, 13), GOLD)
	if not done:
		for i in 5:
			var k := fmod(clock / 26.0 + i * 0.2, 1.0)
			for side: float in [-1.0, 1.0]:
				on.draw_rect(Rect2((at + Vector2(side * k * 8.0, -27 - sin(k * PI) * 5.0 + k * 13.0)).round(), Vector2(1, 2)), Color("#ff6a80"))
