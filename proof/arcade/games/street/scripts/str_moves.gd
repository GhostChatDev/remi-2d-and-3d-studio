class_name StrMoves
extends StrPage
## All moves of one fighter with arrows, buttons and frame data; the fighter shows the chosen one.

const LINES: int = 13
const GROUPS: Dictionary = {"super": Color("#c878f0"), "special": Color("#ffcf4a"), "throw": Color("#4ac48a"), "command": Color("#6ec8ff"), "lantern": Color("#ff9a3c"), "snuff": Color("#ff9a3c")}

var id: String = "suna"
var fixed: bool = false              # opened from a fight: only this fighter
var at: int = 0
var from: int = 0
var moves: Array[FightMove] = []
var combos: bool = false             # shows the combos instead of the single moves
var _t: int = 0


static func make(who: String, over: bool = false) -> StrMoves:
	var m := StrMoves.new()
	m.id = who
	m.fixed = over
	return m


func open() -> void:
	_fill()


func _fill() -> void:
	moves.clear()
	var data := StrRoster.data(id)
	for kinds: Array in [[FightMove.Kind.SUPER], [FightMove.Kind.SPECIAL], [FightMove.Kind.THROW], [FightMove.Kind.LANTERN, FightMove.Kind.SNUFF], [FightMove.Kind.COMMAND], [FightMove.Kind.NORMAL, FightMove.Kind.STRING, FightMove.Kind.GETUP]]:
		for m in data.moves:
			if m.kind in kinds:
				moves.append(m)
	at = 0
	from = 0
	_t = 0


func step() -> void:
	var p := game.pad.pressed
	_t += 1
	if p & (StrPad.BACK | StrPad.PAUSE):
		game.pop()
		return
	if p & StrPad.OK:
		combos = not combos
		at = 0
		from = 0
		_t = 0
		SndBox.play("menu", null, 0.0)
	if p & (StrPad.UP | StrPad.DOWN):
		at = posmod(at + (1 if p & StrPad.DOWN else -1), StrTrials.of(id).size() if combos else moves.size())
		from = clampi(from, at - LINES + 1, at)
		_t = 0
		SndBox.play("select", null, 0.0)
	if p & (StrPad.LEFT | StrPad.RIGHT) and not fixed:
		id = StrRoster.IDS[posmod(StrRoster.IDS.find(id) + (1 if p & StrPad.RIGHT else -1), 4)]
		_fill()
		SndBox.play("select", null, 0.0)


static func where(m: FightMove) -> String:
	return "AIR " if m.from == FightMove.From.AIR else ""


func paint() -> void:
	StrUi.night_sky(self, game.steps)
	StrUi.foot(self, "↑↓ CHOOSE    %sENTER / A: %s    BACKSPACE / B: BACK" % ["" if fixed else "←→ FIGHTER    ", "MOVES" if combos else "COMBOS"])
	SprBig.text(self, StrRoster.data(id).name.to_upper(), Vector2(14, 6), 2, "gold", 0.0)
	StrUi.text(self, StrRoster.data(id).style.to_upper(), Vector2(466, 14), StrUi.DIM, 1.0)
	StrUi.panel(self, Rect2(12, 34, 286, LINES * 16 + 4))
	if combos:
		_paint_combos()
		return
	for i in LINES:
		var n := from + i
		if n >= moves.size():
			break
		var m := moves[n]
		var y := 38 + i * 16
		if n == at:
			draw_rect(Rect2(12, y - 3, 286, 15), Color(StrUi.FIRE, 0.75))
		draw_rect(Rect2(16, y + 1, 3, 6), GROUPS.get(FightMove.KINDS[m.kind], StrUi.EDGE))
		StrUi.text(self, m.name, Vector2(24, y), StrUi.PALE if n == at else Color("#d8cfe8"))
		var x := 184
		if where(m) != "":
			StrUi.text(self, "AIR", Vector2(x - 20, y + 1), StrUi.DIM, 0.0, true)
		StrUi.command(self, m.cmd, Vector2(x, y - 1))
	if moves.size() > LINES:
		var high := LINES * 16.0
		draw_rect(Rect2(294, 36, 2, high), StrUi.INK)
		draw_rect(Rect2(294, 36 + high * from / moves.size(), 2, high * LINES / moves.size()), StrUi.GOLD)
	_show(moves[at])


func _paint_combos() -> void:
	var list := StrTrials.of(id)
	var data := StrRoster.data(id)
	var done := game.save.has_learned(id)
	for i in list.size():
		var y := 38 + i * 29
		if i == at:
			draw_rect(Rect2(12, y - 3, 286, 28), Color(StrUi.FIRE, 0.6))
		StrUi.text(self, list[i].name, Vector2(22, y), StrUi.PALE if i == at else Color("#d8cfe8"))
		StrCoach._tick(self, Vector2(284, y - 1), done.has(i))
		var x := 22
		for move: String in list[i].moves:
			var m := data.get_move(move)
			if x > 22:
				StrUi.text(self, "›" if SprFont.has("›") else ">", Vector2(x, y + 13), StrUi.GOLD)
				x += 8
			if m.from == FightMove.From.AIR:
				x += int(StrUi.text(self, "AIR", Vector2(x, y + 14), StrUi.DIM, 0.0, true)) + 3
			x += StrUi.command(self, m.cmd, Vector2(x, y + 12)) + 3
	var trial: Dictionary = list[at]
	var all: Array[FightMove] = []
	all.assign(trial.moves.map(func(move: String) -> FightMove: return data.get_move(move)))
	var now: int = _t % (all.reduce(func(sum: int, m: FightMove) -> int: return sum + m.startup + m.active + 6, 0) + 50)
	var shown := 0
	while shown < all.size() - 1 and now >= all[shown].startup + all[shown].active + 6:
		now -= all[shown].startup + all[shown].active + 6
		shown += 1
	_figure(all[shown], now)
	StrUi.text(self, SprFont.wrap("%d. %s" % [shown + 1, all[shown].name], 146), Vector2(316, 40), StrUi.GOLD)
	var r := StrTrials.played(id, at)
	StrUi.text(self, "HITS", Vector2(316, 180), StrUi.DIM)
	StrUi.text(self, str(r.hits), Vector2(460, 180), StrUi.PALE, 1.0)
	StrUi.text(self, "DAMAGE", Vector2(316, 193), StrUi.DIM)
	StrUi.text(self, str(r.damage), Vector2(460, 193), StrUi.PALE, 1.0)
	StrUi.text(self, SprFont.wrap(trial.tip, 146), Vector2(316, 208), StrUi.PALE)


## The fighter in the panel on the right, `now` steps into a move.
func _figure(m: FightMove, now: int) -> void:
	StrUi.panel(self, Rect2(308, 34, 160, 212))
	for row in range(-4, 5):
		var half := roundf(28.0 * sqrt(1.0 - row * row / 20.0))
		draw_rect(Rect2(366 - half, 166 + row, half * 2, 1), Color(0.02, 0.0, 0.06, 0.5))
	var clip := "guard_idle"
	var phase := "loop"
	var t := fmod(game.steps / 60.0, 1.0)
	if now < m.total:
		clip = m.clip
		phase = "startup" if now < m.startup else "active" if now < m.startup + m.active else "recovery"
		t = (now / float(m.startup)) if phase == "startup" else (now - m.startup) / float(m.active) if phase == "active" else (now - m.startup - m.active) / float(maxi(1, m.recovery))
	StrArt.sheet(id).draw(self, clip, phase, clampf(t, 0, 1), Vector2(366, 166))


func _show(m: FightMove) -> void:
	_figure(m, _t % (m.total + 34))
	StrUi.text(self, SprFont.wrap(m.name, 146), Vector2(316, 40), StrUi.GOLD)
	var y := 180
	var x := 316.0
	for part: Array in [["startup", m.startup], ["active", m.active], ["recovery", m.recovery]]:
		draw_rect(Rect2(x, y, 5, 7), StrPractice.COLORS[part[0]])
		x += 8 + StrUi.text(self, str(part[1]), Vector2(x + 8, y)) + 12
	StrUi.text(self, "DAMAGE", Vector2(316, y + 14), StrUi.DIM)
	StrUi.text(self, str(m.damage), Vector2(460, y + 14), StrUi.PALE, 1.0)
	StrUi.text(self, "GUARD", Vector2(316, y + 27), StrUi.DIM)
	StrUi.text(self, {FightMove.Level.LOW: "CROUCHING", FightMove.Level.OVERHEAD: "STANDING", FightMove.Level.THROW: "NOT AT ALL"}.get(m.level, "BOTH"), Vector2(460, y + 27), StrUi.PALE, 1.0)
	StrUi.text(self, "ON HIT / GUARD", Vector2(316, y + 40), StrUi.DIM)
	if m.level != FightMove.Level.THROW:
		StrUi.text(self, "%s / %+d" % ["%+d" % m.adv_hit if m.keeps_standing() else "FALLS", m.adv_block], Vector2(460, y + 40), StrUi.PALE, 1.0)
	if m.meter_cost > 0:
		StrUi.text(self, "COSTS HALF THE METER", Vector2(316, y + 53), GROUPS.super)
