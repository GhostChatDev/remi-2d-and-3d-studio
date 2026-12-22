class_name StrFight
extends StrPage
## A fight as a page: takes the buttons, runs the match, pauses, and says what happens afterwards.

var mode: String = "versus"            # arcade, versus, cpu, practice, demo
var plan: Dictionary = {}
var match_: StrMatch
var ladder: StrLadder
var tally: Array[int] = [0, 0]         # matches won in a row of rematches
var _after: int = 0
var _winner: int = -1


static func make(with_plan: Dictionary, for_mode: String) -> StrFight:
	var f := StrFight.new()
	f.plan = with_plan
	f.mode = for_mode
	return f


func open() -> void:
	_begin()


func _begin() -> void:
	if match_ != null:
		match_.queue_free()
	plan.calm = game.calm()
	match_ = StrMatch.make(plan)
	match_.show_behind_parent = true
	add_child(match_)
	_after = 0
	match_.ended.connect(func(winner: int) -> void:
		_winner = winner
		_after = 1)
	var shadow: bool = plan.get("costumes", [0, 0])[1] == 2
	SndBox.music("boss" if shadow else StrMatch.STAGE_MUSIC[plan.stage])


func back_on_top() -> void:
	match_.calm = game.calm()
	match_.stage.calm = game.calm()


func pause() -> void:
	if mode == "demo" or _after > 0:
		return
	SndBox.play("menu", null, 0.0)
	game.push(StrPause.over(self))


func step() -> void:
	if mode == "demo":
		if game.pad.pressed != 0 or game.pad.fresh[0] != 0 or game.pad.fresh[1] != 0 or _after > 90:
			game.pop()
			return
	elif game.pad.pressed & StrPad.PAUSE:
		pause()
		return
	elif mode == "practice" and game.pad.pressed & StrPad.RESET:
		match_.practice.reset()
	var bits := [0, 0] if mode == "demo" else [game.pad.held(0), game.pad.held(1)]
	match_.step(bits[0], bits[1])
	if _after > 0:
		_after += 1
		if _after == 50 and mode != "demo":
			_what_now()


func _what_now() -> void:
	if ladder != null:
		ladder.fought(_winner, match_.sim.step_no)
		return
	if _winner >= 0:
		tally[_winner] += 1
	game.push(StrPause.after(self, _winner))


func rematch() -> void:
	plan.seed = game.next_number()
	_begin()


func paint() -> void:
	if match_ != null and match_.practice != null:
		match_.practice.draw(self)
	if mode == "demo" and age / 40 % 3 != 2:
		SprFont.draw(self, "DEMO: PRESS A BUTTON", Vector2(240, 226), StrUi.GOLD, {"align": 0.5, "outline": StrUi.INK})
	elif mode == "versus" and tally[0] + tally[1] > 0:
		StrUi.text(self, "%d : %d" % tally, Vector2(240, 34), StrUi.PALE, 0.5)
