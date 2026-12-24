class_name BlaScreens
extends RefCounted
## Everything drawn over the world: bars, counter, menus, map, cards, results. Only reads the game.

const INK: Color = Color("#f8f0e0")
const SOFT: Color = Color("#a89cc0")
const GOLD: Color = Color("#ffd86a")
const FIRE: Color = Color("#ff8a3c")
const NIGHT: Color = Color("#140e22")
const RED: Color = Color("#ff5a6c")
const WORD_Y: float = 34.0           # px, a short word while playing: over the heads
const NAME_BOX: Rect2 = Rect2(0, 28, 320, 29)      # px, the name of a stage at its start
const COUNT_Y: float = 50.0          # px, the line on which the counter stands
const POP: int = 5                   # steps the number is bigger after a hit
const LETTER: Dictionary = {"S": "gold", "A": "fire", "B": "rose", "C": "ice", "D": "steel"}


static func draw(g: BlaGame, c: Node2D) -> void:
	match g.mode:
		BlaGame.Mode.TITLE: _title(g, c)
		BlaGame.Mode.HOW: _how(g, c)
		BlaGame.Mode.SETTINGS:
			_shade(c, 0.6)
			_settings(g, c)
		BlaGame.Mode.MAP: _map(g, c)
		BlaGame.Mode.TRIALS: _trials(g, c)
		BlaGame.Mode.ENDING: _ending(g, c)
		BlaGame.Mode.TALK:
			if g.stage == null:
				_map(g, c) if not g.save.data.won or g.view.world.get_child_count() == 0 else null
			g.talk.draw(c)
		_:
			_play(g, c)
			match g.mode:
				BlaGame.Mode.PAUSE:
					_shade(c, 0.65)
					_settings(g, c)
				BlaGame.Mode.CARD: _card(g, c)
				BlaGame.Mode.RESULT: _result(g, c)
				BlaGame.Mode.OVER: _over(g, c)
	if g.word_left > 0 and g.mode != BlaGame.Mode.TALK:
		var k := minf((80 - g.word_left) / 6.0, 1.0)
		var y := WORD_Y if g.mode == BlaGame.Mode.PLAY else 158.0
		_ribbon(c, y - 4, 17, (SprFont.measure(g.word).x * 0.5 + 10) * k, 0.8 if g.word_left > 8 else 0.4)
		SprFont.draw(c, g.word, Vector2(160, y + 1), GOLD, {"align": 0.5, "shadow": Color.BLACK})
	if g.wipe > 0:
		_wipe(c, g.wipe)


## A dark band behind words in the middle, only as wide as they need, with soft ends: what is beside it stays to be seen.
static func _ribbon(c: Node2D, y: float, high: float, half: float, much: float) -> void:
	c.draw_rect(Rect2(160 - half, y, half * 2, high), Color(NIGHT, much))
	for i in 5:
		for side: float in [160 - half - 4 - i * 4, 160 + half + i * 4]:
			c.draw_rect(Rect2(side, y, 4, high), Color(NIGHT, much * (5 - i) / 6.0))


## Slanted bars that close and open.
static func _wipe(c: Node2D, left: int) -> void:
	var k := clampf(1.0 - absf(left - 15.0) / 13.0, 0.0, 1.0)
	for i in 8:
		var high := 23.0
		var wide := 380.0 * clampf(k * 1.6 - i * 0.07, 0.0, 1.0)
		var x := -30.0 if left > 15 else 350.0 - wide
		c.draw_colored_polygon([Vector2(x, i * high), Vector2(x + wide, i * high), Vector2(x + wide - 12, (i + 1) * high), Vector2(x - 12, (i + 1) * high)], NIGHT) if wide > 1.0 else null
		if wide > 1.0 and k < 1.0:
			c.draw_rect(Rect2(x + (wide - 6 if left > 15 else -6.0), i * high, 4, high), FIRE)


static func _shade(c: Node2D, much: float) -> void:
	c.draw_rect(Rect2(0, 0, 320, 180), Color(0.05, 0.03, 0.1, much))


static func _text(c: Node2D, text: String, at: Vector2, colour: Color = INK, align: float = 0.0) -> void:
	SprFont.draw(c, text, at, colour, {"align": align, "shadow": Color(0.05, 0.02, 0.08)})


static func _small(c: Node2D, text: String, at: Vector2, colour: Color = SOFT, align: float = 0.0) -> void:
	SprFont.draw(c, text, at, colour, {"align": align, "small": true, "shadow": Color(0.05, 0.02, 0.08)})


static func _row(c: Node2D, text: String, at: Vector2, on: bool, steps: int, align: float = 0.0) -> void:
	if on:
		var wide := SprFont.measure(text).x
		var x := at.x - wide * align
		c.draw_colored_polygon([Vector2(x - 12 + sin(steps * 0.15), at.y), Vector2(x - 5 + sin(steps * 0.15), at.y + 3.5), Vector2(x - 12 + sin(steps * 0.15), at.y + 7)], FIRE)
	_text(c, text, at, GOLD if on else INK, align)


static func _title(g: BlaGame, c: Node2D) -> void:
	for i in 12:                          # the dark side of the picture, for the letters
		c.draw_rect(Rect2(i * 12, 0, 12, 180), Color(NIGHT, 0.8 - i * 0.065))
	SprBig.text(c, "EMBERLINE", Vector2(160, 14), 4, "fire")
	_small(c, "A COURIER, A SCARF, A VERY FAST BLADE", Vector2(160, 58), INK, 0.5)
	for i in BlaGame.TITLE_ROWS.size():
		var text := BlaGame.TITLE_ROWS[i]
		if i == 0 and not g.save.data.wardens.is_empty():
			text = "GO ON"
		if i == 4 and g.row == 4 and g._sure:
			text = "FORGET ALL? PRESS AGAIN"
		_row(c, text, Vector2(28, 80 + i * 13), i == g.row, g.steps)
	_small(c, "%s MOVE   %s CHOOSE   %s LEAVE" % [BlaKeys.of("move"), BlaKeys.of("jump"), BlaKeys.of("pause")], Vector2(16, 169), SOFT)


static func _how(g: BlaGame, c: Node2D) -> void:
	_shade(c, 0.82)
	_text(c, "HOW TO PLAY", Vector2(160, 8), GOLD, 0.5)
	var k := BlaKeys.of
	var lines: Array = [[k.call("move"), "RUN. DOWN + JUMP: THROUGH A PLANK"], [k.call("jump"), "JUMP. AT A WALL: KICK OFF AND CLIMB"], [k.call("dash"), "DASH. JUMP OUT OF IT TO KEEP THE SPEED"],
		[k.call("blade"), "CUT, UP TO THREE IN A ROW, IN THE AIR TOO"], ["UP + " + k.call("blade"), "RISING CUT: LIFTS A FOE. JUMP AND GO ON"], ["HOLD " + k.call("blade"), "THEN LET GO: THE GREAT SLASH"],
		["DASH, " + k.call("blade"), "DASH CUT: THROUGH A LINE OF FOES"], [k.call("shot"), "EMBER DART. HOLD FOR A LANCE"], ["YOUR BLADE", "CUTS SHOTS OUT OF THE AIR"], ["!", "A FOE THAT BLINKS WILL STRIKE. DASH OR CUT FIRST"]]
	for i in lines.size():
		_small(c, lines[i][0], Vector2(92, 26 + i * 11), GOLD, 1.0)
		_small(c, lines[i][1], Vector2(102, 26 + i * 11), INK)
	_small(c, "EACH WARDEN LEAVES YOU A SKILL. EACH SKILL BREAKS ANOTHER WARDEN OPEN.", Vector2(160, 141), FIRE, 0.5)
	_small(c, "LAMP POSTS KEEP YOUR PLACE. THREE LIVES A STAGE. THE TRIALS TEACH IT ALL.", Vector2(160, 150), SOFT, 0.5)
	_text(c, k.call("jump") + ": BACK", Vector2(160, 164), INK, 0.5)


static func _settings(g: BlaGame, c: Node2D) -> void:
	_text(c, "PAUSE" if g.mode == BlaGame.Mode.PAUSE else "SETTINGS", Vector2(160, 22), GOLD, 0.5)
	var rows := g.rows()
	for i in rows.size():
		var text := rows[i]
		var y := (46 if g.mode == BlaGame.Mode.PAUSE else 62) + i * 15
		if i == 4 and g.trial != null:
			text = "BACK TO THE TRIALS"
		if i == 3:
			text += ": ON" if g.save.data.calm else ": OFF"
		_row(c, text, Vector2(102, y), i == g.row, g.steps)
		if i in [1, 2]:
			var much: float = g.save.data.music if i == 1 else g.save.data.sfx
			for n in 10:
				c.draw_rect(Rect2(162 + n * 6, y, 4, 7), FIRE if n < roundi(much * 10.0) else Color("#40345c"))
	if g.mode == BlaGame.Mode.PAUSE and g.trial == null:
		var y := 142
		var skills: Array = g.save.skills()
		for i in 3:
			var id: String = BlaFeel.SKILLS[i]
			var has: bool = id in skills
			_small(c, BlaGame.SKILL_CARDS[id][0] if has else "? ? ?", Vector2(66, y + i * 9), GOLD if has else Color("#584a70"))
			_small(c, BlaGame.SKILL_CARDS[id][1] if has else "A WARDEN HAS IT", Vector2(144, y + i * 9), INK if has else Color("#584a70"))


static func _map(g: BlaGame, c: Node2D) -> void:
	c.draw_rect(Rect2(0, 0, 320, 180), NIGHT)
	for i in 60:
		c.draw_rect(Rect2((i * 97) % 320, (i * 53) % 180, 1, 1), Color(1, 1, 1, 0.25 + 0.25 * sin(g.steps * 0.03 + i)))
	_text(c, "WHERE TO, COURIER?", Vector2(160, 7), GOLD, 0.5)
	for i in 4:
		var id := g.stage_id(i)
		var open := g.open(id)
		var beaten: bool = id in g.save.data.wardens
		var on := i == g.pick
		var lift := 5 if on else 0
		var r := Rect2(8 + i * 77, 26 - lift, 73, 92)
		c.draw_rect(r.grow(3 if on else 1), FIRE if on else Color("#40345c"))
		c.draw_rect(r, NIGHT)
		var far := BlaPlace.picture(id)
		for l in 4:                       # a window into the place
			c.draw_texture_rect_region(far, r, Rect2(40 + l * 14 + (g.steps * 0.1 * l if on else 0.0), l * BlaPlace.HIGH + 60, 73, 92), Color.WHITE if open else Color(0.25, 0.22, 0.35))
		var boss: String = BlaStages.ALL[id].boss
		var art := SprSheet.open("res://games/blade/art/" + boss)
		if open:
			art.draw(c, "idle", "loop", fmod(g.steps / 48.0, 1.0) if on else 0.0, r.position + Vector2(36, 88), true, Color(0.35, 0.3, 0.5) if beaten else Color.WHITE)
		else:
			_text(c, "?", r.position + Vector2(36, 44), SOFT, 0.5)
		if beaten:
			SprBig.text(c, g.save.data.best.get(id, {"letter": "D"}).letter, r.position + Vector2(60, 3), 2, LETTER[g.save.data.best.get(id, {"letter": "D"}).letter])
		if id in g.save.data.lamps:
			c.draw_texture(BlaPaint.texture("lamp"), r.position + Vector2(3, 3))
	var id := g.stage_id(g.pick)
	var s: Dictionary = BlaStages.ALL[id]
	_text(c, s.name if g.open(id) else "THE TOWER IS SHUT", Vector2(160, 128), INK, 0.5)
	_small(c, s.line if g.open(id) else "BRING THREE SPARKS", Vector2(160, 140), SOFT, 0.5)
	var best: Dictionary = g.save.data.best.get(id, {})
	if not best.is_empty():
		_small(c, "BEST %s  %s" % [best.letter, BlaRank.clock(best.time)], Vector2(160, 149), GOLD, 0.5)
	elif id != "dusk":
		_small(c, "WARDEN: " + BlaBoss.ALL[s.boss].name, Vector2(160, 149), FIRE, 0.5)
	if g.mode == BlaGame.Mode.MAP:
		_small(c, "%s CHOOSE    %s TITLE" % [BlaKeys.of("jump"), BlaKeys.of("pause")], Vector2(160, 171), SOFT, 0.5)


static func _trials(g: BlaGame, c: Node2D) -> void:
	c.draw_rect(Rect2(0, 0, 320, 180), NIGHT)
	_text(c, "TRIALS", Vector2(160, 7), GOLD, 0.5)
	for i in BlaTrials.ALL.size():
		var t := BlaTrials.ALL[i]
		var at := Vector2(24 + (i / 5) * 152, 28 + (i % 5) * 18)
		var best: float = g.save.data.trials.get(t.id, -1.0)
		c.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(146, 16)), Color("#2c2448") if i == g.pick else Color("#1c1430"))
		_row(c, t.name, at + Vector2(8, 0), i == g.pick, g.steps)
		if best >= 0.0:
			_small(c, "%.1f" % best, at + Vector2(136, 2), GOLD if best <= t.gold else INK, 1.0)
	var t := BlaTrials.ALL[g.pick]
	_text(c, t.line, Vector2(160, 126), FIRE, 0.5)
	_small(c, t.tip, Vector2(160, 141), INK, 0.5)
	_small(c, "GOLD UNDER %.0f SECONDS" % t.gold, Vector2(160, 151), GOLD, 0.5)
	_small(c, "%s START    %s BACK" % [BlaKeys.of("jump"), BlaKeys.of("pause")], Vector2(160, 171), SOFT, 0.5)


static func _play(g: BlaGame, c: Node2D) -> void:
	if g.stage == null:
		return
	var h := g.stage.hero
	var n := h.feel.max_hp
	# health: a row of small flames in an iron frame
	var wide := n * 5 + 3
	c.draw_colored_polygon([Vector2(4, 5), Vector2(8 + wide, 5), Vector2(4 + wide, 17), Vector2(4, 17)], NIGHT)
	c.draw_polyline([Vector2(4, 5), Vector2(8 + wide, 5), Vector2(4 + wide, 17), Vector2(4, 17), Vector2(4, 5)], Color("#c8a050"), 1.0)
	for i in n:
		var x := 7.0 + i * 5
		var on := i < h.hp
		var tone := FIRE if h.hp > n / 3 else (RED if g.steps / 8 % 2 else GOLD)
		if not on:
			tone = INK if i < roundi(g.hp_meter.lost * n) else Color("#3a2c50")
		c.draw_colored_polygon([Vector2(x + 1.5, 7), Vector2(x + 4.5, 7), Vector2(x + 3, 15), Vector2(x, 15)], tone)
		if on:
			c.draw_rect(Rect2(x + 1, 8, 2, 2), Color("#fff0c0"))
	if g.trial == null:
		for i in g.lives:
			c.draw_texture(BlaPaint.texture("lamp"), Vector2(4 + i * 11, 20))
	var power := clampf(float(h.power) / BlaFeel.POWER, 0.0, 1.0)
	if power > 0.3:
		c.draw_rect(Rect2(40, 21, 34, 4), NIGHT)
		c.draw_rect(Rect2(41, 22, 32 * power, 2), GOLD if power < 1.0 or g.steps / 3 % 2 else Color.WHITE)
	_small(c, BlaRank.clock((g.trial.steps if g.trial != null else g.stage.clock) / 60.0), Vector2(315, 5), INK, 1.0)
	_counter(g, c)
	if is_instance_valid(g.stage.boss) and g.stage.boss.st != "dead":
		_boss(g, c)
	if g.trial != null:
		_trial(g, c)
	if g.mode == BlaGame.Mode.PLAY and g.steps < 130 and g.stage.clock < 135 and g.trial == null:
		var k := clampf(g.steps / 14.0, 0.0, 1.0) * clampf((130 - g.steps) / 14.0, 0.0, 1.0)
		var half := maxf(SprFont.measure(g.stage.data.name).x, SprFont.measure(g.stage.data.line, 1.0, true).x) * 0.5 + 8
		_ribbon(c, NAME_BOX.position.y, NAME_BOX.size.y * k, half, 0.8)
		if k >= 1.0:
			_text(c, g.stage.data.name, Vector2(160, NAME_BOX.position.y + 5), GOLD, 0.5)
			_small(c, g.stage.data.line, Vector2(160, NAME_BOX.position.y + 18), INK, 0.5)


## Where the parts of the counter stand, for any number: the feet of number and letter are on one line, the bar under it, the word
## under that. For POP steps after a hit the number is one size bigger and grows upwards only; the letter makes room to the left.
static func counter_places(hits: int, left: int) -> Dictionary:
	var size := 4 if left > BlaRank.GAP - POP else 3
	var number := _big_box(str(hits), size, 314.0)
	var letter := _big_box("S", 2, minf(_big_box(str(hits), 4, 314.0).position.x - 3.0, 278.0))
	return {"size": size, "number": number, "letter": letter, "bar": Rect2(letter.position.x, COUNT_Y + 2, 314.0 - letter.position.x, 3), "word": Rect2(298, COUNT_Y + 7, 16, 5)}


## The box of the strokes themselves: SprFont.HEIGHT rows, with 2 px round it (see SprBig).
static func _big_box(text: String, size: int, right: float) -> Rect2:
	var wide := SprBig.picture(text, size).get_size().x
	return Rect2(right - wide, COUNT_Y - SprFont.HEIGHT * size, wide, SprFont.HEIGHT * size)


static func _counter(g: BlaGame, c: Node2D) -> void:
	var r := g.rank
	if r.hits < 2 or g.stage.clock < 135:
		return
	var at := counter_places(r.hits, r.left)
	var letter := r.heat_letter()
	c.draw_rect((at.bar as Rect2).grow(1), NIGHT)
	c.draw_rect(Rect2(at.bar.position, Vector2(at.bar.size.x * r.left / BlaRank.GAP, 3)), GOLD)
	_big(c, letter, 2, at.letter, LETTER[letter])
	_big(c, str(r.hits), at.size, at.number, LETTER[letter])
	_small(c, "HITS", Vector2(315, COUNT_Y + 8), INK, 1.0)


static func _big(c: Node2D, text: String, size: int, box: Rect2, style: String) -> void:
	SprBig.text(c, text, box.position - Vector2(0, SprFont.ROOM * size + 2), size, style, 0.0)


static func _boss(g: BlaGame, c: Node2D) -> void:
	var b := g.stage.boss
	var part := g.boss_shown if b.st == "sleep" else g.boss_meter.part
	var r := Rect2(60, 168, 200, 5)
	SprBig.bar(c, r, part, 0.0 if b.st == "sleep" else g.boss_meter.lost, false, [RED if b.phase < 2 else FIRE, FIRE, INK, Color("#3a1a2c"), Color("#c8a050")])
	for p: Dictionary in (b.data.phases as Array).slice(1):
		c.draw_rect(Rect2(60 + 200 * float(p.from), 167, 1, 7), INK)
	_small(c, b.data.name, Vector2(55, 168), INK, 1.0)
	if b.open_rest > 0 and b.st == "dizzy" and g.steps / 6 % 2 == 0:
		_small(c, "OPEN!", Vector2(265, 168), GOLD)
	if b.st == "sleep" and g.boss_shown > 0.05:
		var k := clampf(g.boss_shown * 5.0, 0.0, 1.0)
		c.draw_rect(Rect2(0, 60, 320 * k, 46), Color(NIGHT, 0.85))
		c.draw_rect(Rect2(0, 60, 320 * k, 1), RED)
		c.draw_rect(Rect2(320 - 320 * k, 105, 320 * k, 1), RED)
		if k >= 1.0:
			SprBig.text(c, b.data.name, Vector2(160, 63), 3, "rose")
			_small(c, b.data.title, Vector2(160, 94), INK, 0.5)


static func _trial(g: BlaGame, c: Node2D) -> void:
	var t := g.trial
	c.draw_rect(Rect2(0, 158, 320, 22), Color(NIGHT, 0.88))
	_text(c, "%d. %s" % [t.i + 1, t.data.name], Vector2(5, 160), GOLD)
	_small(c, t.data.line.replace("SPECIAL", BlaKeys.of("special")).replace("BLADE", BlaKeys.of("blade")), Vector2(315, 161), INK, 1.0)
	_small(c, t.data.tip, Vector2(315, 171), SOFT, 1.0)
	if t.data.task != "flag":
		for i in mini(t.wanted, 16):
			c.draw_rect(Rect2(6 + i * 6, 171, 4, 5), GOLD if i < t.count else Color("#40345c"))
	else:
		var at := t.stage.map.spawn("F") - Vector2(ActWorld.view().position)
		c.draw_rect(Rect2(at + Vector2(-1, -28), Vector2(2, 28)), INK)
		c.draw_colored_polygon([at + Vector2(1, -28), at + Vector2(16, -23 + sin(g.steps * 0.12) * 2.0), at + Vector2(1, -17)], FIRE)


static func _card(g: BlaGame, c: Node2D) -> void:
	_shade(c, 0.75)
	var k := clampf(g.steps / 16.0, 0.0, 1.0)
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0 + g.steps * 0.006)
		c.draw_colored_polygon([Vector2(160, 84), Vector2(160, 84) + way.rotated(-0.09) * 230.0 * k, Vector2(160, 84) + way.rotated(0.09) * 230.0 * k], Color(FIRE, 0.12))
	_small(c, "A SKILL IS WON", Vector2(160, 40), INK, 0.5)
	SprBig.text(c, g.card[0], Vector2(160, 56), 3, "gold")
	_text(c, (g.card[1] as String).replace("SPECIAL BUTTON", "PRESS " + BlaKeys.of("special")).replace("BLADE", BlaKeys.of("blade")), Vector2(160, 98), FIRE, 0.5)
	_small(c, g.card[2], Vector2(160, 116), INK, 0.5)
	if g.steps > 40 and g.steps / 20 % 2 == 0:
		_small(c, BlaKeys.of("jump") + ": GO ON", Vector2(160, 150), SOFT, 0.5)


static func _result(g: BlaGame, c: Node2D) -> void:
	_shade(c, 0.78)
	var r := g.result
	_text(c, BlaStages.ALL[r.id].name, Vector2(160, 12), GOLD, 0.5)
	var rows: Array = [["TIME", BlaRank.clock(r.seconds), r.time], ["DAMAGE", str(r.hurt), r.damage], ["FOES", "%d OF %d" % [r.down, r.foes_all], r.foes], ["STYLE", "%d HITS IN A ROW" % r.hits, r.style]]
	for i in 4:
		if g.steps < 10 + i * 18:
			continue
		var y := 38 + i * 20
		var k := clampf((g.steps - 10 - i * 18) / 16.0, 0.0, 1.0)
		_text(c, rows[i][0], Vector2(24, y), INK)
		_small(c, rows[i][1], Vector2(84, y + 1), SOFT)
		c.draw_rect(Rect2(24, y + 10, 152, 4), Color("#2c2448"))
		c.draw_rect(Rect2(24, y + 10, 152.0 * float(rows[i][2]) / 25.0 * k, 4), FIRE if rows[i][2] < 25 else GOLD)
	if g.steps > 84:
		var zoom := 1.0 + maxf(94 - g.steps, 0.0) * 0.25
		SprBig.text(c, r.letter, Vector2(246, 62 - (zoom - 1.0) * 14.0), 4, LETTER[r.letter], 0.5, zoom * 1.0)
		_small(c, "%d OF 100" % r.all, Vector2(246, 100), INK, 0.5)
		if g.news:
			_text(c, "NEW BEST", Vector2(246, 110), GOLD if g.steps / 8 % 2 else FIRE, 0.5)
	if g.steps > 100 and g.steps / 20 % 2 == 0:
		_small(c, BlaKeys.of("jump") + ": GO ON", Vector2(160, 160), SOFT, 0.5)


static func _over(g: BlaGame, c: Node2D) -> void:
	_shade(c, minf(g.steps / 30.0, 0.85))
	SprBig.text(c, "THE LAMP IS OUT", Vector2(160, 50), 3, "ice")
	for i in 2:
		_row(c, ["LIGHT IT AGAIN", "BACK TO THE MAP"][i], Vector2(120, 98 + i * 15), i == g.row, g.steps)


static func _ending(g: BlaGame, c: Node2D) -> void:
	SprBig.text(c, "MORNING", Vector2(160, 14), 4, "gold")
	c.draw_rect(Rect2(24, 52, 172, 78), Color(NIGHT, 0.82))
	c.draw_rect(Rect2(24, 52, 172, 1), GOLD)
	_text(c, "THE LETTER HAS ARRIVED", Vector2(110, 59), Color("#fff8e0"), 0.5)
	var y := 76
	for id: String in BlaStages.ORDER + ["dusk"]:
		var best: Dictionary = g.save.data.best.get(id, {})
		if best.is_empty():
			continue
		_small(c, "%s   %s   %s" % [BlaStages.ALL[id].name, best.letter, BlaRank.clock(best.time)], Vector2(110, y), Color("#fff8e0"), 0.5)
		y += 9
	_small(c, "HIDDEN LAMPS %d OF 3" % g.save.data.lamps.size(), Vector2(110, y + 3), Color("#fff8e0"), 0.5)
	if g.steps > 120 and g.steps / 24 % 2 == 0:
		_small(c, BlaKeys.of("jump") + ": TITLE", Vector2(160, 170), INK, 0.5)
