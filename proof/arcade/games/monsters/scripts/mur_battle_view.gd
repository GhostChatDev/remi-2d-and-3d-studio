class_name MurBattleView
extends RefCounted
## Draws a battle: the place, both creatures, their plates with the bars, the notes of a song and the questions.
## It only reads MurBattle and changes nothing.

const TEXT_AREA := Rect2(0, 112, 240, 48)

var b: MurBattle


func _init(battle: MurBattle) -> void:
	b = battle


func paint(c: CanvasItem) -> void:
	c.draw_texture(MurBackdrop.field(b.look), Vector2.ZERO)
	if b._now.get("id", "") in ["evolve", "evolved"]:
		_paint_growing(c)
	else:
		for who: int in [1, 0]:
			_paint_beast(c, who)
		MurFx.paint(c, b, b._now, b._t)
		for who in 2:
			if not b._seen[who].is_empty() and b._seen[who].in > 6:
				_paint_plate(c, who)
	_paint_notes(c)
	MurUi.panel(c, TEXT_AREA)
	if b.ask == "":
		var left := int(b._typed)
		for n in b._text.size():
			MurUi.text(c, 12, 122 + n * 15, b._text[n], MurUi.INK, clampi(left, 0, b._text[n].length()))
			left -= b._text[n].length()
	else:
		_paint_ask(c)


func _paint_beast(c: CanvasItem, who: int) -> void:
	var s := b._seen[who]
	if s.is_empty():
		return
	var place := MurBattle.FOE_AT if who == 1 else MurBattle.MY_AT
	var slide := 1.0 - float(s["in"]) / MurBattle.SLIDE_STEPS
	place.x += (110.0 if who == 1 else -110.0) * slide * slide
	var colour := Color.WHITE
	var frame := (b._frame / 28 + who) % 2 if s.status != "sleep" else (b._frame / 60) % 2
	var id: String = b._now.get("id", "")
	var mine: bool = b._now.get("who", -1) == who
	if s.gone > 0:
		if not mine or not id in ["recall", "fall"]:
			return
		if id == "fall":
			var down := b._t * 3.0
			var high := maxf(0.0, 64.0 - down)
			var t := MurCreatures.texture(s.kind, who == 0, 0)
			c.draw_texture_rect_region(t, Rect2(place + Vector2(0, down), Vector2(t.get_width(), high)), Rect2(0, 0, t.get_width(), high))
			return
		colour.a = maxf(0.0, 1.0 - b._t / 14.0)
	if id == "damage" and mine and b._t < 18:
		if (b._t / 3) % 2 == 1:
			return
		place.x += [2.0, -2.0][(b._t / 2) % 2]
	if id == "move" and mine:
		place += MurFx.lunge(b.game.book.rules.moves[b._now.move], b._t, who)
	if id == "caught" and who == 1:
		colour = colour.lerp(Color("#fff0a0"), 0.5 + 0.5 * sin(b._t * 0.4))
	if s.status != "" and id == "ache" and mine:
		colour = MurUi.STATUS[s.status].lightened(0.3)
	c.draw_texture(MurCreatures.texture(s.kind, who == 0, frame), place.round(), colour)


## Name, level, status and bars of one side.
func _paint_plate(c: CanvasItem, who: int) -> void:
	var s := b._seen[who]
	if s.gone > 0 and b._now.get("id", "") != "fall":
		return
	var r := Rect2(6, 10, 112, 30) if who == 1 else Rect2(124, 70, 112, 40)
	MurUi.panel(c, r)
	var x := r.position.x + 8
	var y := r.position.y + 5
	MurUi.text(c, x, y, b._plain(s.kind))
	MurUi.text_right(c, r.end.x - 7, y, "%s%d" % [b._ui("level"), s.level])
	if s.status != "":
		MurUi.tag(c, x, y + 11, b._ui("st_" + s.status), MurUi.STATUS[s.status])
	MurUi.health(c, Rect2(x + 30, y + 14, 66, 3), s.hp, s.max)
	if who == 0:
		MurUi.text_right(c, r.end.x - 7, y + 20, "%d/%d" % [ceili(s.hp), s.max])
		MurUi.bar(c, Rect2(x + 1, r.end.y - 6, 95, 1), s.exp, Color("#48a0d8"))
	elif b.fight.wild:
		_paint_mood(c, Vector2(r.end.x + 2, r.position.y + 6))
	else:
		for n in b.fight.sides[1].party.size():
			c.draw_rect(Rect2(x + n * 7, r.end.y + 1, 5, 4), MurUi.DARK)
			c.draw_rect(Rect2(x + n * 7 + 1, r.end.y + 2, 3, 2), Color("#58b04c") if b.fight.sides[1].party[n].alive() else MurUi.FAINT)


## A small picture of the mood: zigzag for restless, a drop for gloomy, an eye for wary.
func _paint_mood(c: CanvasItem, p: Vector2) -> void:
	var rows: Array = {"restless": ["...##..", "..##...", ".#####.", "...##..", "..##...", ".##...."], "gloomy": ["...#...", "..###..", ".#####.", ".#####.", ".#####.", "..###.."],
		"wary": ["..###..", ".#...#.", "#..#..#", "#..#..#", ".#...#.", "..###.."]}.get(b.fight.mood, [])
	c.draw_rect(Rect2(p, Vector2(13, 12)), MurUi.DARK)
	c.draw_rect(Rect2(p + Vector2(1, 1), Vector2(11, 10)), MurUi.PAPER)
	var ink: Color = {"restless": Color("#d8782c"), "gloomy": Color("#3c70c0"), "wary": Color("#7c3c8c")}.get(b.fight.mood, MurUi.INK)
	for y in rows.size():
		for x in 7:
			if rows[y][x] == "#":
				c.draw_rect(Rect2(p + Vector2(3 + x, 3 + y), Vector2.ONE), ink)


## The four notes of a song over the wild creature.
func _paint_notes(c: CanvasItem) -> void:
	if not (b._now.get("id", "") in ["sing", "note", "not_caught", "caught", "trust"] or (b.fight.soothe and b.ask != "")):
		return
	for n in MonBattle.NOTES:
		var p := Vector2(158 + n * 15, 4 + (2 if (b._frame / 8 + n) % 4 == 0 else 0))
		var known := n < b._notes.size()
		var ink: Color = (Color("#ffd848") if b._notes[n] else Color("#a04050")) if known else Color(1, 1, 1, 0.45)
		c.draw_rect(Rect2(p + Vector2(3, -1), Vector2(6, 11)), MurUi.DARK)
		c.draw_rect(Rect2(p + Vector2(0, 5), Vector2(6, 6)), MurUi.DARK)
		c.draw_rect(Rect2(p + Vector2(4, 0), Vector2(1, 8)), ink)
		c.draw_rect(Rect2(p + Vector2(5, 0), Vector2(3, 3)), ink)
		c.draw_rect(Rect2(p + Vector2(1, 6), Vector2(4, 4)), ink)


func _paint_growing(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 240, 112), Color(MurUi.DARK, 0.82))
	var place := Vector2(88, 26)
	var done: bool = b._now.id == "evolved"
	var speed := maxi(2, 16 - b._t / 10)
	var kind: String = b._now.kind if done or (b._t > 30 and (b._t / speed) % 2 == 1) else b._now.from
	for n in 10:
		var turn := n * TAU / 10 + b._t * 0.03
		var far := 34.0 + 6.0 * sin(b._t * 0.1 + n) if not done else 34.0 + b._t * 2.0
		c.draw_rect(Rect2((Vector2(120, 58) + Vector2.from_angle(turn) * far).round(), Vector2(2, 2)), Color("#ffe890"))
	var white := 0.0 if done and b._t > 20 else (minf(b._t / 30.0, 1.0) if not done else 1.0 - b._t / 20.0)
	c.draw_texture(MurCreatures.texture(kind), place)
	if white > 0.0:
		c.draw_texture(MurFx.shape_of(kind), place, Color(1, 0.97, 0.85, white))


func _paint_ask(c: CanvasItem) -> void:
	var list := b.options()
	var n: int = b.at[b.ask]
	match b.ask:
		"main":
			var words := MurFont.wrap(b._ui("what_now", [b._plain(b._seen[0].kind)]), 84)
			for i in words.size():
				MurUi.text(c, 12, 122 + i * 14, words[i])
			MurUi.panel(c, Rect2(98, 112, 142, 48))
			for i in list.size():
				var p := Vector2(114 + (i % 3) * 42, 122 + (i / 3) * 17)
				var grey: bool = (list[i] == "sing" and not b.fight.wild) or (list[i] == "run" and (not b.fight.wild or b.fight.soothe))
				MurUi.text(c, p.x, p.y, b._ui(list[i]), MurUi.FAINT if grey else MurUi.INK)
				if i == n:
					MurUi.hand(c, p.x - 8, p.y, b._frame)
		"moves":
			MurUi.panel(c, Rect2(156, 112, 84, 48))
			for i in list.size():
				var p := Vector2(17 + (i % 2) * 70, 122 + (i / 2) * 17)
				MurUi.text(c, p.x, p.y, b.game.book.name_of("move", list[i]))
				if i == n:
					MurUi.hand(c, p.x - 8, p.y, b._frame)
			var m: Dictionary = b.game.book.rules.moves[list[n]]
			MurUi.tag(c, 164, 119, b.game.book.name_of("type", m.type), MurUi.TYPES[m.type])
			var power := "%s %d" % [b._ui("power"), int(m.power)] if int(m.power) > 0 else b._ui("state")
			MurUi.text(c, 164, 132, power)
			MurUi.text(c, 164, 144, "%s %d/%d" % [b._ui("breath"), b.fight.sides[0].beast().moves[n].breath, int(m.breath)])
			var quarters := b.game.book.rules.effect(m.type, b.fight.sides[1].beast().types())
			if int(m.power) > 0 and quarters != MonData.EVEN:
				MurUi.text(c, 226, 120, ">" if quarters > MonData.EVEN else "<", Color("#48a04c") if quarters > MonData.EVEN else Color("#c8402c"))
		_:
			MurUi.text(c, 12, 118, b._ui("song_pick" if b.ask == "songs" else "reed_pick"), MurUi.GOLD)
			var group := "song" if b.ask == "songs" else "item"
			for i in list.size():
				MurUi.text(c, 104, 118 + i * 12, b.game.book.name_of(group, list[i]))
				if i == n:
					MurUi.hand(c, 94, 118 + i * 12, b._frame)
			var hint := MurFont.wrap(b.game.book.name_of(group, list[n], 1), 84)
			for i in mini(2, hint.size()):
				MurUi.text(c, 12, 132 + i * 11, hint[i])
