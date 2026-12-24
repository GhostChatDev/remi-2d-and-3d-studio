class_name FeelHud
extends RefCounted
## The words and bars of the training room, and the squared paper behind it. Only reads.

const INK: Color = Color("#dfe6ff")
const SOFT: Color = Color("#8b95bd")
const GOLD: Color = Color("#ffd977")


static func draw(r: FeelRoom, c: Node2D) -> void:
	match r.mode:
		FeelRoom.Mode.TITLE: return _title(c)
		FeelRoom.Mode.PAUSE: _play(r, c); return _pause(r, c)
	_play(r, c)
	if r.mode == FeelRoom.Mode.WON:
		_word(c, "THE BOSS IS BEATEN", "TIME %d.%02d   JUMP: AGAIN   ESC: LEAVE" % [r.clock / 60, r.clock % 60 * 100 / 60], GOLD)
	elif r.mode == FeelRoom.Mode.LOST:
		_word(c, "OUT OF HEALTH", "JUMP: AGAIN   ESC: LEAVE", ActPattern.RED)


static func _big(c: Node2D, at: Vector2, text: String, k: float, colour: Color) -> void:
	c.draw_set_transform(at, 0.0, Vector2(k, k))
	ActText.write(c, Vector2.ZERO, text, colour, true)
	c.draw_set_transform(Vector2.ZERO)


static func _word(c: Node2D, big: String, small: String, colour: Color) -> void:
	c.draw_rect(Rect2(0, 66, 320, 44), Color(0, 0, 0, 0.75))
	_big(c, Vector2(160, 72), big, 3.0, colour)
	ActText.write(c, Vector2(160, 98), small, INK, true)


static func _title(c: Node2D) -> void:
	c.draw_rect(Rect2(0, 0, 320, 180), Color(0.04, 0.05, 0.1, 0.82))
	_big(c, Vector2(160, 22), "FEEL ROOM", 5.0, GOLD)
	ActText.write(c, Vector2(160, 54), "FOUR WAYS TO MOVE AND FIGHT. BEAT THE BOSS AT THE END.", INK, true)
	var lines: Array = [["ARROWS / WASD", "MOVE, CLIMB, AIM"], ["Z / SPACE", "JUMP  (DOWN + JUMP: THROUGH A PLATFORM)"], ["X / J", "BLADE  (UP, DOWN CHANGE IT)"], ["V / K", "GUN  (HOLD FOR A BIG SHOT)"],
		["C / L", "DASH, ROLL OR STEP BACK"], ["F / I", "PARRY"], ["G / O", "STAND STILL AND AIM"], ["1 2 3 4 / TAB", "CHANGE THE FEEL"], ["Q  E  U", "NEXT FOE, NEXT BOSS PATTERN, FIND A SKILL"]]
	for i in lines.size():
		ActText.write(c, Vector2(28, 70 + i * 9), lines[i][0], GOLD)
		ActText.write(c, Vector2(100, 70 + i * 9), lines[i][1], INK)
	ActText.write(c, Vector2(160, 164), "PRESS JUMP TO START     ESC: LEAVE", GOLD, true)


static func _pause(r: FeelRoom, c: Node2D) -> void:
	c.draw_rect(Rect2(90, 50, 140, 74), Color(0.04, 0.05, 0.1, 0.92))
	ActText.write(c, Vector2(160, 58), "PAUSE", GOLD, true)
	for i in FeelRoom.MENU.size():
		var text := FeelRoom.MENU[i] + ((": ON" if ActJuice.calm else ": OFF") if i == 2 else "")
		ActText.write(c, Vector2(160, 74 + i * 11), ("> %s <" % text) if i == r.menu_i else text, GOLD if i == r.menu_i else INK, true)


static func _bar(c: Node2D, at: Vector2, wide: float, part: float, colour: Color, ghost: float = 0.0) -> void:
	c.draw_rect(Rect2(at - Vector2.ONE, Vector2(wide + 2, 6)), Color("#0b0d18"))
	c.draw_rect(Rect2(at, Vector2(roundf(wide * (part + ghost)), 4)), Color(colour, 0.4))
	c.draw_rect(Rect2(at, Vector2(roundf(wide * part), 4)), colour)
	c.draw_rect(Rect2(at, Vector2(roundf(wide * part), 1)), colour.lightened(0.4))


static func _play(r: FeelRoom, c: Node2D) -> void:
	var h := r.hero
	_bar(c, Vector2(6, 6), 80, float(h.hp) / h.feel.max_hp, Color("#5fe08a") if h.hp * 3 > h.feel.max_hp else ActPattern.RED, float(h.lost) / h.feel.max_hp)
	ActText.write(c, Vector2(90, 6), "%d" % h.hp, INK)
	ActText.write(c, Vector2(6, 14), "%d %s" % [r.feel_i + 1, h.feel.title], GOLD)
	var lines: Array[String] = ["%s %d" % [h.st, h.t], "SPEED %.1f %.1f" % [absf(h.vel.x), snappedf(-h.vel.y, 0.1) + 0.0], "JUMP %d PX UP %d PX FAR %d STEPS" % [r.jump_high, r.jump_far, r.jump_steps]]
	if ActStep.left() > 0:
		lines[0] += "  FREEZE %d" % ActStep.left()
	for i in lines.size():
		ActText.write(c, Vector2(6, 23 + i * 7), lines[i], SOFT)
	if h.attack != null:
		_steps(c, h)
	if r.combo_left > 0 and r.combo > 1:
		_big(c, Vector2(284, 60), str(r.combo), 3.0, GOLD)
		ActText.write(c, Vector2(284, 78), "HITS %d" % r.combo_damage, GOLD, true)
	if r.said() != "":
		_big(c, Vector2(160, 46), r.said(), 2.0, INK)
	match r.camera.room:
		0: _right(c, 6, "COURSE. WAY OUT: RIGHT")
		1: _right(c, 6, "Q: NEXT FOE (%s)" % ActFoe.KINDS.keys()[r.foe_i])
		2: _right(c, 6, "E: NEXT PATTERN (%s)" % r.lab_name())
	_right(c, 14, "SHOTS %d" % r.shots.list.size())
	if r.camera.room == 2 and is_instance_valid(r.boss) and r.lab_i < 0 and r.boss.hp > 0:
		_bar(c, Vector2(80, 171), 160, float(r.boss.hp) / int(r.boss.data.hp), Color("#d85f9f"))
		for p: Dictionary in r.boss.data.phases.slice(1):
			c.draw_rect(Rect2(80 + roundf(160 * float(p.from)), 170, 1, 6), Color.WHITE)


static func _right(c: Node2D, y: float, text: String) -> void:
	ActText.write(c, Vector2(314 - ActText.width(text), y), text, SOFT)


## The steps of the attack as squares: grey startup, red active, blue recovery, a gold line where the chain opens.
static func _steps(c: Node2D, h: ActHero) -> void:
	var a := h.attack
	var n := mini(a.length(), 60)
	for i in n:
		var colour := Color("#59617f") if i < a.startup else (ActPattern.RED if a.is_active(i) else Color("#4a7fd0"))
		c.draw_rect(Rect2(6 + i * 3, 46, 2, 4), colour if i <= h.t else colour.darkened(0.55))
	var opens: int = a.cancel_hit.get("next", -1) if h.connected else a.cancel.get("next", -1)
	if opens >= 0:
		c.draw_rect(Rect2(5 + opens * 3, 45, 1, 6), GOLD)
	ActText.write(c, Vector2(6, 52), "%s %d/%d/%d" % [a.name, a.startup, a.active, a.recovery], SOFT)


## Squared paper with a ruler: a thin line every 16 px, a mark for the height of jumps every 16 px over the floor.
static func draw_back(c: Node2D) -> void:
	c.draw_rect(Rect2(-8, -8, 1460, 210), Color("#161a2b"))
	for x in range(0, 1440, 16):
		c.draw_rect(Rect2(x, 0, 1, 192), Color("#1f2540") if x % 64 != 0 else Color("#2a3258"))
	for y in range(0, 192, 16):
		c.draw_rect(Rect2(0, y, 1440, 1), Color("#1f2540"))
	for i in range(1, 7):
		c.draw_rect(Rect2(20, 176 - i * 16, 6, 1), SOFT)
		ActText.write(c, Vector2(29, 174 - i * 16), str(i * 16), SOFT, false, false)
	for i in FeelRoom.ROOMS.size():
		var at := Vector2(FeelRoom.ROOMS[i].get_center().x, 66)
		c.draw_set_transform(at, 0.0, Vector2(4, 4))
		ActText.write(c, Vector2.ZERO, FeelRoom.ROOM_NAMES[i], Color("#232a49"), true, false)
		c.draw_set_transform(Vector2.ZERO)
