extends TestKit
## The first lessons through the real buttons: whoever does the wrong thing stays where he is, whoever does the right thing gets on.

var game: ArnMain
var _came: int = 0


func run() -> void:
	ArnSave.path = "user://arena_test_lesson.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
	game = load("res://games/arena/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)
	check(game.menu.id_at() == "lesson", "for somebody new the lessons are the first line")
	await tap("arn_yes", 2)
	await frames(40)
	check(game.lesson != null and game.lesson.at == 0, "and they begin at once")
	if game.lesson == null:
		return
	var right: Dictionary = {"walk": _walk, "guard": _stand, "low": _crouch, "side": _aside, "punish": _punish, "throw": _throw, "break": _break, "launch": _launch, "juggle": _juggle, "lantern": _lantern}
	var wrong: Dictionary = {"walk": _stand, "guard": _crouch_only, "low": _stand, "side": _stand, "punish": _stand, "throw": _jab, "break": _stand, "launch": _jab, "juggle": _launch, "lantern": _jab}
	for i in ArnLesson.STEPS.size():
		var s: Dictionary = game.lesson.step()
		check(game.lesson.at == i and wrong.has(s.id), "step %d is %s" % [i + 1, s.id])
		if game.lesson.at != i:
			return
		_came = 0
		check(await _do(wrong[s.id], i, 330) < 0 and (_came > 0 or not s.has("move")), "%s: the wrong thing does not count (he came %d times)" % [s.name, _came])
		var steps: int = await _do(right[s.id], i, 2400)
		check(steps > 0, "%s: done after %.0f seconds" % [s.name, steps / 60.0])
		if steps < 0:
			print(game.lesson.note, " ", game.fight.sim.fighters[0].state, " ", game.fight.sim.fighters[1].state, " gap ", game.fight.sim.gap)
			return
	await frames(ArnLesson.CHEER + 5)
	check(game.over == "result" and game.result.title.contains("ENOUGH"), "the end is said")
	check(ArnSave.data.lesson == ArnLesson.STEPS.size(), "and kept")
	await tap("arn_yes", 2)
	await frames(30)
	check(game.screen == ArnMain.Screen.SELECT and game.mode == "ladder", "the next line leads to the Long Night")
	check(ArnLesson.keys_of("3+RP+5+LP") == "S + D + I,  U", "keys are named as they are set: %s" % ArnLesson.keys_of("3+RP+5+LP"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))


## Plays until the step is done: how many steps it took, or -1.
func _do(how: Callable, at: int, most: int) -> int:
	if most < 1000:
		game.lesson.go_to(at)
	var i: int = 0
	while i < most:
		var bits: int = how.call(game.fight.sim, game.fight.sim.fighters[0], game.fight.sim.fighters[1], i)
		_came += int(game.fight.sim.fighters[1].state == FightBody.State.ATTACK and game.fight.sim.fighters[1].t == 2)
		_hold(bits)
		await physics_frame
		i += 1
		if game.lesson.cheer > 0:
			_hold(0)
			if most < 1000:
				return i
			while game.lesson.cheer > 0:
				await physics_frame
			return i
	_hold(0)
	if most < 1000:
		game.lesson.go_to(at)
	await frames(3)
	return -1


func _hold(bits: int) -> void:
	for move: String in ["up", "down", "left", "right", "lp", "rp", "lk", "rk"]:
		if bits & ArnPad.BITS[move]:
			Input.action_press("arn_p1_" + move)
		else:
			Input.action_release("arn_p1_" + move)


const B: Dictionary = ArnPad.BITS


func _stand(_sim: FightSim, _me: FightBody, _it: FightBody, _i: int) -> int:
	return 0


func _walk(sim: FightSim, _me: FightBody, _it: FightBody, _i: int) -> int:
	return B.left if game.lesson._near else B.right


func _crouch_only(_sim: FightSim, _me: FightBody, _it: FightBody, _i: int) -> int:
	return B.down


func _crouch(_sim: FightSim, _me: FightBody, it: FightBody, _i: int) -> int:
	return B.down | B.left if it.state == FightBody.State.ATTACK else 0


func _aside(_sim: FightSim, me: FightBody, it: FightBody, _i: int) -> int:
	return B.up if it.state == FightBody.State.ATTACK and it.t in [4, 5] and me.is_free() else 0


func _punish(_sim: FightSim, me: FightBody, it: FightBody, _i: int) -> int:
	return B.lp if it.state == FightBody.State.ATTACK and it.t > it.move().startup + 4 and _i % 4 < 2 else 0


func _near(sim: FightSim, me: FightBody, gap: int, then: int, i: int) -> int:
	if sim.gap > gap:
		return B.right
	return then if i % 8 < 3 and me.is_free() else 0


func _jab(sim: FightSim, me: FightBody, _it: FightBody, i: int) -> int:
	return _near(sim, me, 750, B.lp, i)


func _throw(sim: FightSim, me: FightBody, _it: FightBody, i: int) -> int:
	return _near(sim, me, 760, B.lp | B.lk, i)


func _break(_sim: FightSim, me: FightBody, _it: FightBody, i: int) -> int:
	return B.lp if me.state == FightBody.State.HELD and i % 6 < 3 else 0


func _launch(sim: FightSim, me: FightBody, it: FightBody, i: int) -> int:
	if it.state in [FightBody.State.LAUNCHED, FightBody.State.DOWN]:
		return 0
	return _near(sim, me, 760, B.down | B.right | B.rp, i)


func _juggle(sim: FightSim, me: FightBody, it: FightBody, i: int) -> int:
	if it.state != FightBody.State.LAUNCHED:
		return _launch(sim, me, it, i)
	if me.move() != null and me.move().id == "jab":
		return B.rp if me.t > 5 and i % 4 < 2 else 0
	if not me.is_free():
		return 0
	return B.lp if i % 4 < 2 else 0


func _lantern(sim: FightSim, me: FightBody, _it: FightBody, i: int) -> int:
	return _near(sim, me, 800, B.rp | B.lk, i)
