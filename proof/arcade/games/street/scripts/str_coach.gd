class_name StrCoach
extends RefCounted
## Leads through a list of tasks, one after another: a lesson, or the combos of a fighter as trials. It sets both on
## their places, moves the dummy, counts what was done, says what went wrong, and can show the task with its own hands.
## A task: title, text, need (what must be done), chain (all in one combo), gap, dummy, show (moves to play as an example).

signal solved(n: int)
signal finished

const REST: int = 75                       # steps of joy before the next task
const BETWEEN: int = 40                    # steps after an example

var game: StrMatch
var tasks: Array[Dictionary] = []
var at: int = 0
var got: Array[int] = []                   # how often each need was met; in a chain only the first `sum` are 1
var joy: int = 0                           # steps since the task was done, 0 = not yet
var hands: StrHands                        # while the example plays
var word: String = ""                      # what went wrong
var solved_ones: Array[bool] = []
var tag: String = "LESSON"
var _t: int = 0
var _after: int = 0
var _was_state: int = 0
var _was_y: int = 0
var _broke_at: int = -1000
var _broke_need: int = 0


func _init(m: StrMatch, list: Array[Dictionary], first: int = 0) -> void:
	game = m
	tasks = list
	solved_ones.resize(list.size())
	m.practice.data = false
	m.practice.full_meter = true
	begin(first)


func task() -> Dictionary:
	return tasks[at]


func begin(n: int) -> void:
	at = clampi(n, 0, tasks.size() - 1)
	word = ""
	joy = 0
	hands = null
	place()


## Both back to their marks, nothing done yet.
func place() -> void:
	game.sim._start_round()
	var gap: int = task().gap
	@warning_ignore("integer_division")
	game.sim.fighters[0].x = -gap / 2
	game.sim.fighters[1].x = gap - gap / 2
	game.sim.fighters[0].meter = game.sim.rules.meter_max
	game.practice.history.clear()
	got.clear()
	got.resize(task().need.size())
	got.fill(0)
	_t = 0
	_after = 0
	_broke_at = -1000


func show_me() -> void:
	begin(at)
	if task().has("show"):
		hands = StrHands.new(game.sim, 0, task().show)
		hands.wait = maxi(hands.wait, int(task().get("show_wait", 40)))


## Changes the buttons of both before the rules get them.
func lead(bits: Array[int]) -> void:
	_t += 1
	var b := game.sim.fighters[0]
	_was_state = b.state
	_was_y = game.sim.fighters[1].y
	bits[1] = StrLessons.dummy(task().dummy, game.sim, _t)
	if joy > 0:
		bits.assign([0, 0])
	elif hands != null:
		bits[0] = hands.bits()


func after() -> void:
	if joy > 0:
		joy += 1
		if joy > REST:
			if at + 1 < tasks.size():
				begin(at + 1)
			else:
				joy = -1
				finished.emit()
		return
	if joy < 0:
		return
	if hands != null:
		_after = _after + 1 if hands.done() and game.sim.fighters[0].is_free() and game.sim.fighters[1].is_free() else 0
		_chain() if task().get("chain", false) else _count()
		if _after > BETWEEN:
			hands = null
			place()
			word = "Your turn!"
		return
	if task().get("chain", false):
		_chain()
	else:
		_count()
	if range(got.size()).all(func(i: int) -> bool: return got[i] >= int(task().need[i].get("times", 1))):
		joy = 1
		word = ""
		solved_ones[at] = true
		SndBox.play("level_up", null, 0.0)
		solved.emit(at)


## Tasks that only count: so many guards, throws, dashes.
func _count() -> void:
	var b := game.sim.fighters[0]
	for i in got.size():
		var need: Dictionary = task().need[i]
		if need.has("state") and b.state == int(need.state) and _was_state != b.state:
			_one(i)
		for e in game.sim.events:
			var id: String = "hit" if e.id == "counter" else e.id
			if id == need.get("event", "") and _by(e, need) and (not need.has("moves") or e.get("move", "") in need.moves) and (not need.has("in_air") or _was_y > 0):
				_one(i)


func _by(e: Dictionary, need: Dictionary) -> bool:
	return e.id == "tech" or e.who == int(need.get("by", 0))


func _one(i: int) -> void:
	if got[i] < int(task().need[i].get("times", 1)):
		got[i] += 1
		SndBox.play("coin", null, 0.0)


## Tasks where everything must hit in one go. Says how late the next blow was, or what came instead.
func _chain() -> void:
	var need: Array = task().need
	var have: int = got.count(1)
	var me := game.sim.fighters[0]
	for e in game.sim.events:
		if e.who != 0 or not e.id in ["hit", "counter"]:
			continue
		if have < need.size() and e.move == need[have].move and e.combo == have + 1:
			got[have] = 1
			have += 1
			word = ""
			continue
		if e.combo == 1 and have > 0 and e.move == need[mini(_broke_need, need.size() - 1)].move and game.sim.step_no - _broke_at < 60:
			word = "%d steps too late" % (game.sim.step_no - _broke_at)
		elif have > 0 and have < need.size():
			word = "That was %s" % me.data.get_move(e.move).name
		got.fill(0)
		have = 0
		if e.move == need[0].move and e.combo == 1:
			got[0] = 1
			have = 1
	if have > 0 and have < need.size() and game.sim.fighters[1].taken == 0:
		_broke_at = game.sim.step_no
		_broke_need = have
		word = "It broke before %s" % need[have].text
		got.fill(0)


func rows(f: StrFight) -> Array[Dictionary]:
	var g := f.game
	var go := func(n: int) -> void:
		g.pop()
		begin(posmod(n, tasks.size()))
	var out: Array[Dictionary] = []
	if task().has("show"):
		out.append({"text": "SHOW ME", "do": func() -> void:
			g.pop()
			show_me()})
	out.append({"text": "NEXT ONE", "do": go.bind(at + 1)})
	out.append({"text": "THE ONE BEFORE", "do": go.bind(at - 1)})
	return out


func draw(on: CanvasItem) -> void:
	if task().get("chain", false) and tag == "TRIAL":
		_draw_trial(on)
	else:
		_draw_lesson(on)
	if hands != null and game.steps / 24 % 3 != 2:
		SprFont.draw(on, "WATCH", Vector2(240, 104), StrUi.GOLD, {"align": 0.5, "outline": StrUi.INK})
	elif joy > 0:
		SprBig.text(on, "GOOD!", Vector2(240, 104 - mini(joy, 6)), 3, "gold", 0.5)
	elif word != "":
		SprFont.draw(on, word, Vector2(240, 104), Color("#c8ffd8") if word == "Your turn!" else Color("#ff9a8a"), {"align": 0.5, "outline": StrUi.INK})
	StrUi.text(on, "ESCAPE / START: %sNEXT, LEAVE      R / BACK: AGAIN" % ("SHOW ME, " if task().has("show") else ""), Vector2(240, 247), StrUi.PALE, 0.5, true)


func _draw_trial(on: CanvasItem) -> void:
	var need: Array = task().need
	var r := Rect2(270, 46, 204, 18 + need.size() * 13)
	on.draw_rect(r, Color(StrUi.INK, 0.78))
	on.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), StrUi.GOLD)
	StrUi.text(on, "%d/%d  %s" % [at + 1, tasks.size(), task().title.to_upper()], r.position + Vector2(8, 4), StrUi.GOLD)
	for i in need.size():
		var y := r.position.y + 18 + i * 13
		var now := got[i] == 0 and (i == 0 or got[i - 1] == 1) and joy == 0
		if now:
			on.draw_rect(Rect2(r.position.x + 4, y - 2, r.size.x - 6, 12), Color(StrUi.FIRE, 0.5))
		_tick(on, Vector2(r.position.x + 8, y), got[i] == 1)
		StrUi.text(on, need[i].text, Vector2(r.position.x + 21, y), StrUi.PALE if now else StrUi.DIM)
		if need[i].air:
			StrUi.text(on, "AIR", Vector2(r.position.x + 124, y + 1), StrUi.DIM, 0.0, true)
		StrUi.command(on, need[i].cmd, Vector2(r.position.x + 140, y - 1), game.sim.fighters[0].looks_right)
	if joy == 0 and got.count(1) == 0 and game.sim.fighters[1].taken == 0:      # later the hits are counted there
		var tip := SprFont.wrap(task().text, 244)
		on.draw_rect(Rect2(6, 46, 256, 8 + tip.split("\n").size() * SprFont.LINE), Color(StrUi.INK, 0.78))
		StrUi.text(on, tip, Vector2(12, 50), StrUi.PALE)


func _draw_lesson(on: CanvasItem) -> void:
	var need: Array = task().need
	var r := Rect2(60, 45, 360, 52)
	StrUi.panel(on, r, Color(StrUi.NIGHT, 0.94))
	StrUi.text(on, "%d/%d  %s" % [at + 1, tasks.size(), task().title], r.position + Vector2(8, 5), StrUi.GOLD)
	StrUi.text(on, SprFont.wrap(task().text, 212), r.position + Vector2(8, 18), StrUi.PALE)
	for i in need.size():
		var y := r.position.y + 6 + i * 15
		var times := int(need[i].get("times", 1))
		_tick(on, Vector2(r.position.x + 230, y), got[i] >= times)
		var x := r.position.x + 243
		x += StrUi.command(on, need[i].cmd, Vector2(x, y - 1), game.sim.fighters[0].looks_right)
		if times > 1:
			StrUi.text(on, "%d/%d" % [got[i], times], Vector2(r.end.x - 6, y), StrUi.PALE, 1.0)


static func _tick(on: CanvasItem, p: Vector2, yes: bool) -> void:
	on.draw_rect(Rect2(p, Vector2(8, 8)), StrUi.INK)
	on.draw_rect(Rect2(p + Vector2.ONE, Vector2(6, 6)), Color("#4ad07a") if yes else StrUi.EDGE)
	if yes:
		on.draw_rect(Rect2(p + Vector2(2, 4), Vector2(2, 2)), Color.WHITE)
		on.draw_rect(Rect2(p + Vector2(4, 2), Vector2(2, 3)), Color.WHITE)
