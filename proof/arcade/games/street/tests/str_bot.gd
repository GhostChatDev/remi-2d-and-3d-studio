extends RefCounted
## Plays Lantern Row with the buttons of player 1 only, through the Input actions a person uses. In a fight it asks
## the computer player of the kit what to press; on every other page it presses OK.

var game: StrGame
var pages: Array[String] = []           # names of the pages in the order they came
var _brain: FightCpu
var _of: StrMatch
var _level: int
var _tick: int = 0


func _init(g: StrGame, level: int) -> void:
	game = g
	_level = level


func press(bits: int) -> void:
	for action in ["up", "down", "left", "right", "lp", "hp", "lk", "hk", "lantern", "super"]:
		var id := StrPad.action_name(0, action)
		if bits & int(StrPad.BITS[action]):
			Input.action_press(id)
		else:
			Input.action_release(id)


func let_go() -> void:
	press(0)
	Input.action_release("str_ok")


func one() -> void:
	_tick += 1
	var top := game.top()
	var name: String = top.get_script().get_global_name()
	if pages.is_empty() or pages[-1] != name:
		pages.append(name)
	if top is StrFight:
		Input.action_release("str_ok")
		var m := (top as StrFight).match_
		if m != _of:
			_of = m
			_brain = FightCpu.new(_level, 11 + pages.size())
		press(_brain.think(m.sim, 0) if m.slow == 0 else 0)
		return
	press(0)
	if _tick % 6 == 0:
		Input.action_press("str_ok")
	elif _tick % 6 == 3:
		Input.action_release("str_ok")
