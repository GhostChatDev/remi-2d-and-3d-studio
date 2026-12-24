class_name NdHud
extends Control
## Everything on top of a match: health, meter, clock, big words, the line with its packets, and the panel that shows how the line is.

const BARS: int = 120                # steps in the little graph
const WORDS_Y: float = 0.242         # line of the big words, part of the height: over the heads, under the line
const KO_LATER: int = 48             # steps the last blow is shown before a word is said about it

var bout: NetMatch
var names: Array[String] = ["", ""]
var panel: bool = true
var calm: bool = false
var note: String = ""                # a line in the middle, e.g. trouble
var replay_line: String = ""         # words of the replay viewer; not empty = its bar is shown
var made_wire: NetLoop.Wire          # a made line shows its own losses
var _ghost: PackedFloat32Array = [1.0, 1.0]
var _hurt: PackedInt32Array = [0, 0]
var _hp: PackedInt32Array = [0, 0]
var _word: String = ""
var _word_small: String = ""
var _word_t: int = 0
var _next: Array = []                # a word that waits: text, small, color, steps, wait
var _word_color := NdUi.INK
var _combo: Array = [[0, 0, 0], [0, 0, 0]]    # hits, damage, steps left
var _depth: PackedInt32Array = []
var _beads: Array = []               # [way 0|1, place 0..1, lost at (or 2), fall]
var _t: int = 0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func start(a_bout: NetMatch, a_names: Array[String]) -> void:
	bout = a_bout
	names = a_names
	note = ""
	_ghost = [1.0, 1.0]
	_hp = [bout.sim.fighters[0].hp, bout.sim.fighters[1].hp]
	_combo = [[0, 0, 0], [0, 0, 0]]
	_beads.clear()
	_depth.clear()
	_depth.resize(BARS)
	_next.clear()
	_say("ROUND 1", "", NdUi.INK, 80)


func _say(text: String, small: String, color: Color, steps: int) -> void:
	_word = text
	_word_small = small
	_word_color = color
	_word_t = steps


## Once per step, after the match has ticked.
func step() -> void:
	_t += 1
	var sim := bout.sim
	_word_t = maxi(_word_t - 1, 0)
	if not _next.is_empty():
		_next[4] -= 1
		if _next[4] <= 0:
			_say(_next[0], _next[1], _next[2], _next[3])
			_next.clear()
	if sim.phase == "intro" and sim.phase_t == 1 and sim.round > 1:
		_say("ROUND %d" % sim.round, "", NdUi.INK, 80)
	for e in bout.events:
		match e.id:
			"round": _say("FIGHT", "", NdUi.GOLD, 32)
			"ko":
				_next = ["DOWN", names[sim.round_winner] + " TAKES THE ROUND" if sim.round_winner >= 0 else "BOTH AT ONCE", NdUi.RED, 90, KO_LATER]
			"time": _say("TIME", "", NdUi.GOLD, 110)
			"counter": _combo[e.who][2] = maxi(_combo[e.who][2], 40)
			"over":
				var w: int = sim.winner
				_next.clear()
				_say("DRAW" if w < 0 else names[w] + " WINS", "", NdUi.GOLD, 100000)
	for i in 2:
		var f: FightBody = sim.fighters[i]
		var part: float = float(f.hp) / f.data.hp
		if f.hp < _hp[i]:
			_hurt[i] = 34
		_hp[i] = f.hp
		_hurt[i] = maxi(_hurt[i] - 1, 0)
		if _hurt[i] == 0:
			_ghost[i] = move_toward(_ghost[i], part, 0.012)
		_ghost[i] = maxf(_ghost[i], part)
		if f.combo >= 2:
			_combo[i] = [f.combo, f.combo_damage, 50]
		_combo[i][2] = maxi(_combo[i][2] - 1, 0)
	if bout.net != null:
		_depth.append(bout.net.now - bout.net.went_back_to if bout.net.went_back_to >= 0 else 0)
		_depth.remove_at(0)
		_move_beads()
	queue_redraw()


func _move_beads() -> void:
	var n := bout.net
	if n.stepped and _t % 7 == 0:
		for way in 2:
			var lost: bool = randf() < n.loss
			_beads.append([way, 0.0, randf_range(0.25, 0.75) if lost else 2.0, 0.0])
	var speed: float = 1.0 / clampf(n.ping * 0.18 + 12.0, 12.0, 80.0)   # slower than the truth, so that the eye can follow
	for b: Array in _beads:
		if b[1] < b[2]:
			b[1] += speed
		else:
			b[3] += 1.0
	_beads = _beads.filter(func(b: Array) -> bool: return b[1] < 1.0 and b[3] < 40.0)


func _draw() -> void:
	if bout == null:
		return
	var dark := Color(0.03, 0.03, 0.09, 0.45)   # names can be read before any sky
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 130), Vector2(0, 130)], [dark, dark, Color(dark, 0.0), Color(dark, 0.0)])
	for i in 2:
		_draw_side(i)
	_draw_clock()
	if bout.net != null:
		_draw_line()
		if panel:
			_draw_panel()
	_draw_words()
	if replay_line != "":
		_draw_replay()


func _slant(at: Vector2, wide: float, high: float, color: Color, side: int) -> void:
	var lean: float = high * 0.45 * (1 if side == 0 else -1)
	draw_colored_polygon([at + Vector2(-lean, 0), at + Vector2(wide - lean, 0), at + Vector2(wide, high), at + Vector2(0, high)], color)


func _bar(side: int, y: float, wide: float, high: float, part: float, color: Color) -> void:
	if part <= 0.0:
		return
	var w: float = wide * part
	var x: float = size.x / 2.0 - 62.0 - w if side == 0 else size.x / 2.0 + 62.0
	_slant(Vector2(x, y), w, high, color, side)


func _draw_side(i: int) -> void:
	var f: FightBody = bout.sim.fighters[i]
	var wide: float = size.x / 2.0 - 62.0 - 44.0
	var part: float = float(f.hp) / f.data.hp
	_bar(i, 27, wide + 5, 30, 1.0, Color(0.03, 0.04, 0.10, 0.85))
	_bar(i, 31, wide, 22, 1.0, Color(0.16, 0.10, 0.20, 0.9))
	_bar(i, 31, wide, 22, _ghost[i], Color("#ff7a5c"))
	var color := NdUi.MINT if part > 0.25 else NdUi.RED.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 0.25))
	_bar(i, 31, wide, 22, part, color)
	_bar(i, 31, wide, 7, part, color.lightened(0.45))
	var meter: float = clampf(float(f.meter) / bout.sim.rules.meter_max, 0.0, 1.0)
	_bar(i, 61, wide * 0.55, 8, 1.0, Color(0.03, 0.04, 0.10, 0.8))
	_bar(i, 62, wide * 0.55, 6, meter, NdUi.GOLD if meter < 1.0 else NdUi.GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 0.3)))
	var x: float = 42.0 if i == 0 else size.x - 42.0
	NdUi.write(self, Vector2(x, 82), names[i], 22, NdUi.INK, 0 if i == 0 else 2)
	NdUi.write(self, Vector2(x, 21), f.data.name.to_upper(), 14, NdUi.SOFT, 0 if i == 0 else 2)
	for k in bout.sim.rules.rounds_to_win:
		var at := Vector2(size.x / 2.0 + (-74.0 - k * 22.0 if i == 0 else 74.0 + k * 22.0), 84)
		draw_circle(at, 8, Color(0.03, 0.04, 0.10, 0.85))
		draw_circle(at, 5.5, NdUi.GOLD if k < bout.sim.wins[i] else Color("#3a4268"))
	if _combo[i][2] > 0 and _combo[i][0] >= 2:
		var side: float = 64.0 if i == 0 else size.x - 64.0
		var pop: float = 1.0 + maxf(0.0, (_combo[i][2] - 44) / 6.0) * 0.35
		var a: float = minf(_combo[i][2] / 12.0, 1.0)
		NdUi.write(self, Vector2(side, 214), str(_combo[i][0]), int(58 * pop), Color(NdUi.GOLD, a), 0 if i == 0 else 2, NdUi.wide())
		NdUi.write(self, Vector2(side, 240), "HITS   %d DAMAGE" % _combo[i][1], 18, Color(NdUi.INK, a), 0 if i == 0 else 2)


func _draw_clock() -> void:
	var c := Vector2(size.x / 2.0, 46)
	draw_circle(c, 40, Color(0.03, 0.04, 0.10, 0.9))
	draw_arc(c, 36, -PI / 2.0, -PI / 2.0 + TAU, 40, Color("#3a4268"), 4, true)
	var sim := bout.sim
	if sim.rules.round_steps > 0:
		var part: float = float(sim.timer) / sim.rules.round_steps
		if part > 0.001:
			draw_arc(c, 36, -PI / 2.0, -PI / 2.0 + TAU * part, 40, NdUi.GOLD if sim.timer > 600 else NdUi.RED, 4, true)
		@warning_ignore("integer_division")
		NdUi.write(self, c + Vector2(0, 13), str((sim.timer + 59) / 60), 36, NdUi.INK if sim.timer > 600 else NdUi.RED, 1)


## The line between the two names, with the packets that run along it.
func _draw_line() -> void:
	var a := Vector2(54, 98)
	var b := Vector2(size.x - 54, 98)
	var points: PackedVector2Array = []
	for i in 41:
		points.append(_on_line(a, b, i / 40.0))
	draw_polyline(points, Color(0.02, 0.02, 0.07, 0.7), 5.0, true)
	draw_polyline(points, Color("#8a7f96"), 2.0, true)
	for end: Vector2 in [a, b]:
		draw_circle(end, 7, Color(0.02, 0.02, 0.07, 0.8))
		draw_circle(end, 4.5, NdUi.RED if bout.net.in_trouble() else NdUi.MINT)
	for bead: Array in _beads:
		var at := _on_line(a, b, bead[1] if bead[0] == 0 else 1.0 - bead[1])
		var color: Color = NdStage.TINTS[bead[0]]
		if bead[3] > 0.0:            # lost: it falls from the line
			at.y += bead[3] * bead[3] * 0.06
			color = Color(NdUi.RED, 1.0 - bead[3] / 40.0)
		draw_circle(at, 6.5, Color(color, color.a * 0.3))
		draw_circle(at, 3.5, color.lightened(0.3))


func _on_line(a: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(b, u) + Vector2(0, 26.0 * 4.0 * u * (1.0 - u))


## Ping, delay, steps back, loss: true numbers of this end.
func _draw_panel() -> void:
	var n := bout.net
	var box := Rect2(36, size.y - 84, 432, 64)
	draw_rect(box, Color(0.04, 0.05, 0.12, 0.82))
	draw_rect(Rect2(box.position, Vector2(432, 2)), NdUi.MINT if not n.in_trouble() else NdUi.RED)
	var now_back: int = 0
	for d in _depth.slice(BARS - 30):
		now_back = maxi(now_back, d)
	var cells: Array = [["PING", "%d ms" % n.ping, NdUi.MINT if n.ping < 100 else (NdUi.GOLD if n.ping < 180 else NdUi.RED)], ["DELAY", str(n.delay), NdUi.INK], ["BACK", str(now_back), NdUi.MINT if now_back < 4 else (NdUi.GOLD if now_back < 7 else NdUi.RED)], ["LOSS", "%d %%" % roundi(n.loss * 100), NdUi.MINT if n.loss < 0.03 else NdUi.GOLD]]
	var x: float = box.position.x + 16
	for i in cells.size():
		NdUi.write(self, Vector2(x, box.position.y + 21), cells[i][0], 12, NdUi.SOFT)
		NdUi.write(self, Vector2(x, box.position.y + 48), cells[i][1], 22, cells[i][2])
		x += [98, 54, 48, 58][i]
	var base := Vector2(x, box.position.y + 52)
	draw_line(base, base + Vector2(BARS + 24, 0), Color("#3a4268"), 1.0)
	draw_line(base - Vector2(0, 32), base + Vector2(BARS + 24, -32), Color(NdUi.RED, 0.35), 1.0)
	for i in BARS:
		if _depth[i] > 0:
			draw_rect(Rect2(base.x + i * 1.2, base.y - _depth[i] * 4.0, 1.2, _depth[i] * 4.0), NdUi.MINT if _depth[i] < 4 else (NdUi.GOLD if _depth[i] < 7 else NdUi.RED))
	NdUi.write(self, Vector2(base.x, box.position.y + 14), "STEPS PLAYED AGAIN", 10, NdUi.SOFT)


## The band of the big words, empty when nothing is said. It never lies over the heads: see NdStage.EYE_UP.
func band() -> Rect2:
	return Rect2(0, size.y * WORDS_Y - 42, size.x, 54 if _word_small == "" else 78) if _word_t > 0 else Rect2()


func _draw_words() -> void:
	if _word_t > 0:
		var middle := Vector2(size.x / 2.0, size.y * WORDS_Y)
		var grow: float = 1.0
		if not calm and _word_t > 66 and _word_t < 1000:
			grow = 1.0 + (_word_t - 66) / 14.0 * 0.4
		var a: float = clampf(_word_t / 10.0, 0.0, 1.0)
		var b := band()
		var dark := Color(0.03, 0.03, 0.09, 0.62 * a)
		var none := Color(dark, 0.0)
		for side: float in [-1.0, 1.0]:   # dark in the middle, nothing at the edges of the picture
			var out := Vector2(side * size.x * 0.34, 0)
			var top := Vector2(middle.x, b.position.y)
			var low := Vector2(middle.x, b.end.y)
			draw_polygon([top, top + out, low + out, low], [dark, none, none, dark])
		NdUi.write(self, middle, _word, int(50 * grow), Color(_word_color, a), 1, NdUi.wide())
		if _word_small != "":
			NdUi.write(self, middle + Vector2(0, 28), _word_small, 20, Color(NdUi.INK, a), 1)
	if note != "":
		var y: float = size.y * 0.64
		draw_rect(Rect2(0, y - 32, size.x, 48), Color(0.10, 0.03, 0.06, 0.85))
		NdUi.write(self, Vector2(size.x / 2.0, y), note, 24, NdUi.GOLD, 1)


func _draw_replay() -> void:
	var y: float = size.y - 56
	draw_rect(Rect2(0, y - 42, size.x, 98), Color(0.04, 0.05, 0.12, 0.82))
	var wide: float = size.x - 96.0
	draw_rect(Rect2(48, y - 12, wide, 6), Color("#3a4268"))
	var part: float = float(bout.sim.step_no) / maxi(1, bout.log.steps)
	draw_rect(Rect2(48, y - 12, wide * part, 6), NdUi.GOLD)
	draw_circle(Vector2(48 + wide * part, y - 9), 9, NdUi.INK)
	NdUi.write(self, Vector2(48, y + 26), replay_line, 18, NdUi.INK)
	NdUi.write(self, Vector2(size.x - 48, y + 26), "%s / %s" % [NdSave.clock(bout.sim.step_no), NdSave.clock(bout.log.steps)], 18, NdUi.SOFT, 2)
	if bout.sim.step_no > 0 and bout.sim.step_no <= bout.log.steps:
		for i in 2:
			_draw_hand(Vector2(100 if i == 0 else size.x - 190, y - 92), bout.log.inputs[i][bout.sim.step_no - 1], NdStage.TINTS[i])


## What a player's hands do in this step.
func _draw_hand(at: Vector2, bits: int, color: Color) -> void:
	draw_circle(at, 26, Color(0.04, 0.05, 0.12, 0.8))
	var stick := Vector2(((bits >> 3) & 1) - ((bits >> 2) & 1), ((bits >> 1) & 1) - (bits & 1))
	draw_circle(at + stick.limit_length(1.0) * 14.0, 11, color if stick != Vector2.ZERO else Color("#59628a"))
	for k in 4:
		var c := at + Vector2(52 + (k % 2) * 30, -13 + (k >> 1) * 28)
		draw_circle(c, 12, Color(0.04, 0.05, 0.12, 0.8))
		draw_circle(c, 9, color if bits & (FightInput.LP << k) else Color("#59628a"))
