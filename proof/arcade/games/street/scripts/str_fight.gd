class_name StrFight
extends StrPage
## A fight as a page: takes the buttons, runs the match, pauses, and says what happens afterwards.

var mode: String = "versus"            # arcade, versus, cpu, online, practice, lesson, trial, demo
var plan: Dictionary = {}
var match_: StrMatch
var ladder: StrLadder
var session: StrSession                # online
var tally: Array[int] = [0, 0]         # matches won in a row of rematches
var _after: int = 0
var _asked: bool = false
var _winner: int = -1


static func make(with_plan: Dictionary, for_mode: String) -> StrFight:
	var f := StrFight.new()
	f.plan = with_plan
	f.mode = for_mode
	return f


func open() -> void:
	_begin()
	if mode not in ["lesson", "demo"] and not game.save.data.fought:
		game.save.data.fought = true              # no longer new: the menu starts with the arcade
		game.save.write()


## Eleven tasks with Suna; goes on where the last evening ended.
static func lessons(from: int) -> StrFight:
	return StrFight.make({"ids": StrLessons.WHO, "stage": "market", "practice": true, "from": from}, "lesson")


## The combos of one fighter, one after another.
static func trials(id: String, costume: int, from: int) -> StrFight:
	return StrFight.make({"ids": [id, StrTrials.rival(id)], "costumes": [costume, 0], "stage": StrLadder.home(id), "practice": true, "from": from}, "trial")


func _coach() -> void:
	var trial := mode == "trial"
	var c := StrCoach.new(match_, StrTrials.tasks(plan.ids[0]) if trial else StrLessons.tasks(), plan.from)
	c.tag = "TRIAL" if trial else "LESSON"
	match_.coach = c
	c.solved.connect(func(n: int) -> void: game.save.learned(plan.ids[0] if trial else "lessons", n))
	c.finished.connect(func() -> void: game.push(StrPause.learned(self)))


func _begin() -> void:
	if match_ != null:
		match_.queue_free()
	plan.calm = game.calm()
	match_ = StrMatch.make(plan)
	if session != null:
		session.begin(match_)
	match_.show_behind_parent = true
	add_child(match_)
	if mode in ["lesson", "trial"]:
		_coach()
	_after = 0
	_asked = false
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
	elif match_.coach != null and game.pad.pressed & StrPad.RESET:
		match_.coach.begin(match_.coach.at)
	elif mode == "practice" and game.pad.pressed & StrPad.RESET:
		match_.practice.reset()
	_run([0, 0] if mode == "demo" else [game.pad.held(0), game.pad.held(1)])


## Online the fight goes on under the pause and under the question what comes next.
func beneath() -> void:
	if session != null:
		_run([0, 0])


func _run(bits: Array) -> void:
	match_.step(bits[0], bits[1])
	if session != null:
		session.after_step()
		if session.gone != "" and not session.told:
			_other_is_gone()
			return
	if _after > 0:
		_after += 1
		if _after >= 50 and not _asked and mode != "demo" and (session == null or session.bout.may_leave()):
			_what_now()


## The line is dead, whatever page is open: say why, and only the way out is left.
func _other_is_gone() -> void:
	session.told = true
	while game.top() != self:
		game.pop()
	_asked = true
	game.push(StrOnline.gone(self))


func _what_now() -> void:
	_asked = true
	if session != null:
		session.count(_winner)
		game.push(StrOnline.after(self, _winner))
		return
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
	if match_ != null and match_.coach != null:
		match_.coach.draw(self)
	if mode == "demo" and age / 40 % 3 != 2:
		SprFont.draw(self, "DEMO: PRESS A BUTTON", Vector2(240, 46), StrUi.GOLD, {"align": 0.5, "outline": StrUi.INK})
	elif session != null:
		StrOnline.draw_line(self, session)
	elif mode == "versus" and tally[0] + tally[1] > 0:
		StrUi.text(self, "%d : %d" % tally, Vector2(240, 34), StrUi.PALE, 0.5)
