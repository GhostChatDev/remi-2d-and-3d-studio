class_name CasHud
extends RefCounted
## Draws all that lies over the picture: health as a lying candle, wax, skills, names of rooms, menus, talk, fades.

const LINE := Color("#140c1c")
const GOLD := Color("#d8a848")
const PALE := Color("#f4e8c8")
const LONG: float = 92.0               # px of a full candle

static var _shown_hp: float = 1.0


static func draw(g: CasGame, on: CanvasItem) -> void:
	if g.title != null:
		g.title.draw_over(on)
	if g.ending != null:
		g.ending.draw(on)
	if g.play != null and is_instance_valid(g.play.stage):
		g.play.draw_hud(on)
		if not g.map_open and g.menu == null:
			_goal(on, g)
		if g.place_left > 0 and g.toasts.is_empty() and g.lines.is_empty():
			_place(on, g)
	if g.map_open and g.play != null:
		g.play.draw_map(on)
	if not g.toasts.is_empty() and g.menu == null and not g.map_open:
		_toast(on, g.toasts[0])
	if g.menu != null:
		if not g.menu.bare:
			on.draw_rect(Rect2(0, 0, 320, 180), Color(0.03, 0.01, 0.06, 0.55))
		g.menu.draw(on)
	if not g.lines.is_empty():
		_talk(on, g)
	if g.darkness() > 0.0:
		on.draw_rect(Rect2(0, 0, 320, 180), Color(0.02, 0.01, 0.04, g.darkness()))


static func clock_text(steps: int) -> String:
	var s := steps / 60
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


## The candle of your life: it gets shorter, and what can still be won back glows orange.
static func candle(on: CanvasItem, hero: CasHero, at: Vector2, clock: int) -> void:
	var full: int = hero.feel.max_hp
	var part := clampf(float(hero.hp) / full, 0.0, 1.0)
	_shown_hp = move_toward(_shown_hp, part, 0.012) if _shown_hp > part else part
	var w := roundf(LONG * part)
	var was := roundf(LONG * _shown_hp)
	var back := roundf(LONG * clampf(float(hero.hp + hero.lost) / full, 0.0, 1.0)) if hero.regain_left > 0 else 0.0
	on.draw_rect(Rect2(at + Vector2(0, -1), Vector2(LONG + 10, 11)), Color(LINE, 0.75))
	on.draw_rect(Rect2(at + Vector2(9, 8), Vector2(LONG, 1)), Color("#5a4460"))
	on.draw_rect(Rect2(at + Vector2(0, 0), Vector2(8, 9)), LINE)
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(6, 7)), GOLD)
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(6, 2)), Color("#ffe8a0"))
	if was > w:
		on.draw_rect(Rect2(at + Vector2(8 + w, 2), Vector2(was - w, 5)), Color("#7a1a30"))
	if back > w:
		on.draw_rect(Rect2(at + Vector2(8 + w, 2), Vector2(back - w, 5)), Color("#ff9a3a"))
	if hero.hp > 0:
		var low := part < 0.3 and clock / 12 % 2 == 0
		on.draw_rect(Rect2(at + Vector2(8, 1), Vector2(w, 7)), Color("#e8dcc0") if not low else Color("#ff9080"))
		on.draw_rect(Rect2(at + Vector2(8, 1), Vector2(w, 2)), Color("#fffbe8"))
		on.draw_rect(Rect2(at + Vector2(8, 6), Vector2(w, 2)), Color("#b09a80"))
		var tip := at + Vector2(8 + w, 4)
		var lick: float = [4.0, 5.0, 6.0, 5.0][clock / 5 % 4]
		on.draw_rect(Rect2(tip + Vector2(0, -2), Vector2(3, 5)), Color("#ff8a2a"))
		on.draw_rect(Rect2(tip + Vector2(0, -lick), Vector2(3, lick + 1)), Color("#ffc850"))
		on.draw_rect(Rect2(tip + Vector2(0, -1), Vector2(2, 3)), Color("#fff6c8"))
	SprFont.draw(on, "%d" % maxi(hero.hp, 0), at + Vector2(11, 2), Color("#5a3040"), {"small": true})


static func _slot(on: CanvasItem, at: Vector2, id: String, key: String, part_left: float = 0.0, lit: bool = true) -> void:
	on.draw_rect(Rect2(at, Vector2(18, 18)), Color(LINE, 0.85))
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(16, 16)), GOLD.darkened(0.25) if lit else Color("#4a3c50"))
	on.draw_rect(Rect2(at + Vector2(2, 2), Vector2(14, 14)), Color("#241a30"))
	if id != "":
		CasProps.icon(on, id, at + Vector2(9, 9), CasArms.colour(id))
		if part_left > 0.0:
			var high := ceilf(14.0 * part_left)
			on.draw_rect(Rect2(at + Vector2(2, 16 - high), Vector2(14, high)), Color(0.05, 0.02, 0.1, 0.78))
	SprFont.draw(on, key, at + Vector2(16, 13), PALE, {"small": true, "outline": LINE, "align": 0.5})


static func _count(on: CanvasItem, at: Vector2, icon: String, n: int, c: Color) -> void:
	CasProps.icon(on, icon, at + Vector2(6, 5), c)
	SprFont.draw(on, str(n), at + Vector2(14, 1), PALE, {"outline": LINE})


static func _drop(on: CanvasItem, at: Vector2) -> void:
	for r: Rect2 in [Rect2(1, 0, 3, 9), Rect2(0, 3, 5, 5)]:
		on.draw_rect(Rect2(at + r.position - Vector2.ONE, r.size + Vector2(2, 2)), LINE)
	on.draw_rect(Rect2(at + Vector2(0, 4), Vector2(5, 3)), Color("#6ac8f0"))
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(3, 7)), Color("#6ac8f0"))
	on.draw_rect(Rect2(at + Vector2(1, 3), Vector2(1, 3)), Color.WHITE)


static func house(p: CasPlayHouse, on: CanvasItem) -> void:
	var h := p.h
	candle(on, p.hero, Vector2(8, 7), p.game.clock)
	_drop(on, Vector2(10, 21))
	SprFont.draw(on, "%d" % p.hero.wax, Vector2(19, 21), PALE, {"outline": LINE})
	_count(on, Vector2(38, 20), "flask", h.d.flasks, Color("#cfe0f0"))
	SprFont.draw(on, "LV %d" % h.d.level, Vector2(66, 22), GOLD, {"small": true, "outline": LINE})
	var part := float(h.d.exp) / CasHouse.exp_for(h.d.level)
	on.draw_rect(Rect2(66, 29, 34, 3), LINE)
	on.draw_rect(Rect2(67, 30, roundf(32 * clampf(part, 0.0, 1.0)), 1), Color("#8ae0a0"))
	_slot(on, Vector2(278, 6), h.d.hold, "X")
	_slot(on, Vector2(298, 6), h.d.sub, "V", 0.0 if p.hero.wax >= int(CasArms.THROWN[h.d.sub].cost) else 1.0)
	if h.d.loan != "":
		SprFont.draw(on, "OWED: %d ROOMS" % h.d.due, Vector2(316, 28), Color("#ff9a7a"), {"small": true, "align": 1.0, "outline": LINE})
	_lord(on, p.stage)


static func turn(p: CasPlayTurn, on: CanvasItem) -> void:
	var t := p.t
	candle(on, p.hero, Vector2(8, 7), p.game.clock)
	_count(on, Vector2(8, 20), "flask", t.flasks, Color("#cfe0f0"))
	on.draw_rect(Rect2(33, 21, 7, 8), LINE)
	on.draw_rect(Rect2(34, 22, 5, 6), Color("#ffd860"))
	on.draw_rect(Rect2(35, 23, 1, 3), Color.WHITE)
	SprFont.draw(on, str(t.coins), Vector2(43, 21), PALE, {"outline": LINE})
	CasProps.flame(on, Vector2(70, 29), p.game.clock / 6, Color("#b050d8"))
	SprFont.draw(on, str(t.cinders), Vector2(76, 21), PALE, {"outline": LINE})
	if t.key:
		CasProps.icon(on, "key", Vector2(102, 25), GOLD)
	for i in 2:
		_slot(on, Vector2(238 + i * 20, 6), t.arms[i].get("id", ""), ["X", "V"][i], 0.0, p.hero.hand == i)
		var id: String = t.skills[i].get("id", "")
		_slot(on, Vector2(278 + i * 20, 6), id, ["F", "G"][i], float(t.rest[i]) / t.skill_rest(i) if id != "" else 0.0, id != "" and t.rest[i] == 0)
	_lord(on, p.stage)


static func _lord(on: CanvasItem, stage: CasStage) -> void:
	if not is_instance_valid(stage.boss) or stage.boss.st == "sleep":
		return
	var b := stage.boss
	var r := Rect2(60, 174, 200, 3)
	SprBig.bar(on, r, float(b.hp) / int(b.data.hp), 0.0, false, [Color("#d83a50"), Color("#ff6a50"), Color.WHITE, Color("#2a1020"), GOLD])
	for ph: Dictionary in b.data.phases:
		if ph.from < 1.0:
			on.draw_rect(Rect2(r.position.x + roundf(r.size.x * ph.from), r.position.y, 1, 3), PALE)
	SprFont.draw(on, b.data.title, Vector2(160, 164), PALE, {"align": 0.5, "outline": LINE})


## What is next, and which door leads there: an arrow behind the words, and a small one that beckons over the door itself.
## It steps back in a fight with a lord.
static func _goal(on: CanvasItem, g: CasGame) -> void:
	var next := g.play.goal()
	if next.is_empty() or (is_instance_valid(g.play.stage.boss) and g.play.stage.boss.st != "sleep") or not g.lines.is_empty():
		return
	var way := g.play.way()
	var text: String = next.text
	var floor_ := clampi(int(g.play.hero.position.y - 1) / (CasRooms.CELL.y * CasRooms.TILE), 0, g.play.stage.room.size.y - 1)
	if way.has("side"):
		text += "  " + arrow(way, floor_)
		var at := CasRooms.door_place(g.play.stage.room, way.side, way.k) - Vector2(g.play.stage.camera.view().position)
		at += Vector2(way.side * (g.clock / 14 % 3 - 7), -62)
		if Rect2(0, 34, 320, 124).has_point(at):
			SprFont.draw(on, "→" if way.side > 0 else "←", at.round(), GOLD, {"align": 0.5, "scale": 2, "outline": LINE})
	SprFont.draw(on, text, Vector2(312, 169), PALE, {"align": 1.0, "outline": LINE})


## The side of the door, and before it up or down when it is on another floor of this room.
static func arrow(way: Dictionary, floor_: int) -> String:
	if not way.has("side"):
		return ""
	return ("↓" if way.k > floor_ else "↑" if way.k < floor_ else "") + ("→" if way.side > 0 else "←")


## The dark ground of a room's name, `w` px wide, because candles and banners hang right behind it. Its ends run out in steps.
static func ribbon(w: float) -> Array[Rect2]:
	var half := roundf(w * 0.5) + 40.0
	var out: Array[Rect2] = [Rect2(160 - half, 46, half * 2, 19)]
	for i in 2:
		out.append(Rect2(160 - half - 6 * (i + 1), 46 + 3 * (i + 1), 6, 19 - 6 * (i + 1)))
		out.append(Rect2(160 + half + 6 * i, 46 + 3 * (i + 1), 6, 19 - 6 * (i + 1)))
	return out


static func _place(on: CanvasItem, g: CasGame) -> void:
	var a := clampf(minf(g.place_left / 30.0, (130 - g.place_left) / 16.0), 0.0, 1.0)
	var w := SprFont.measure(g.place_text).x
	for r in ribbon(w):
		on.draw_rect(r, Color(LINE, 0.86 * a))
	SprFont.draw(on, g.place_text, Vector2(160, 52), Color(PALE, a), {"align": 0.5, "outline": Color(LINE, a)})
	for side: float in [-1.0, 1.0]:
		on.draw_rect(Rect2(160 + side * (w * 0.5 + 8) - (24 if side < 0 else 0), 55, 24, 1), Color(GOLD, a))


static func _toast(on: CanvasItem, t: Dictionary) -> void:
	var line := SprFont.wrap(t.line, 214)
	var tall := 18 + (0 if t.line == "" else (line.count("\n") + 1) * 11)
	var w := maxf(SprFont.measure(t.text).x, SprFont.measure(line).x) + 34
	var slide := clampf(minf(t.left / 10.0, (170 - t.left) / 10.0 + 0.1), 0.0, 1.0)
	var r := Rect2(roundf(160 - w * 0.5), roundf(38 - (1.0 - slide) * 90.0), w, tall)
	CasMenu.panel(on, r)
	CasProps.icon(on, t.icon, r.position + Vector2(13, 9 if t.line == "" else tall * 0.5), CasArms.colour(t.icon) if CasArms.ALL.has(t.icon) or CasArms.THROWN.has(t.icon) else GOLD)
	SprFont.draw(on, t.text, r.position + Vector2(26, 6), GOLD, {"shadow": LINE})
	SprFont.draw(on, line, r.position + Vector2(26, 18), PALE)


static func _talk(on: CanvasItem, g: CasGame) -> void:
	var who := g.lines[0].get_slice("|", 0)
	var words := SprFont.wrap(g.lines[0].get_slice("|", 1), 276)
	var r := Rect2(12, 14, 296, 44)
	CasMenu.panel(on, r)
	var y := r.position.y + 7
	if who != "":
		on.draw_rect(Rect2(18, 6, SprFont.measure(who).x + 10, 13), LINE)
		on.draw_rect(Rect2(19, 7, SprFont.measure(who).x + 8, 11), Color("#8a2440"))
		SprFont.draw(on, who, Vector2(23, 9), Color("#fff6c8"))
		y += 1
	SprFont.draw(on, words, Vector2(22, y + (2 if who != "" else 4)), PALE, {"shown": g.line_t})
	if g.line_t >= words.length():
		SprFont.draw(on, "↓", Vector2(298, 47 + g.clock / 14 % 2), GOLD)
