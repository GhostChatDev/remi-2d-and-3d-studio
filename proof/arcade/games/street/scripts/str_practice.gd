class_name StrPractice
extends RefCounted
## The training room: what the dummy does, frame data of the last move, who may act first and by how many steps,
## the boxes of the rules, and the buttons as they were read.

const DOES: Array[String] = ["STANDS", "CROUCHES", "JUMPS", "GUARDS ALL", "GUARDS AFTER 1ST", "GUARDS AT RANDOM", "FIGHTS: LEVEL 2", "FIGHTS: LEVEL 5"]
const CELLS: int = 92
const COLORS: Dictionary = {"free": Color("#241a38"), "startup": Color("#4ad07a"), "active": Color("#ff4a4a"), "recovery": Color("#4a8af0"), "stun": Color("#ffcf4a"), "guard": Color("#b88ae8"), "air": Color("#5a4a80")}
const HURT: Color = Color("#4ae08a")
const HIT: Color = Color("#ff4a4a")

var game: StrMatch
var does: int = 0
var refill: bool = true
var full_meter: bool = true
var boxes: bool = false
var data: bool = true
var keys: bool = true
var last: Dictionary = {}                 # the last move of player 1: name, startup, active, recovery, damage, hit
var advantage: Variant = null             # measured in steps, plus = player 1 is free first
var strip: Array[PackedStringArray] = [[], []]
var history: Array[Dictionary] = []       # dir, buttons, steps, motion
var best_combo: Array[int] = [0, 0]       # hits, damage
var _cpu: Array[FightCpu] = []
var _quiet: int = 0
var _free_at: Array[int] = [0, 0]
var _measure: bool = false
var _hit_seen: bool = false
var _coin: int = 7


func _init(of: StrMatch) -> void:
	game = of
	_cpu = [FightCpu.new(2, 3), FightCpu.new(5, 4)]


func dummy(own: int) -> int:
	var sim := game.sim
	var me := sim.fighters[1]
	var foe := sim.fighters[0]
	var guard := _guard(foe)
	match does:
		1: return FightInput.DOWN
		2: return FightInput.UP if me.is_free() else 0
		3: return guard
		4: return guard if _hit_seen else 0
		5:
			if sim.step_no % 24 == 0:
				_coin = (_coin * 1103515245 + 12345) & 0x7fffffff
			return guard if (_coin >> 9) % 2 == 0 else 0
		6, 7: return _cpu[does - 6].think(sim, 1)
	return own


## Holds away; stands up only against what must be guarded standing.
func _guard(foe: FightBody) -> int:
	var high := foe.y > 0 or foe.move() != null and foe.move().level == FightMove.Level.OVERHEAD
	return FightInput.bits_for(4 if high else 1, 0, game.sim.fighters[1].looks_right)


func after(bits: Array[int]) -> void:
	var sim := game.sim
	for who in 2:
		var b := sim.fighters[who]
		if refill and not b.is_stunned() and not sim.fighters[1 - who].is_stunned():
			b.hp = b.data.hp
		elif refill and b.hp < 220:
			b.hp += 200
		if full_meter and b.state != FightBody.State.ATTACK:
			b.meter = sim.rules.meter_max
			if b.glow == 0:
				b.glow_used = 0
	for e in sim.events:
		if e.who == 0 and e.id in ["hit", "counter", "block"]:
			_hit_seen = e.id != "block" or _hit_seen
			_measure = true
			last.result = {"hit": "HIT", "counter": "COUNTER", "block": "GUARD"}[e.id]
			if e.has("damage"):
				last.damage = e.damage
				best_combo = [e.combo, sim.fighters[0].combo_damage]
	if sim.fighters[1].is_free() and not _measure:
		_hit_seen = false
	_note_move(sim.fighters[0])
	_note_free()
	_note_strip()
	_note_keys(bits[0])


func _note_move(b: FightBody) -> void:
	if b.state == FightBody.State.ATTACK and b.t <= 1:
		var m := b.move()
		last = {"name": m.name, "cmd": m.cmd, "startup": m.startup, "active": m.active, "recovery": m.recovery, "level": FightMove.LEVELS[m.level], "damage": 0, "result": "MISS"}
		advantage = null


func _note_free() -> void:
	for who in 2:
		var b := game.sim.fighters[who]
		if not b.is_free() and b.state != FightBody.State.AIR:
			_free_at[who] = game.sim.step_no
	if _measure and game.sim.fighters[0].is_free() and game.sim.fighters[1].is_free():
		advantage = _free_at[1] - _free_at[0]
		_measure = false


func _kind(b: FightBody) -> String:
	if b.state == FightBody.State.BLOCK:
		return "guard"
	if b.is_stunned() or b.state in [FightBody.State.GETUP, FightBody.State.SPLAT, FightBody.State.TECH]:
		return "stun"
	if b.state == FightBody.State.ATTACK:
		var m := b.move()
		return "startup" if b.t < m.startup else "active" if b.t < m.startup + m.active else "recovery"
	if b.state == FightBody.State.HOLD:
		return "active"
	return "air" if not b.is_free() else "free"


## The strip of coloured steps runs only while something happens, so it can be read afterwards.
func _note_strip() -> void:
	var a := _kind(game.sim.fighters[0])
	var b := _kind(game.sim.fighters[1])
	if a == "free" and b == "free":
		_quiet += 1
		if _quiet > 6:
			return
	else:
		if _quiet > 6:
			strip = [[], []]
		_quiet = 0
	if game.sim.fighters[0].pause > 0 and game.sim.fighters[1].pause > 0 or game.sim.flash > 0:
		return
	strip[0].append(a)
	strip[1].append(b)
	if strip[0].size() > CELLS:
		strip[0].remove_at(0)
		strip[1].remove_at(0)


func _note_keys(bits: int) -> void:
	var b := game.sim.fighters[0]
	var dir := FightInput.direction(bits, true)            # as on the stick, not turned
	var buttons := bits & FightInput.BUTTONS
	if history.is_empty() or history[0].dir != dir or history[0].buttons != buttons:
		history.push_front({"dir": dir, "buttons": buttons, "steps": 0, "motion": ""})
		if history.size() > 14:
			history.pop_back()
	history[0].steps += 1
	if b.state == FightBody.State.ATTACK and b.t <= 1 and b.move().motion != 0:
		for name: String in FightInput.MOTIONS:
			if FightInput.MOTIONS[name] == b.move().motion:
				history[0].motion = name


func reset() -> void:
	game.sim._start_round()
	history.clear()
	strip = [[], []]
	advantage = null
	last = {}


func rows() -> Array[Dictionary]:
	var yes: Array[String] = ["OFF", "ON"]
	return [
		{"text": "DUMMY", "values": DOES, "get": func() -> int: return does, "set": func(v: int) -> void: does = v},
		{"text": "HEALTH COMES BACK", "values": yes, "get": func() -> int: return int(refill), "set": func(v: int) -> void: refill = v == 1},
		{"text": "METER ALWAYS FULL", "values": yes, "get": func() -> int: return int(full_meter), "set": func(v: int) -> void: full_meter = v == 1},
		{"text": "SHOW BOXES", "values": yes, "get": func() -> int: return int(boxes), "set": func(v: int) -> void: boxes = v == 1},
		{"text": "SHOW FRAME DATA", "values": yes, "get": func() -> int: return int(data), "set": func(v: int) -> void: data = v == 1},
		{"text": "SHOW BUTTONS", "values": yes, "get": func() -> int: return int(keys), "set": func(v: int) -> void: keys = v == 1}]


func draw(on: CanvasItem) -> void:
	if boxes:
		_draw_boxes(on)
	if keys:
		_draw_keys(on)
	if data:
		_draw_data(on)


func _box(on: CanvasItem, r: Rect2, color: Color) -> void:
	on.draw_rect(r, Color(color, 0.28))
	on.draw_rect(r.grow(-0.5), color, false, 1.0)


func _draw_boxes(on: CanvasItem) -> void:
	var rules := game.sim.rules
	for b in game.sim.fighters:
		var left := game.screen(b.x - rules.hurt_radius, b.hurt_high())
		var right := game.screen(b.x + rules.hurt_radius, b.hurt_low())
		_box(on, Rect2(left, right - left), HURT)
		if b.state == FightBody.State.ATTACK:
			var m := b.move()
			if b.t >= m.startup and b.t < m.startup + m.active and m.shot_speed == 0:
				var side := 1 if b.face_x > 0 else -1
				var p := game.screen(b.x + side * m.near, b.y + m.high_y)
				var q := game.screen(b.x + side * m.far, b.y + m.low_y)
				_box(on, Rect2(minf(p.x, q.x), p.y, absf(q.x - p.x), q.y - p.y), HIT)
	for s in game.sim.shots:
		var size := game.sim.fighters[s.who].data.moves[s.move_id].shot_size
		_box(on, Rect2(game.screen(s.x - size, s.y + size), Vector2(size, size) * 2 * StrMatch.PX), HIT)


func _draw_keys(on: CanvasItem) -> void:
	on.draw_rect(Rect2(4, 109, 78, 143), Color(StrUi.INK, 0.6))
	for i in history.size():
		var h := history[i]
		var y := 112 + i * 10
		var fade := 1.0 - i * 0.06
		SprFont.draw(on, str(mini(h.steps, 99)), Vector2(20, y + 2), Color(StrUi.DIM, fade), {"align": 1.0, "small": true, "outline": StrUi.INK})
		if h.dir != 5:
			on.draw_texture(StrUi.arrow(h.dir), Vector2(24, y), Color(1, 1, 1, fade))
		var x := 36
		for name: String in StrUi.BUTTONS:
			if h.buttons & int(FightInput.NAMES[name]):
				x += StrUi.button(on, name, Vector2(x, y)) + 1
		if h.motion != "":
			on.draw_rect(Rect2(x + 1, y - 1, StrUi.signs(h.motion).size() * 9 + 4, 11), Color(StrUi.GOLD, 0.9))
			on.draw_rect(Rect2(x + 2, y, StrUi.signs(h.motion).size() * 9 + 2, 9), StrUi.INK)
			StrUi.command(on, h.motion, Vector2(x + 3, y), game.sim.fighters[0].looks_right)


func _draw_data(on: CanvasItem) -> void:
	for who in 2:
		var y := 40 + who * 6
		on.draw_rect(Rect2(8, y - 1, CELLS * 5 + 4, 7), Color(StrUi.INK, 0.8))
		for i in strip[who].size():
			on.draw_rect(Rect2(10 + i * 5, y, 4, 5), COLORS[strip[who][i]])
	if last.is_empty():
		return
	var r := Rect2(326, 58, 146, 62)
	on.draw_rect(r, Color(StrUi.INK, 0.72))
	on.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), StrUi.SIDE[0])
	StrUi.text(on, last.name, r.position + Vector2(7, 4), StrUi.GOLD)
	var x := r.position.x + 7
	for part: Array in [["startup", last.startup], ["active", last.active], ["recovery", last.recovery]]:
		on.draw_rect(Rect2(x, r.position.y + 17, 5, 7), COLORS[part[0]])
		x += 7 + StrUi.text(on, str(part[1]), Vector2(x + 7, r.position.y + 17)) + 8
	StrUi.text(on, (last.level as String).to_upper(), Vector2(r.end.x - 5, r.position.y + 17), StrUi.DIM, 1.0)
	StrUi.text(on, "%s  %d" % [last.result, last.damage] if last.damage > 0 else last.result, r.position + Vector2(7, 32))
	if advantage != null:
		var plus: int = advantage
		StrUi.text(on, "%+d" % plus, Vector2(r.end.x - 5, r.position.y + 32), HURT if plus >= 0 else Color("#ff8a7a"), 1.0)
	StrUi.text(on, "COMBO %d: %d" % best_combo, r.position + Vector2(7, 47), StrUi.DIM)
