extends TestKit
## Menus through the real buttons: two players choose and fight, pause, options, new keys, the practice room, the way back to the arcade.

var game: ArnMain


func hit(id: String, wait: int = 3) -> void:
	await tap("arn_" + id, 2)
	await frames(wait)


func row(id: String) -> void:
	for i in 40:
		if game.menu.id_at() == id:
			return
		await hit("p1_down", 1)
	check(false, "there is a line %s in %s" % [id, game.over])


func run() -> void:
	ArnSave.path = "user://arena_test_menus.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
	game = load("res://games/arena/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)
	await _options()
	await _one_back()
	await _versus()
	await _practice()
	await _browser()
	await _leave()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))


## In a web page there is no line: it says so, and offers nothing that cannot work.
func _browser() -> void:
	ArnMeet.in_browser = true
	game._open_title()
	await frames(5)
	await row("online")
	await hit("yes")
	check(game.over == "online" and game.menu.rows.size() == 1 and game.menu.id_at() == "done", "in a browser the online page offers only the way back")
	check(game.menu.rows[0].hint.contains("web page"), "and says why")
	game.meet.choose("host")
	check(game.meet.net == null and game.meet.note == "", "no door is opened and no false reason given")
	await hit("yes")
	check(game.over == "title", "back to the title")
	ArnMeet.in_browser = false
	ArnPad.pretend_thumbs = true
	check(ArnLesson.keys_of("3+RP") == "HAND R" and ArnLesson.keys_of("4") == "Left" and not ArnLesson.way_out().contains("Esc"), "whoever has only thumbs reads the names on the glass: %s" % ArnLesson.keys_of("3+RP"))
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://games/arena/game.json")).get("touch", {})
	for b: Array in layout.get("play", {}).get("buttons", []):
		check(b[1] in ArnPad.THUMBS.values(), "%s on the glass is the word of the lessons" % b[1])
	ArnPad.pretend_thumbs = false


## A real key, held for 2 steps. An action alone would miss that Escape means "no" and "pause" at once.
func key(code: Key, wait: int = 4) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2 if down else wait)


func _options() -> void:
	await row("how")
	await hit("yes")
	check(game.over == "how", "how to play opens")
	await hit("no")
	check(game.over == "title" and game.menu.id_at() == "how", "and closes on the same line")
	await row("options")
	await hit("yes")
	await hit("p1_left")
	check(ArnSave.data.music == 6 and SndBox.volume("Music") < 0.65, "music is quieter")
	await row("calm")
	await hit("p1_right")
	check(ArnSave.data.calm and game.fight.fx.calm and game.fight.camera.calm, "less motion works at once")
	await hit("p1_right")
	await row("keys0")
	await hit("yes")
	await row("throw")
	await hit("yes")
	check(game.waiting_for == "throw", "it asks for a new key")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
	var up := e.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)
	check(game.waiting_for == "" and ArnPad.binding(0, "throw") == "k%d" % KEY_G, "and takes it")
	await hit("no")
	await hit("no")
	check(game.over == "title" and FileAccess.file_exists(ArnSave.path), "options are written when they close")


## One Escape undoes one choice, for one player who chooses for both.
func _one_back() -> void:
	await row("ladder")
	await hit("yes", 30)
	await hit("yes", 10)
	check(game.over == "setup", "one choice, and the long night can begin")
	await key(KEY_ESCAPE, 30)
	check(game.screen == ArnMain.Screen.SELECT and game.over == "" and game.picked[0] < 0, "Escape goes back to the choice, not to the title")
	await key(KEY_ESCAPE, 30)
	check(game.screen == ArnMain.Screen.TITLE, "and the next one to the title")
	await row("cpu")
	await hit("yes", 30)
	await hit("yes", 10)
	await hit("yes", 10)
	await key(KEY_ESCAPE, 20)
	check(game.over == "" and game.picked[0] >= 0 and game.picked[1] < 0, "choosing two: Escape takes back the second only")
	await key(KEY_ESCAPE, 20)
	await key(KEY_ESCAPE, 30)
	check(game.screen == ArnMain.Screen.TITLE, "and two more lead to the title")


func _versus() -> void:
	await row("versus")
	await hit("yes", 30)
	check(game.screen == ArnMain.Screen.SELECT, "the choice of characters")
	await hit("p1_right")
	await hit("p2_right")
	await hit("p2_right")
	await hit("p2_lp", 20)
	check(game.picked[1] == 3 and game.picked[0] < 0, "player 2 has chosen with his own buttons, player 1 has not")
	await hit("p1_lp", 10)
	check(game.over == "setup" and game.picked[0] == 1, "both ready")
	await key(KEY_ESCAPE, 20)
	check(game.screen == ArnMain.Screen.SELECT and game.over == "" and game.picked[0] == 1 and game.picked[1] < 0, "Escape takes back one choice, not everything")
	await hit("p2_lp", 10)
	check(game.over == "setup" and game.picked[1] == 3, "and it can be made again")
	await hit("yes", 30)
	check(game.fight.sim.fighters[0].data.id == "idris" and game.fight.sim.fighters[1].data.id == "orso", "Idris against Orso")
	while game.fight.sim.phase_id == FightSim.INTRO:
		await physics_frame
	var x: Array[int] = [game.fight.sim.fighters[0].x, game.fight.sim.fighters[1].x]
	Input.action_press("arn_p2_left")
	await frames(20)
	Input.action_release("arn_p2_left")
	check(game.fight.sim.fighters[1].x < x[1] - 100 and game.fight.sim.fighters[0].x == x[0], "player 2 walks, player 1 stands")
	await hit("pause")
	var at: int = game.fight.sim.step_no
	await frames(10)
	check(game.over == "pause" and game.fight.sim.step_no == at, "pause stops the fight")
	await row("moves")
	await hit("yes")
	check(game.menu.rows.size() == ArnCast.data("idris").moves.size(), "all %d moves are in the list" % game.menu.rows.size())
	await hit("p1_right")
	check(game.menu.rows.size() == ArnCast.data("orso").moves.size(), "and those of the other one")
	await hit("no")
	await hit("pause")
	check(game.over == "" , "and it goes on")
	for i in 3:
		await key(KEY_ESCAPE)
		check(game.over == "pause", "Escape opens the pause")
		await key(KEY_ESCAPE)
		at = game.fight.sim.step_no
		await frames(5)
		check(game.over == "" and game.fight.sim.step_no >= at + 4, "and Escape closes it, and the fight runs")
	await key(KEY_ESCAPE)
	Input.action_press("arn_p1_lp")                    # "Go on" with the punch button, and hold it
	await frames(8)
	var still: bool = game.over == "" and game.fight.sim.fighters[0].move() == null
	Input.action_release("arn_p1_lp")
	await frames(3)
	await tap("arn_p1_lp", 2)
	await frames(2)
	check(still and game.fight.sim.fighters[0].move() != null, "the punch that closes the pause is no punch in the fight, the next one is")
	game.fight.sim.wins = [2, 0]
	game.fight.sim.fighters[1].hp = 0
	for i in 700:
		await physics_frame
		if game.over == "result":
			break
	check(game.over == "result" and game.result.title.begins_with("IDRIS"), "the winner is named: %s" % game.result.get("title", ""))
	await row("title")
	await hit("yes", 30)
	check(game.screen == ArnMain.Screen.TITLE, "back at the title")


func _practice() -> void:
	await row("practice")
	await hit("yes", 30)
	await hit("p1_lp", 10)
	await hit("p1_lp", 10)
	await hit("yes", 40)
	var p: ArnPractice = game.practice
	check(p != null and game.fight.sim.rules.round_steps == 0, "the practice room has no clock")
	# a dummy that guards: the measured numbers are those of the data
	for row_now: Array in [["rp", 2, "cross", false], ["rp", 0, "cross", true], ["lp", 0, "jab", true], ["lp", 2, "jab", false]]:
		p.dummy = row_now[1]
		p.reset()
		game.fight.sim.fighters[0].x = -400
		game.fight.sim.fighters[1].x = 400
		await frames(3)
		await tap("arn_p1_" + row_now[0], 2)
		await frames(70)
		var m: FightMove = game.fight.sim.fighters[0].data.get_move(row_now[2])
		var wanted: int = m.adv_hit if row_now[3] else m.adv_block
		check(p.advantage == wanted and p.info.name == m.name, "%s %s: measured %s, the data say %+d" % [m.name, "hits" if row_now[3] else "is guarded", str(p.advantage), wanted])
	await hit("boxes")
	check(game.fight.show_boxes and game.fight._boxes_node.visible, "boxes can be seen")
	await hit("record")
	await tap("arn_p1_rk", 2)
	await frames(20)
	await hit("record")
	check(not p.recording and p.dummy == 7 and p.record.size() > 20, "a record of %d steps" % p.record.size())
	var kicked: bool = false
	for i in 120:
		await physics_frame
		var m: FightMove = game.fight.sim.fighters[1].move()
		kicked = kicked or m != null and m.buttons == FightInput.RK
	check(kicked, "the dummy does what was recorded")
	await hit("reset")
	check(game.fight.sim.fighters[0].x == -1000, "and both are back at their places")
	await hit("pause")
	await row("title")
	await hit("yes", 30)


func _leave() -> void:
	await hit("no", 30)
	await frames(5)
	check(current_scene is Launcher or current_scene != null and current_scene.scene_file_path == Launcher.MAIN, "Escape at the title goes back to the arcade")
