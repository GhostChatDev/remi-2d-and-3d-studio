class_name ArnPages
extends Control
## The flat part of everything that is not a fight: the title, the choice of characters, story pages, how to play, results.

const CELL: float = 118.0
const BARS: Array[String] = ["power", "reach", "speed", "tricks"]

var main: ArnMain
var t: int = 0
var typed: float = 0.0                ## letters of the story shown
var fade: float = 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func step() -> void:
	t += 1
	typed += 1.1
	queue_redraw()


func _draw() -> void:
	match main.screen:
		ArnMain.Screen.TITLE:
			if main.over == "title":
				_title()
		ArnMain.Screen.SELECT:
			_select()
		ArnMain.Screen.STORY, ArnMain.Screen.ENDING:
			_story()
	if main.over == "how":
		_how()
	elif main.over == "result":
		_result()
	if main.waiting_for != "":
		_ask_key()


func _title() -> void:
	draw_polygon([Vector2(0, 0), Vector2(size.x * 0.50, 0), Vector2(size.x * 0.36, size.y), Vector2(0, size.y)], [Color(ArnStyle.INK, 0.93), Color(ArnStyle.INK, 0.35), Color(ArnStyle.INK, 0.35), Color(ArnStyle.INK, 0.93)])
	var k: float = ArnStyle.arrive(t / 26.0)
	var x: float = 80.0 - (1.0 - k) * 160.0
	ArnStyle.lantern(self, Vector2(x + 34, 118), 44.0, ArnStyle.LAMP, 0.9 + 0.1 * sin(t * 0.09))
	ArnStyle.text(self, Vector2(x + 96, 112), "LAST", 78, Color(ArnStyle.PAPER, k), -1, true, 16)
	ArnStyle.text(self, Vector2(x + 96, 186), "LANTERN", 78, Color(ArnStyle.LAMP, k), -1, true, 16)
	ArnStyle.text(self, Vector2(x + 98, 220), "Four fighters. One flame. A very long night.", 20, Color(ArnStyle.PAPER, k), -1, false, 5)
	var d: Dictionary = ArnSave.data
	var lines: Array[String] = []
	for id in ArnCast.PLAYABLE:
		if d.best.has(id):
			var b: Dictionary = d.best[id]
			@warning_ignore("integer_division")
			lines.append("%s  level %d, %d %s, %d:%02d" % [ArnCast.data(id).name.get_slice(" ", 0), b.level, b.tries, "try" if int(b.tries) == 1 else "tries", int(b.seconds) / 60, int(b.seconds) % 60])
	if d.longest > 1:
		lines.append("Longest combo  %d hits" % d.longest)
	for i in lines.size():
		ArnStyle.text(self, Vector2(size.x - 40, size.y - 30 - (lines.size() - 1 - i) * 26), lines[i], 18, ArnStyle.PAPER, 1, false, 6)
	if not lines.is_empty():
		ArnStyle.text(self, Vector2(size.x - 40, size.y - 30 - lines.size() * 26), "THE LANTERN WAS LIT BY", 17, ArnStyle.LAMP, 1, true, 6)


func cell(i: int) -> Rect2:
	var all: float = 5 * (CELL + 14)
	return Rect2(size.x * 0.5 - all * 0.5 + i * (CELL + 14) + 7, size.y - CELL - 34, CELL, CELL)


func _select() -> void:
	draw_polygon([Vector2(0, size.y * 0.62), Vector2(size.x, size.y * 0.62), Vector2(size.x, size.y), Vector2(0, size.y)], [Color(ArnStyle.INK, 0), Color(ArnStyle.INK, 0), Color(ArnStyle.INK, 0.94), Color(ArnStyle.INK, 0.94)])
	var words: String = {"ladder": "WHO CARRIES THE FLAME?", "versus": "TWO PLAYERS", "cpu": "CHOOSE TWO", "online": "BOTH CHOOSE", "practice": "CHOOSE TWO"}[main.mode]
	ArnStyle.text(self, Vector2(size.x * 0.5, 60), words, 42, ArnStyle.PAPER, 0, true, 12)
	for spot in 2:
		if spot == 1 and main.mode == "ladder" or not main.is_seen(spot):
			continue
		_card(spot)
	for i in 5:
		var r := cell(i)
		var tone: Color = ArnCast.color(ArnCast.PLAYABLE[i]) if i < 4 else ArnStyle.SOFT
		draw_rect(r.grow(5), ArnStyle.INK)
		draw_rect(r, tone.darkened(0.62))
		if i < 4:
			draw_texture_rect(main.face(ArnCast.PLAYABLE[i]), r, false)
			ArnStyle.text(self, Vector2(r.get_center().x, r.end.y - 6), ArnCast.data(ArnCast.PLAYABLE[i]).name.get_slice(" ", 0), 19, ArnStyle.PAPER, 0, true, 7)
			if ArnSave.data.ended.has(ArnCast.PLAYABLE[i]):
				ArnStyle.lantern(self, r.position + Vector2(17, 18), 10.0, ArnStyle.LAMP, 1.0)
		else:
			ArnStyle.text(self, r.get_center() + Vector2(0, 28), "?", 76, ArnStyle.PAPER, 0, true, 10)
			ArnStyle.text(self, Vector2(r.get_center().x, r.end.y - 6), "Anyone", 19, ArnStyle.PAPER, 0, true, 7)
	for spot in 2:
		if not main.is_seen(spot):
			continue
		var r := cell(main.cursor[spot]).grow(3 + (0.0 if main.picked[spot] >= 0 else 2.5 * sin(t * 0.15)))
		if main.cursor[0] == main.cursor[1] and spot == 1:
			r = r.grow(6)
		var tone: Color = ArnStyle.HOT if spot == 0 else ArnStyle.COOL
		draw_rect(r, tone, false, 5.0)
		var tag := Rect2(r.position + Vector2(0 if spot == 0 else r.size.x - 46, -24), Vector2(46, 24))
		draw_rect(tag, tone)
		ArnStyle.text(self, tag.get_center() + Vector2(0, 7), ("P1" if main.mode != "online" else "YOU" if main.meet.net != null and main.meet.net.side == spot else "THEY") if spot == 0 or main.mode == "online" else ("P2" if main.mode == "versus" else "CPU" if main.mode == "cpu" else "2"), 18, ArnStyle.INK, 0, true)


const CARD_WIDE: float = 400.0
const CARD_DARK: float = 0.80         ## at the outer side; it has to hold white letters before a white sun


func _card(spot: int) -> void:
	var i: int = main.cursor[spot]
	var side: int = -1 if spot == 0 else 1
	var outer: float = 0.0 if spot == 0 else size.x
	var full: float = outer - side * CARD_WIDE * 0.70
	var inner: float = outer - side * CARD_WIDE
	var bottom: float = 470.0 if i < 4 else 190.0
	var dark := Color(ArnStyle.INK, CARD_DARK)
	var clear := Color(ArnStyle.INK, 0.0)
	draw_rect(Rect2(minf(outer, full), 96, absf(full - outer), bottom - 96), dark)
	draw_polygon([Vector2(full, 96), Vector2(inner, 96), Vector2(inner, bottom), Vector2(full, bottom)], [dark, clear, clear, dark])
	var x: float = 48.0 if spot == 0 else size.x - 48.0
	var s: float = -side
	if i >= 4:
		ArnStyle.text(self, Vector2(x, 150), "Anyone", 46, ArnStyle.PAPER, side, true, 11)
		return
	var id: String = ArnCast.PLAYABLE[i]
	var c: FightData = ArnCast.data(id)
	ArnStyle.text(self, Vector2(x, 150), c.name, 44, ArnStyle.PAPER, side, true, 11)
	draw_rect(Rect2(x if spot == 0 else x - 250, 160, 250, 4), ArnCast.color(id))
	ArnStyle.text(self, Vector2(x, 190), c.style, 21, ArnCast.color(id).lightened(0.35), side, false, 6)
	ArnStyle.block(self, Vector2(x, 220), c.line, 17, ArnStyle.PAPER, 270, side)
	for n in 4:
		var y: float = 318.0 + n * 25
		ArnStyle.text(self, Vector2(x, y), BARS[n], 17, ArnStyle.PAPER, side, false, 5)
		for u in 5:
			var r := Rect2(x + s * (72 + u * 23) - (0 if spot == 0 else 19), y - 11, 19, 10)
			ArnStyle.plate(self, r, 4, ArnStyle.INK, ArnStyle.INK)
			if u < ArnCast.STARS[id][n]:
				ArnStyle.plate(self, r.grow(-1.5), 4, ArnCast.color(id).lightened(0.2), ArnCast.color(id).darkened(0.1))
	if main.picked[spot] >= 0:
		ArnStyle.text(self, Vector2(x, 446), "READY", 34, ArnStyle.LAMP, side, true, 9)


func _story() -> void:
	var bar: float = 74.0
	draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
	draw_rect(Rect2(0, size.y - 190, size.x, 190), Color(0, 0, 0, 0.88))
	draw_polygon([Vector2(0, size.y - 250), Vector2(size.x, size.y - 250), Vector2(size.x, size.y - 190), Vector2(0, size.y - 190)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.88)])
	if main.pages.is_empty():
		return
	var page: Dictionary = main.pages[main.page]
	if page.has("head"):
		ArnStyle.text(self, Vector2(size.x * 0.5, 48), page.head, 26, ArnStyle.LAMP, 0, true)
	var x: float = size.x * 0.5 - 400
	var y: float = size.y - 138
	if page.has("who"):
		ArnStyle.text(self, Vector2(x, y - 14), page.who, 27, page.tone.lightened(0.25), -1, true, 6)
		y += 26
	var left: int = int(typed)
	for line in ArnStyle.lines_of(page.text, 25, 800):
		if left <= 0:
			break
		ArnStyle.text(self, Vector2(x, y), line.substr(0, left), 25, ArnStyle.PAPER)
		left -= line.length()
		y += 35
	if left > 0 and t % 50 < 34:
		ArnStyle.text(self, Vector2(size.x - 60, size.y - 26), "go on", 19, ArnStyle.LAMP, 1, true)
	ArnStyle.text(self, Vector2(60, size.y - 26), "%d / %d" % [main.page + 1, main.pages.size()], 17, ArnStyle.SOFT)


func story_done() -> bool:
	return main.pages.is_empty() or typed >= main.pages[main.page].text.length() + 2


func _how() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(ArnStyle.INK, 0.90))
	var x: float = size.x * 0.5 - 560
	ArnStyle.text(self, Vector2(x, 74), "HOW TO PLAY", 46, ArnStyle.LAMP, -1, true, 10)
	var y: float = 122.0
	for row: Array in [
		["1", "2", "3", "4"], ["LP", "Left hand"], ["RP", "Right hand"], ["LK", "Left leg"], ["RK", "Right leg"], ["AUX1", "Light the lantern"], ["AUX2", "Super, with a full bar"]]:
		if row.size() == 4:
			continue
		ArnStyle.button(self, Vector2(x + 14, y), 15, row[0])
		ArnStyle.text(self, Vector2(x + 42, y + 7), row[1], 21, ArnStyle.PAPER)
		ArnStyle.text(self, Vector2(x + 292, y + 7), "%s   %s" % [ArnPad.label(ArnPad.binding(0, ["lp", "rp", "lk", "rk", "lamp", "super"][FightInput.NAMES.keys().find(row[0])])), ArnPad.label(ArnPad.binding(2, ["lp", "rp", "lk", "rk", "lamp", "super"][FightInput.NAMES.keys().find(row[0])]))], 19, ArnStyle.SOFT)
		y += 37
	var tips: Array[Array] = [
		["Guard", "Stand still or hold back against high and middle blows. Crouch against low ones. Nothing guards a throw."],
		["Side step", "Tap up or down: straight blows miss. Wide swings catch you."],
		["Run and dash", "Tap forward twice, hold the second to run. Back twice hops away."],
		["Punish", "A blow that was guarded or missed leaves its owner open. Hit back at once."],
		["Launch", "Some blows throw the other one up. Keep hitting before the floor does."],
		["Lantern", "Once a round. Its blows burn through a guard and set marks. Press again to snuff it out in one great blow."],
		["Throws", "Both left or both right buttons. To break one, press the hand of that side as it takes hold; both hands against the great ones."],
	]
	y = 122.0
	x += 500
	for tip in tips:
		ArnStyle.text(self, Vector2(x, y + 6), tip[0], 22, ArnStyle.LAMP, -1, true)
		y += ArnStyle.block(self, Vector2(x + 180, y + 6), tip[1], 19, ArnStyle.PAPER, 460) + 13
	var z: float = 390.0
	x -= 500
	ArnStyle.text(self, Vector2(x, z), "Player 1:  W A S D and the keys above", 19, ArnStyle.PAPER)
	ArnStyle.text(self, Vector2(x, z + 28), "Player 2:  arrows and the number block", 19, ArnStyle.PAPER)
	ArnStyle.text(self, Vector2(x, z + 56), "Pads work too, one for each", 19, ArnStyle.PAPER)
	ArnStyle.text(self, Vector2(x, z + 98), "Empty the other bar before the lamp in the", 19, ArnStyle.SOFT)
	ArnStyle.text(self, Vector2(x, z + 124), "middle counts to zero. First to %d rounds wins." % ArnSave.data.rounds, 19, ArnStyle.SOFT)
	ArnStyle.text(self, Vector2(size.x * 0.5, size.y - 34), "any button goes back", 19, ArnStyle.LAMP, 0, true)


func _result() -> void:
	var r: Dictionary = main.result
	draw_rect(Rect2(Vector2.ZERO, size), Color(ArnStyle.INK, 0.5))
	ArnStyle.text(self, Vector2(size.x * 0.5, 130), r.title, 62, r.tone, 0, true, 16)
	for i in r.lines.size():
		ArnStyle.text(self, Vector2(size.x * 0.5, 176 + i * 30), r.lines[i], 22, ArnStyle.PAPER, 0, false, 6)


func _ask_key() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(ArnStyle.INK, 0.72))
	ArnStyle.text(self, size * 0.5, "Press the new %s for" % ("button" if main.keys_for == 2 else "key"), 30, ArnStyle.PAPER, 0, true)
	ArnStyle.text(self, size * 0.5 + Vector2(0, 52), ArnPad.LABELS[main.waiting_for], 40, ArnStyle.LAMP, 0, true)
	ArnStyle.text(self, size * 0.5 + Vector2(0, 100), "Escape leaves it as it is", 19, ArnStyle.SOFT, 0)
