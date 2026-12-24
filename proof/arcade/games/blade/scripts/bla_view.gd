class_name BlaView
extends RefCounted
## How a stage looks: its tiles, the small things on the ground, lamp posts, flowers, hearts and the wind. Only reads BlaStage.


static func tile(c: Node2D, m: ActMap, cell: Vector2i, kind: int, at: Vector2, id: String) -> bool:
	var art := BlaTiles.texture(id)
	var solid := func(x: int, y: int) -> bool: return y < 0 or y >= m.rows or m.kind(clampi(x, 0, m.cols - 1), y) in [ActMap.SOLID, ActMap.WEAK]
	var pick := Vector2i(-1, -1)
	match kind:
		ActMap.SOLID:
			var mask := SprPaint.mask(solid, cell.x, cell.y)
			pick = SprPaint.coords(mask)
			if mask == 15:
				var deep: bool = solid.call(cell.x - 1, cell.y - 1) and solid.call(cell.x + 1, cell.y - 1) and solid.call(cell.x, cell.y - 2)
				var roll := absi(hash(cell)) % 7
				if deep:
					pick = BlaTiles.NAMES[["inner_a", "inner_a", "inner_a", "inner_b", "inner_a", "inner_c", "inner_b"][roll]]
		ActMap.WEAK: pick = BlaTiles.NAMES.weak
		ActMap.SPIKES: pick = BlaTiles.NAMES.spikes
		ActMap.ONE_WAY:
			var left := m.kind(cell.x - 1, cell.y) == ActMap.ONE_WAY
			var right := m.kind(cell.x + 1, cell.y) == ActMap.ONE_WAY
			pick = BlaTiles.NAMES[["plank_single", "plank_right", "plank_left", "plank"][int(left) + 2 * int(right)]]
	if pick.x < 0:
		return false
	c.draw_texture_rect_region(art, Rect2(at, Vector2(16, 16)), Rect2(pick * 16, Vector2(16, 16)))
	return true


static func _named(c: Node2D, id: String, name_: String, at: Vector2) -> void:
	c.draw_texture_rect_region(BlaTiles.texture(id), Rect2(at, Vector2(16, 16)), Rect2(BlaTiles.NAMES[name_] * 16, Vector2(16, 16)))


static func draw(s: BlaStage, c: Node2D) -> void:
	var view := ActWorld.view()
	var a := s.map.cell_at(Vector2(view.position))
	var b := s.map.cell_at(Vector2(view.end))
	for y in range(maxi(a.y, 1), mini(b.y + 1, s.map.rows - 1)):
		for x in range(maxi(a.x, 1), mini(b.x + 1, s.map.cols - 1)):
			if s.map.kind(x, y) != ActMap.AIR:
				continue
			var roll := absi(hash(Vector2i(x * 3, y))) % 23
			if s.map.kind(x, y + 1) == ActMap.SOLID and roll < 5 and not s.wind_cells.has(Vector2i(x, y)):
				_named(c, s.id, ["deco_a", "deco_b", "deco_a", "deco_c", "deco_b"][roll], Vector2(x, y) * 16)
			elif s.map.kind(x, y - 1) == ActMap.SOLID and roll in [7, 8]:
				_named(c, s.id, "lamp" if roll == 7 else "chain", Vector2(x, y) * 16)
	_winds(s, c, Rect2(view))
	for p in s.posts:
		_post(c, p)
	for d in s.things:
		if d.on and view.grow(16).has_point(Vector2i(d.at)):
			_thing(s, c, d)


static func _post(c: Node2D, p: Dictionary) -> void:
	var at: Vector2 = p.at
	c.draw_rect(Rect2(at + Vector2(-2, -26), Vector2(4, 26)), Color("#1c1028"))
	c.draw_rect(Rect2(at + Vector2(-1, -26), Vector2(2, 26)), Color("#c8a050"))
	c.draw_rect(Rect2(at + Vector2(-5, -3), Vector2(10, 3)), Color("#7a5a38"))
	var lamp := BlaPaint.texture("lamp")
	if p.lit:
		var r := 15.0 + 2.0 * sin(p.t * 0.12)
		c.draw_circle(at + Vector2(0, -32), r, Color(1.0, 0.8, 0.35, 0.18))
		c.draw_circle(at + Vector2(0, -32), r * 0.6, Color(1.0, 0.85, 0.45, 0.28))
	c.draw_texture(lamp, at + Vector2(-5, -38), Color.WHITE if p.lit else Color(0.35, 0.38, 0.55))


static func _thing(s: BlaStage, c: Node2D, d: Dictionary) -> void:
	var at: Vector2 = d.at
	match d.kind:
		"h": c.draw_texture(BlaPaint.texture("heart"), (at + Vector2(-5, -13 + sin(d.t * 0.08) * 2.0)).round())
		"H":
			for i in 6:
				var way := Vector2.from_angle(d.t * 0.02 + TAU * i / 6.0)
				c.draw_line(at + Vector2(0, -8) + way * 9.0, at + Vector2(0, -8) + way * (13.0 + 3.0 * sin(d.t * 0.1)), BlaFx.GOLD, 1.0)
			c.draw_texture(BlaPaint.texture("lamp"), (at + Vector2(-5, -14)).round())
		"o":
			var tone := Color("#ff70c8") if s.bridge == "A" else Color("#6cc8ff")      # what a blow will light
			var mid := at + Vector2(0, -9)
			var open := 1.5 if d.t < 10 else 1.0
			c.draw_line(at + Vector2(0, 0), mid, Color("#1c5454"), 2.0)
			c.draw_circle(mid, 11.0 + sin(d.t * 0.1), Color(tone, 0.22))
			for i in 6:
				var way := Vector2.from_angle(TAU * i / 6.0 + d.t * 0.01)
				c.draw_colored_polygon([mid, mid + way.rotated(-0.4) * 5.0 * open, mid + way * 9.0 * open, mid + way.rotated(0.4) * 5.0 * open], tone if i % 2 else tone.lightened(0.35))
			c.draw_rect(Rect2(mid - Vector2(2, 2), Vector2(4, 4)), Color("#fff8d0"))


static func _winds(s: BlaStage, c: Node2D, view: Rect2) -> void:
	for r in s.airs:
		if not r.intersects(view):
			continue
		var kind: String = s.wind_cells[Vector2i(r.position / 16)]
		if kind == "U":
			for x in range(int(r.position.x) + 3, int(r.end.x), 9):
				var y := r.end.y - fposmod(s.clock * 3.0 + x * 37.0, 16.0)
				c.draw_rect(Rect2(x, y - 7, 1, 7), Color(1, 1, 1, 0.75))
				c.draw_rect(Rect2(x + 1, y - 4, 1, 5), Color("#5c9cc4"))
		elif s.gust_on() or s.gust > BlaStage.GUST_ON + BlaStage.GUST_OFF - 24:
			var way := 1.0 if kind == "E" else -1.0
			var long := 13.0 if s.gust_on() else 4.0
			for x in range(int(r.position.x), int(r.end.x), 40):
				if absi(hash(Vector2i(x, int(r.position.y)))) % 3 == 0:
					var at := Vector2(x + fposmod(s.clock * 4.0 * way, 40.0), r.position.y + absi(x * 7) % 16)
					c.draw_rect(Rect2(at, Vector2(long, 1)), Color(1, 1, 1, 0.8))
					c.draw_rect(Rect2(at + Vector2(3, 1), Vector2(long * 0.6, 1)), Color("#5c9cc4"))
