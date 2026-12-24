class_name VillageBot
extends RefCounted
## A player made of rules for Reed Village: it walks, fights, talks, trades and crafts with the buttons a person has, and finishes all three jobs.
##   var bot := VillageBot.new(game); await bot.all_jobs()            for the test
##   kit/look/play.sh scene=res://games/reed_village/main.tscn bot=res://games/reed_village/tests/village_bot.gd at=400,900       for pictures

var g: VillageGame
var tree: SceneTree
var bits: int = 0
var told: Array[String] = []             # what went wrong
var falls: int = 0
var _fight: CmbBot = null
var _fight_of: CmbScene = null


static func play(game: Node, _kind: String) -> void:
	var b := VillageBot.new(game as VillageGame)
	await b.steps(30)
	await b.new_game()
	await b.all_jobs()


func _init(game: VillageGame) -> void:
	g = game
	tree = game.get_tree()


func steps(n: int) -> void:
	for i in n:
		_hold()
		await tree.physics_frame


## The hands: in a fight the fighting bot has them, else the way she walks.
func _hold() -> void:
	if g.s == null or not is_instance_valid(g.s.hero):
		return
	if _fight_of != g.s:
		_fight_of = g.s
		_fight = CmbBot.new(g.s, "mixed", 5)
		g.s.hero.control = _bits


func _bits() -> int:
	if g.screens.is_open():
		return 0
	return _fight.bits() if g.is_fighting() else bits


func press(action: String) -> void:
	Input.action_press(action)
	await steps(2)
	Input.action_release(action)
	await steps(3)


func new_game(slot: int = 1) -> void:
	await click("new")
	await click("slot_%d" % slot)
	if g.screens.is_open() and g.screens.top.what == "ask":
		await click("answer_0")
	await steps(4)


## Goes to a button of the open screen with the cross and says yes.
func click(id: String) -> void:
	for i in 60:
		var top := g.screens.top
		if top == null or top.by_id(id) == null:
			break
		var now := tree.root.gui_get_focus_owner()
		if now == top.by_id(id):
			await press("act_jump")
			return
		var to := top.by_id(id).global_position - (now.global_position if now != null else Vector2.ZERO)
		var before := now
		await press("act_down" if to.y > 8 else "act_up" if to.y < -8 else "act_right" if to.x > 0 else "act_left")
		if tree.root.gui_get_focus_owner() == before:
			await press("act_right" if to.x > 0 else "act_left")
	told.append("nobody could press \"%s\" in %s" % [id, g.screens.top.what if g.screens.top != null else "no screen"])


# --- walking ---------------------------------------------------------------------------------------------------------------------------------------

func walk_to(letter: String) -> bool:
	var stuck := 0
	var before := 0.0
	for i in 60 * 90:
		if g.s == null or g.s.hero.st == "dead":
			falls += 1
			await steps(140)
			return false
		var far := g.s.map.spawn(letter).x - g.s.hero.position.x
		if absf(far) < 26.0 and g.s.hero.on_floor and not g.is_fighting():
			bits = 0
			await steps(12)
			return true
		bits = ActInput.RIGHT if far > 0 else ActInput.LEFT
		stuck = stuck + 1 if absf(g.s.hero.position.x - before) < 1.0 and not g.is_fighting() else 0
		before = g.s.hero.position.x
		if stuck > 3 and stuck % 40 < 22:
			bits |= ActInput.JUMP
		if g.screens.is_open():
			await talk_on([])
		await steps(1)
	bits = 0
	told.append("never came to %s in %s" % [letter, g.tale.now.room])
	return false


func use(letter: String) -> void:
	await walk_to(letter)
	await press("act_up")


## Through a door, and back up on her feet if she fell on the way.
func through(letter: String, to: String) -> void:
	for i in 4:
		await use(letter)
		await steps(6)
		if g.tale.now.room == to:
			return
	told.append("the door %s does not lead to %s" % [letter, to])


# --- talking ---------------------------------------------------------------------------------------------------------------------------------------

## Reads on; at each choice the next number of `answers`, or the first.
func talk_on(answers: Array) -> void:
	var left := answers.duplicate()
	for i in 200:
		var box := g.screens.top as TalTalkBox
		if box == null:
			return
		if box.choices.is_empty():
			await press("act_jump")
		else:
			await click("answer_%d" % (left.pop_front() if not left.is_empty() else 0))


func talk(person: String, answers: Array = []) -> void:
	var at := g.tale.people.where(person)
	if at.get("room", "") != g.tale.now.room:
		told.append("%s is not in %s" % [person, g.tale.now.room])
		return
	await use(at.letter)
	if not g.screens.is_open():
		told.append("%s did not speak" % person)
	await talk_on(answers)


# --- the three jobs --------------------------------------------------------------------------------------------------------------------------------

func all_jobs() -> void:
	await nets()
	await coat()
	await bell()


func nets() -> void:
	await use("T")                         # the stone: saved
	await click("answer_0")
	await talk("dorrit")
	await through("E", "reeds")
	await use("T")
	await click("answer_0")
	for i in 5:                             # the first group is three nibblers
		await walk_to("1")
		if g.tale.quests.is_in("nets", "at 2"):
			break
	await through("W", "street")
	await talk("dorrit")


func coat() -> void:
	await talk("hessa")
	if g.screens.is_open():
		await press("act_dash")             # out of the workbench: something is missing
	for i in 6:
		if g.tale.bag.count("scale") >= 3:
			break
		await through("E", "reeds")
		await walk_to("1")
		await through("W", "street")
	await talk("cobb")
	for i in 2 - g.tale.bag.count("cord"):
		await click("line_cord")
	await press("act_dash")
	await talk("hessa")
	await click("line_reed_coat")
	await click("answer_0")
	await press("act_dash")
	await talk("hessa")


func bell() -> void:
	await talk("ormund")
	await through("E", "reeds")
	for i in 4:
		await through("G", "old_ferry")
		if g.tale.now.room == "old_ferry":
			break
	await use("c")
	for i in 60 * 20:                       # the lock: press while the light is over the gap
		var lock := g.screens.top as TalLockScreen
		if lock == null:
			break
		if lock.lock.is_over() and lock._end == 0:
			await press("act_jump")
		await steps(1)
	await steps(60)
	await talk_on([])
	await through("W", "reeds")
	await through("W", "street")
	await talk("ormund")
