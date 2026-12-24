extends SceneTree
## Headless tests of the story: the file has no dead ends, every choice works, all endings are reached.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_story.gd

const MAX_CHARS: int = 100   # per box, from 06 section 5

var yard: Yard
var failures: int = 0


func _initialize() -> void:
	TranslationServer.set_locale("en")
	yard = (load("res://main.tscn") as PackedScene).instantiate() as Yard
	root.add_child(yard)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(2)


func _run() -> void:
	await _frames(2)
	yard.game.save_path = "user://test_story_save.json"
	_test_file()
	_test_every_path()
	await _test_in_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_story_save.json"))
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _test_file() -> void:
	var texts := YardStory.read_strings(YardStory.STRINGS)
	var r := DialogueRunner.new()
	_check(r.load_file(YardStory.STORY), "the story file opens")
	var found := r.problems(texts, MAX_CHARS)
	_check(found.is_empty(), "%d lines, %d languages, no mistakes %s" % [r.data.nodes.size(), texts.size(), found])
	# The checker itself must notice mistakes.
	r.data.nodes["fetch"].next = "nowhere"
	r.data.nodes["lost"] = {"speaker": "", "text": "no_such_text", "next": ""}
	texts.fr.erase("again")
	texts.en["place"] = "x".repeat(MAX_CHARS + 1)
	_check(r.problems(texts, MAX_CHARS).size() == 4, "4 planted mistakes, %d found" % r.problems(texts, MAX_CHARS).size())


## Plays every possible conversation, before and after the key, and collects the endings.
func _test_every_path() -> void:
	var endings: Dictionary = {}
	var count := [0, 0]   # conversations, longest run of boxes
	var r := DialogueRunner.new()
	r.load_file(YardStory.STORY)
	for before: Dictionary in _walk(r, {}, "entry", count) + [{}]:
		var with_key := before.duplicate()
		with_key["key"] = true
		for after: Dictionary in _walk(r, with_key, "entry", count) + [with_key]:
			r.flags = after.duplicate()
			r.start("endings")
			endings[r.node_id] = true
	_check(endings.size() == 3, "%d conversations played, endings reached: %s" % [count[0], endings.keys()])
	_check(count[1] <= 5, "the longest talk is %d boxes (limit 5)" % count[1])


func _walk(r: DialogueRunner, flags: Dictionary, list: String, count: Array) -> Array:
	var done: Array = []
	r.flags = flags.duplicate()
	r.start(list)
	var stack: Array = [[r.node_id, r.flags.duplicate(), 1]]
	while not stack.is_empty():
		var s: Array = stack.pop_back()
		if s[0] == "":
			done.append(s[1])
			count[0] += 1
			count[1] = maxi(count[1], s[2] - 1)
			continue
		r.node_id = s[0]
		r.flags = s[1].duplicate()
		for i in maxi(1, r.choices().size()):
			r.node_id = s[0]
			r.flags = s[1].duplicate()
			if r.choices().is_empty():
				r.advance()
			else:
				r.choose(i)
			stack.append([r.node_id, r.flags.duplicate(), s[2] + 1])
	return done


func _stand(pos: Vector3) -> void:
	yard.player.velocity = Vector3.ZERO
	yard.player.global_position = Vector3(pos.x, YardPlayer.HEIGHT * 0.5 + 0.01, pos.z)
	await _frames(3)


func _test_in_game() -> void:
	var story := yard.story
	var game := yard.game
	var near := YardStory.ODRUN_POS + Vector3(0.0, 0.0, 1.2)
	game.retry()
	await _frames(2)
	_check(not story.prompt.visible, "far from Odrun: no talk prompt")
	await _press("interact")
	_check(not game.talking, "far from Odrun: the talk key does nothing")
	await _stand(near)
	_check(story.prompt.visible, "1.2 m from Odrun: the prompt shows")
	await _press("interact")
	_check(game.talking and story.box.visible, "the talk key opens the box")
	var clock := game.hazard_time
	await _frames(30)
	_check(game.hazard_time == clock, "the hazard and the clock wait while people talk")
	story.box.press()
	_check(story.box.text_label.visible_ratio == 1.0 and story.runner.node_id == "meet_1", "first press finishes the line")
	await _press("ui_accept")
	story.box.press()
	_check(story.box.choice_box.get_child_count() == 3, "the second line offers %d choices" % story.box.choice_box.get_child_count())
	await _press("ui_down")
	await _press("ui_down")
	await _press("ui_accept")
	_check(story.runner.flags.has("kind"), "down, down, accept picks the third choice")
	for i in 6:
		if game.talking:
			await _press("ui_accept")
	await _frames(6)
	_check(not game.talking and yard.player.controls_enabled, "the talk ends and the player can move")
	_check(yard.player.is_on_floor() and yard.player.velocity.y == 0.0, "the press that closed the box is not a jump")
	_check(story.quest.text == "Bring back the lamp key.", "quest line: " + story.quest.text)
	await _stand(RunGame.PICKUP_POS)
	await _stand(near)
	_check(story.quest.text == "Ask Odrun where the light should go.", "quest line with the key: " + story.quest.text)
	story.talk()
	var seen: Array = []
	while story.box.visible and story.runner.choices().is_empty():
		seen.append(story.runner.node_id)
		story.box.press()
	_check(seen.has("key_kind"), "he remembers the kind answer")
	story.box.press()
	(story.box.choice_box.get_child(0) as Button).pressed.emit()
	story.box.press()
	story.box.press()
	await _frames(4)
	await _stand(RunGame.EXIT_POS)
	_check(game.state == RunGame.State.WON and story.runner.node_id == "end_send_1", "the gate plays the ending of the choice: " + story.runner.node_id)
	game.retry()
	await _frames(2)
	_check(not story.box.visible and story.runner.flags.is_empty(), "retry closes the ending and forgets the run")
	TranslationServer.set_locale("fr")
	await _frames(2)
	_check(story.quest.text == "Quelqu'un attend près du mur.", "French: " + story.quest.text)
