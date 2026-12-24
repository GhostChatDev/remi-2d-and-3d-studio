class_name CasMapView
extends RefCounted
## The map: every cell that was seen, in the colour of its part of the house, with openings where doors are.

const OF_ZONE: Dictionary = {"hall": Color("#4a5a9a"), "cellar": Color("#a05a3a"), "library": Color("#3a8a78"), "attic": Color("#7a68b8")}
const OF_KIND: Dictionary = {"start": Color("#4a5a9a"), "fight": Color("#5a5a78"), "up": Color("#5a5a78"), "down": Color("#5a5a78"), "treasure": Color("#b8903a"), "shop": Color("#3a8a78"), "key": Color("#b8903a"), "ante": Color("#7a4a6a"), "lord": Color("#a83048")}
const LINE := Color("#140c1c")
const PALE := Color("#f4e8c8")


static func _rooms(on: CanvasItem, rooms: Dictionary, seen: Callable, colours: Dictionary, cell: Vector2, from: Vector2, here: String, hero_cell: Vector2i, clock: int) -> void:
	for id: String in rooms:
		if not seen.call(id):
			continue
		var r: CasRooms.Room = rooms[id]
		var box := Rect2(from + Vector2(r.at) * cell, Vector2(r.size) * cell)
		var c: Color = colours[r.zone]
		on.draw_rect(box, PALE)
		on.draw_rect(box.grow(-1), c.lightened(0.15) if id == here else c)
		on.draw_rect(Rect2(box.position + Vector2(1, box.size.y - 3), Vector2(box.size.x - 2, 2)), c.darkened(0.3))
		for side: int in [-1, 1]:
			for k: int in (r.left if side < 0 else r.right):
				on.draw_rect(Rect2(box.position.x if side < 0 else box.end.x - 1, box.position.y + k * cell.y + cell.y - 6, 1, 4), c)
	if rooms.has(here) and clock / 16 % 2 == 0:
		var p := from + (Vector2(hero_cell) + Vector2(0.5, 0.5)) * cell
		on.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), LINE)
		on.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("#ffe27a"))


## Where to go next: a ring that grows, also where nobody has been yet.
static func _next(on: CanvasItem, rooms: Dictionary, id: String, cell: Vector2, from: Vector2, clock: int) -> void:
	if not rooms.has(id):
		return
	var r: CasRooms.Room = rooms[id]
	var at := from + (Vector2(r.at) + Vector2(r.size) * 0.5) * cell
	on.draw_arc(at, 5.0 + clock / 6 % 5, 0.0, TAU, 20, Color("#ffe27a"), 1.0)
	on.draw_arc(at, 4.0, 0.0, TAU, 16, Color.WHITE, 1.0)


static func _mark(on: CanvasItem, r: CasRooms.Room, cell: Vector2, from: Vector2, sign: String) -> void:
	var marks := {"s": ["S", Color("#8ad0ff")], "w": ["W", Color("#c8b0ff")], "l": ["L", Color("#8af0c0")], "S": ["$", Color("#ffe27a")], "T": ["T", Color("#ffe27a")], "K": ["K", Color("#ffe27a")], "H": ["+", Color("#ff8a9a")]}
	if not r.find(sign).is_empty():
		var at := from + (Vector2(r.at) + Vector2(r.find(sign)[0] / 20 * Vector2i(1, 0)) + Vector2(0.5, 0.5)) * cell
		SprFont.draw(on, marks[sign][0], at - Vector2(0, 4), marks[sign][1].lightened(0.4), {"align": 0.5})


static func house(h: CasHouse, on: CanvasItem, clock: int) -> void:
	on.draw_rect(Rect2(0, 0, 320, 180), Color(0.05, 0.02, 0.09, 0.94))
	SprFont.draw(on, "Lowcandle House", Vector2(160, 8), Color("#d8a848"), {"align": 0.5})
	var cell := Vector2(15, 14)
	var from := Vector2(17, 10)
	var hero := ActWorld.hero
	var at := h.room().at + (Vector2i(clampi(int(hero.position.x) / 320, 0, h.room().size.x - 1), clampi(int(hero.position.y - 1) / 192, 0, h.room().size.y - 1)) if is_instance_valid(hero) else Vector2i.ZERO)
	_rooms(on, h.rooms, h.visited, OF_ZONE, cell, from, h.d.room, at, clock)
	for r: CasRooms.Room in h.rooms.values():
		if h.visited(r.id):
			for sign: String in ["s", "w", "l"]:
				_mark(on, r, cell, from + (Vector2(4, 0) if sign == "w" and not r.find("s").is_empty() else (Vector2(-3, 0) if sign == "s" and not r.find("w").is_empty() else Vector2.ZERO)), sign)
			if r.opts.has("boss"):
				var p := from + (Vector2(r.at) + Vector2(r.size) * 0.5) * cell
				SprFont.draw(on, "×" if r.opts.boss[0] in h.d.beaten else "!", p - Vector2(2, 4), Color("#ffb0a0"), {"outline": LINE})
	_next(on, h.rooms, h.goal().get("room", ""), cell, from, clock)
	SprFont.draw(on, "%d %%" % h.percent(), Vector2(12, 160), PALE, {"scale": 2, "shadow": LINE})
	SprFont.draw(on, "Time %s" % CasHud.clock_text(h.d.steps), Vector2(308, 153), PALE, {"align": 1.0})
	SprFont.draw(on, "S chair   W mirror   L librarian", Vector2(308, 166), Color("#a898b8"), {"align": 1.0})
	for i in 4:
		var id: String = CasThings.ABILITIES.keys()[i]
		if id in h.d.abilities:
			CasProps.icon(on, "ability", Vector2(74 + i * 14, 168), Color("#8ae8ff"))


static func turn(t: CasTurn, on: CanvasItem, clock: int) -> void:
	on.draw_rect(Rect2(0, 0, 320, 180), Color(0.05, 0.02, 0.09, 0.94))
	SprFont.draw(on, CasWords.FLOORS[t.floor_i], Vector2(160, 8), Color("#d8a848"), {"align": 0.5})
	var all := Rect2i(t.plan.rooms[t.plan.order[0]].area())
	for r: CasRooms.Room in t.plan.rooms.values():
		all = all.merge(r.area())
	var cell := Vector2(minf(floorf(296.0 / all.size.x), 16), 14)
	var from := (Vector2(160, 88) - (Vector2(all.position) + Vector2(all.size) * 0.5) * cell).floor()
	var r_: CasRooms.Room = t.plan.rooms[t.room]
	var hero := ActWorld.hero
	var at := r_.at + (Vector2i(clampi(int(hero.position.x) / 320, 0, r_.size.x - 1), clampi(int(hero.position.y - 1) / 192, 0, r_.size.y - 1)) if is_instance_valid(hero) else Vector2i.ZERO)
	_rooms(on, t.plan.rooms, func(id: String) -> bool: return t.seen.has(id), OF_KIND, cell, from, t.room, at, clock)
	for id: String in t.seen:
		for sign: String in ["S", "T", "K", "H"]:
			_mark(on, t.plan.rooms[id], cell, from, sign)
	_next(on, t.plan.rooms, t.plan.first("lord" if t.gone.has("lock") else "ante") if t.key or t.gone.has("lock") else "", cell, from, clock)
	SprFont.draw(on, "Seed %d" % t.seed_, Vector2(12, 154), PALE)
	SprFont.draw(on, CasTurn.STEPS[t.step].title, Vector2(12, 166), Color("#a898b8"))
	SprFont.draw(on, "Time %s" % CasHud.clock_text(t.steps), Vector2(308, 154), PALE, {"align": 1.0})
	SprFont.draw(on, "%d of %d rooms" % [t.seen.size(), t.plan.rooms.size()], Vector2(308, 166), Color("#a898b8"), {"align": 1.0})
