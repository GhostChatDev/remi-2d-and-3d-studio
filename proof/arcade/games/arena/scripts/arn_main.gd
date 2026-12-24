class_name ArnMain
extends Node
## Last Lantern: goes from the title to the choice of characters, the fights, the story and back. The scenes themselves are ArnFight and ArnShow.

enum Screen { TITLE, SELECT, STORY, FIGHT, ENDING }

const FADE: int = 14                  ## steps to black
const DEMO_STEPS: int = 60 * 40

var screen: Screen = Screen.TITLE
var over: String = "title"            ## the list that is open: title pause options keys moves how result setup practice, "" none
var mode: String = "ladder"           ## ladder, versus, cpu, online, practice, lesson
var cursor: PackedInt32Array = [0, 1]
var picked: PackedInt32Array = [-1, -1]
var level: int = 2
var place: String = "garden"
var ladder: ArnLadder
var pages: Array[Dictionary] = []
var page: int = 0
var result: Dictionary = {}
var waiting_for: String = ""          ## the button that gets a new key
var keys_for: int = 0
var fight: ArnFight
var show_room: ArnShow
var hud := ArnHud.new()
var flat := ArnPages.new()
var menu := ArnMenu.new()
var practice: ArnPractice
var meet: ArnMeet
var lesson: ArnLesson
var clock: int = 0

var _cpus: Array[FightCpu] = [null, null]
var _faces: Dictionary = {}
var _layer := CanvasLayer.new()
var _black := ColorRect.new()
var _fade: int = 0                    ## counts down; the change happens in the middle
var _then: Callable
var _stack: Array[String] = []
var _moves_of: int = 0
var _opened_at: int = 0
var _deaf: int = 0                    ## steps in which no list listens: the key that was just written is no answer
var _let_go: PackedInt32Array = [0, 0] ## buttons still held from a list that has just closed
var _rng := RandomNumberGenerator.new()
var _msaa_was: Viewport.MSAA


func _ready() -> void:
	meet = ArnMeet.new(self)
	ArnSave.load_all()
	ArnPad.ready_up()
	ArnSave.use_volumes()
	RigClips.warm()
	_rng.randomize()
	level = ArnSave.data.level
	_msaa_was = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(_layer)
	for c: Control in [hud, flat, menu, _black]:
		_layer.add_child(c)
	flat.main = self
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faces = ArnShow.faces(self)
	menu.chosen.connect(_choose)
	menu.turned.connect(_turn)
	menu.back.connect(_back)
	_open_title()


func _exit_tree() -> void:
	get_viewport().msaa_3d = _msaa_was
	meet.hang_up()
	OS.delay_msec(30)
	meet._close()


func face(id: String, variant: int = 0) -> Texture2D:
	return _faces.get("%s/%d" % [id, variant], _faces["%s/0" % id])


# ---------------------------------------------------------------- every step

func _physics_process(_delta: float) -> void:
	clock += 1
	_fading()
	if not is_inside_tree():                           # the arcade has taken over
		return
	flat.step()
	_deaf = maxi(0, _deaf - 1)
	if waiting_for != "":
		return
	var closed: bool = _fade > FADE / 2 or _deaf > 0 or meet.typing != ""                # nothing is chosen in the dark
	var listed: bool = menu.open                       # one press does one thing: what a list has read, nobody else reads
	if listed:
		menu.step({"x": 0, "y": 0, "yes": false, "no": false} if closed else ArnPad.menu())
	meet.step(closed)
	match screen:
		Screen.TITLE:
			if over == "how" and not closed:
				_leave_how()
			_run_demo()
		Screen.SELECT:
			show_room.step()
			if over == "" and not closed and not listed:
				_step_select()
			if mode == "online":
				meet.step_select()
		Screen.STORY, Screen.ENDING:
			show_room.step()
			if not closed:
				_step_story()
		Screen.FIGHT:
			_step_fight(closed, listed)


func _fading() -> void:
	if _fade > 0:
		_fade -= 1
		@warning_ignore("integer_division")
		if _fade == FADE / 2:
			var change: Callable = _then
			_then = Callable()
			change.call()
	@warning_ignore("integer_division")
	var half: float = FADE / 2
	_black.color.a = 0.0 if _fade == 0 else 1.0 - absf(_fade - half) / half
	_black.visible = _fade > 0


func go(change: Callable) -> void:
	if _then.is_valid():
		return
	_then = change
	_fade = FADE


func busy() -> bool:
	return _fade > 0


func _clear() -> void:
	for node: Node in [fight, show_room, practice, lesson]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	fight = null
	show_room = null
	practice = null
	lesson = null
	hud.fight = null
	hud.visible = false
	menu.close()
	menu.dark = 0.0
	_stack.clear()
	over = ""


func _stage(id: String, night: bool = false) -> ArnStage:
	var s := ArnStage.make(id, night)
	s.set_mirror(s.wet and ArnSave.data.mirror and not ArnSave.data.calm)
	return s


# ---------------------------------------------------------------- title

func _open_title() -> void:
	meet.hang_up()
	result = {}
	_clear()
	screen = Screen.TITLE
	var ids: Array[String] = [ArnCast.PLAYABLE[_rng.randi() % 4], ""]
	ids[1] = ArnCast.PLAYABLE[(ArnCast.PLAYABLE.find(ids[0]) + 1 + _rng.randi() % 3) % 4]
	fight = ArnFight.make(ids, [0, 0], _stage(ArnStage.ids()[_rng.randi() % 3]), _rng.randi() % 9999, 1, 60, ArnSave.data.calm)
	fight.demo = true
	fight.short = true
	_cpus = [FightCpu.new(4, _rng.randi() % 9999), FightCpu.new(4, _rng.randi() % 9999)]
	add_child(fight)
	SndBox.music("menu")
	flat.t = 0
	_open("title")


func _run_demo() -> void:
	fight.tick(_cpus[0].think(fight.sim, 0), _cpus[1].think(fight.sim, 1))
	fight.camera.h_offset = -0.75                      # the words stand at the left
	fight.display()
	if fight.sim.phase_id == FightSim.OVER or fight.real > DEMO_STEPS:
		if not busy() and over == "title":
			go(_open_title)


# ---------------------------------------------------------------- lists

func _open(which: String, keep: bool = false) -> void:
	over = which
	_opened_at = clock
	menu.origin = Vector2(80, 284)
	menu.row_height = 44.0
	menu.letters = 27
	menu.wide = 460.0
	menu.shown = 11
	menu.dark = 0.0
	menu.foot = ""
	var rows: Array[Dictionary] = []
	var head: String = ""
	match which:
		"title":
			if ArnSave.data.lesson < ArnLesson.STEPS.size() and ArnSave.data.ended.is_empty():
				rows.append({"id": "lesson", "text": "First lessons", "hint": "Ten short steps, about five minutes. Best before anything else."})
			rows.append_array([{"id": "ladder", "text": "The Long Night", "hint": "Five fights up to the last lantern, with a story for each of the four."},
				{"id": "cpu", "text": "Single fight", "hint": "Against the computer, on five levels."},
				{"id": "versus", "text": "Two players", "hint": "One keyboard, or a pad each."},
				{"id": "online", "text": "Play online", "hint": "Not in a browser: it needs a direct line." if ArnMeet.in_browser else "Two machines, one address."},
				{"id": "practice", "text": "Practice", "hint": "A dummy that does as it is told, and all the numbers."},
				{"id": "how", "text": "How to play"}, {"id": "options", "text": "Options"}, {"id": "leave", "text": "Back to the arcade"}] as Array[Dictionary])
			if rows[0].id != "lesson":                 # once learned, it moves down to the practice room
				rows.insert(5, {"id": "lesson", "text": "First lessons", "hint": "Ten short steps: guard, throw, launch, lantern."})
			menu.wide = 380.0
			menu.origin.y = 252
			menu.row_height = 39.0
			menu.letters = 25
		"online", "wait":
			menu.origin = Vector2(330, 280)
			menu.dark = 0.6
			menu.wide = 620.0
			head = meet.head(which)
			rows = meet.rows(which)
		"setup":
			menu.origin = Vector2(410, 300)
			menu.dark = 0.45
			head = "THE LONG NIGHT" if mode == "ladder" else "THE FIGHT"
			if mode != "versus" and mode != "practice":
				rows.append({"id": "level", "text": "Computer", "value": "Level %d" % level, "hint": ["Sleepy. Lets you try things.", "Awake. Guards now and then.", "A fair fight.", "Knows your habits.", "Has not lost a lamp yet."][level - 1]})
			if mode != "ladder":
				rows.append({"id": "place", "text": "Place", "value": ArnStage.name_of(place), "hint": ArnStage.line_of(place)})
				menu.wide = 560.0
				menu.origin.x = 360
			rows.append({"id": "start", "text": "Begin"})
		"pause":
			menu.dark = 0.6
			head = "PAUSE"
			rows = [{"id": "go_on", "text": "Go on"}, {"id": "moves", "text": "All moves"}, {"id": "options", "text": "Options"}, {"id": "again", "text": "Choose again"}, {"id": "title", "text": "Leave for the title"}]
			if mode == "online":
				head = "THE FIGHT GOES ON"
				rows = [rows[0], rows[1], rows[2], {"id": "title", "text": "Leave the fight"}]
			if mode == "lesson":
				rows = [rows[0], {"id": "step_on", "text": "Leave out this step"}, {"id": "step_back", "text": "The step before", "off": lesson.at == 0}, rows[1], rows[2], rows[4]]
			if mode == "practice":
				rows.insert(1, {"id": "practice", "text": "The practice room"})
		"practice":
			menu.dark = 0.45
			menu.wide = 600.0
			head = "PRACTICE"
			rows = [{"id": "dummy", "text": "The other one", "value": ArnPractice.DUMMY[practice.dummy]}, {"id": "boxes", "text": "Show boxes", "value": _word(practice.boxes)}, {"id": "panel", "text": "Show numbers", "value": _word(practice.panel)},
				{"id": "side", "text": "Start at the wall", "value": _word(practice.get_meta("wall", false))}, {"id": "reset", "text": "Place both back"}, {"id": "done", "text": "Done"}]
			menu.foot = "Green can be hit, red hits, yellow is about to."
		"options":
			menu.dark = 0.72
			menu.wide = 600.0
			menu.origin.y = 170
			head = "OPTIONS"
			var d: Dictionary = ArnSave.data
			rows = [{"id": "music", "text": "Music", "value": d.music}, {"id": "sound", "text": "Sounds", "value": d.sound}, {"id": "calm", "text": "Less motion", "value": _word(d.calm), "hint": "Less shaking, fewer sparks, softer lights."},
				{"id": "mirror", "text": "Wet floor mirrors", "value": _word(d.mirror), "hint": "Turn off on a slow machine. Counts from the next fight."}, {"id": "rounds", "text": "Rounds to win", "value": d.rounds, "hint": "Counts from the next fight."},
				{"id": "window", "text": "Whole screen", "value": _word(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)},
				{"id": "pad_first", "text": "First pad plays as", "value": "Player %d" % d.pad_first}, {"id": "keys0", "text": "Keys of player 1"}, {"id": "keys1", "text": "Keys of player 2"}, {"id": "keys2", "text": "Buttons of the pads"}, {"id": "done", "text": "Done"}]
		"keys":
			menu.dark = 0.78
			menu.wide = 600.0
			menu.origin.y = 130
			menu.row_height = 40
			menu.shown = 13
			menu.letters = 23
			head = ["PLAYER 1", "PLAYER 2", "PADS"][keys_for]
			for move in ArnPad.MOVES:
				rows.append({"id": move, "text": ArnPad.LABELS[move], "value": ArnPad.label(ArnPad.binding(keys_for, move)), "press": true})
			rows.append({"id": "all_back", "text": "All as it was at first"})
			rows.append({"id": "done", "text": "Done"})
		"moves":
			menu.dark = 0.84
			menu.origin = Vector2(70, 150)
			menu.wide = 1130.0
			menu.row_height = 37
			menu.letters = 20
			menu.shown = 13
			var data: FightData = fight.sim.fighters[_moves_of].data
			head = "%s   %s" % [data.name, "(left and right: the other one)"]
			for m in data.moves:
				rows.append({"id": m.id, "text": m.name, "cmd": _way_to(data, m), "value": "%s   %d dmg   step %d   hit %s   guard %s" % [FightMove.LEVELS[m.level], m.damage, m.startup, ArnPractice._word_of(m), "%+d" % m.adv_block if m.level != FightMove.Level.THROW else "-"]})
		"result":
			menu.origin = Vector2(430, 300)
			menu.wide = 400.0
			rows = result.rows
	menu.show_rows(head, rows, keep)
	if which == "setup" and not keep:
		menu.at = rows.size() - 1                      # whoever just presses on begins at once
	if which == "how":
		menu.close()


static func _word(on: bool) -> String:
	return "yes" if on else "no"


## The whole way to a move: strings begin with the move before.
static func _way_to(data: FightData, m: FightMove) -> String:
	var stance: String = ""
	if m.from & FightMove.From.RUN and not m.from & FightMove.From.STAND:
		stance = "66+"
	elif m.from & FightMove.From.AIR and not m.from & FightMove.From.STAND:
		stance = "9+"
	elif m.from & FightMove.From.SIDE and not m.from & FightMove.From.STAND:
		stance = "8+"
	if m.from != 0:
		return stance + m.cmd
	for before in data.moves:
		for n: Array in before.next:
			if n[2] == m.index and before != m:
				var press: String = "" if n[1] in [0, 5] else "+%d" % n[1]
				for id: String in FightInput.NAMES:
					if n[0] & int(FightInput.NAMES[id]):
						press += "+" + id
				return _way_to(data, before) + "+5" + press
	return m.cmd


func _sub(which: String) -> void:
	_stack.append(over)
	_open(which)


func _back() -> void:
	match over:
		"title":
			go(_leave)
		"pause":
			_open_none()
		"setup":
			menu.close()
			over = ""
			picked[1 if mode != "ladder" else 0] = -1
		"options", "keys":
			ArnSave.write()
			_pop()
		"result":
			pass
		"wait":
			meet.choose("stop")
		_:
			_pop()


func _pop() -> void:
	var to: String = _stack.pop_back() if not _stack.is_empty() else "title"
	_open(to)
	menu.at = clampi(menu.get_meta("at_" + to, 0), 0, menu.rows.size() - 1)


func _open_none() -> void:
	for i in 2:
		_let_go[i] = ArnPad.bits(i) & ~15             # directions may stay held: a guard goes on
	menu.close()
	over = ""


func _leave() -> void:
	set_physics_process(false)
	ArnSave.write()
	SndBox.stop_music()
	get_tree().change_scene_to_file(Launcher.MAIN)


func _choose(id: String) -> void:
	menu.set_meta("at_" + over, menu.at)
	match over:
		"title":
			match id:
				"leave":
					go(_leave)
				"how", "options", "online":
					_sub(id)
				_:
					mode = id
					go(_open_select if id != "lesson" else _open_lesson)
		"online", "wait":
			meet.choose(id)
		"setup":
			ArnSave.data.level = level
			go(_begin)
		"pause":
			match id:
				"go_on":
					_open_none()
				"step_on", "step_back":
					_open_none()
					if id == "step_on" and lesson.at == ArnLesson.STEPS.size() - 1:
						_lessons_done()
					else:
						lesson.go_to(lesson.at + (1 if id == "step_on" else -1))
				"again":
					go(_open_select)
				"title":
					go(_open_title)
				_:
					_sub(id)
		"practice":
			if id == "reset":
				_place_back()
			_stack.clear()
			_open_none()
		"options":
			if id.begins_with("keys"):
				keys_for = id.right(1).to_int()
				_sub("keys")
			else:
				_back()
		"keys":
			if id == "done":
				_back()
			elif id == "all_back":
				ArnPad.unbind_all()
				_open("keys", true)
			else:
				waiting_for = id
				menu.visible = false
		"result":
			if mode == "online" and meet.after(id):
				return
			match id:
				"again" when mode == "lesson":
					go(_open_lesson)
				"ladder":
					mode = id
					go(_open_select)
				"again", "next":
					go(_begin if mode != "ladder" else _open_story)
				"select":
					go(_open_select)
				"title":
					go(_open_title)


func _turn(id: String, way: int) -> void:
	var d: Dictionary = ArnSave.data
	match id:
		"level":
			level = wrapi(level + way, 1, 6)
		"place":
			place = ArnStage.ids()[posmod(ArnStage.ids().find(place) + way, 3)]
		"music", "sound":
			d[id] = clampi(d[id] + way, 0, 10)
			ArnSave.use_volumes()
		"calm", "mirror":
			d[id] = not d[id]
			if fight != null and id == "calm":
				fight.set_calm(d.calm)
		"rounds":
			d.rounds = wrapi(d.rounds + way, 1, 4)
		"pad_first":
			d.pad_first = 3 - d.pad_first
			ArnPad.ready_up()
		"window":
			var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"dummy":
			practice.dummy = posmod(practice.dummy + way, ArnPractice.DUMMY.size())
		"boxes", "panel":
			practice.set(id, not practice.get(id))
		"side":
			practice.set_meta("wall", not practice.get_meta("wall", false))
			_place_back()
		_:
			if over == "moves":
				_moves_of = 1 - _moves_of
				_open("moves")
				return
	_open(over, true)


func _input(e: InputEvent) -> void:
	if meet.typing != "" and e is InputEventKey:
		meet.type(e)
		_deaf = 3
		get_viewport().set_input_as_handled()
		return
	if waiting_for == "":
		return
	_deaf = 3
	if e.is_action_pressed("arn_pause") and e is InputEventKey:
		waiting_for = ""
	else:
		var word: String = ArnPad.word_of(e, keys_for == 2)
		if word == "":
			return
		ArnPad.bind(keys_for, waiting_for, word)
		waiting_for = ""
		SndBox.play("select")
	get_viewport().set_input_as_handled()
	_open("keys", true)


func _leave_how() -> void:
	var i: Dictionary = ArnPad.menu()
	if clock > _opened_at + 2 and (i.yes or i.no or ArnPad.hit("pause")):
		SndBox.play("menu")
		_pop()


# ---------------------------------------------------------------- choice of characters

func _open_select() -> void:
	_clear()
	screen = Screen.SELECT
	picked = [-1, -1]
	show_room = ArnShow.make(_stage("temple"), ArnSave.data.calm)
	add_child(show_room)
	SndBox.music("menu")


## Who moves the frame of this side now: a player number, -1 = nobody.
func turn_of(spot: int) -> int:
	if over != "" or picked[spot] >= 0:
		return -1
	if mode == "online":
		return meet.turn_of(spot)
	if mode == "versus":
		return spot
	if spot == 0:
		return 0
	return 0 if mode != "ladder" and picked[0] >= 0 else -1


## Has this side something to show in the choice of characters?
func is_seen(spot: int) -> bool:
	return picked[spot] >= 0 or turn_of(spot) >= 0 or mode == "online" and over == ""


func _step_select() -> void:
	for spot in 2:
		var who: int = turn_of(spot)
		if who < 0:
			continue
		var i: Dictionary = ArnPad.menu(who)
		if who == 0:
			i.yes = i.yes or ArnPad.hit("yes")
			i.no = i.no or ArnPad.hit("no")
		if i.x != 0:
			cursor[spot] = posmod(cursor[spot] + signi(i.x), 5)
			SndBox.play("menu")
		elif i.yes:
			picked[spot] = cursor[spot] if cursor[spot] < 4 else _rng.randi() % 4
			cursor[spot] = picked[spot]
			SndBox.play("select")
			show_room.put(spot, ArnCast.PLAYABLE[picked[spot]], _variant(spot))
			show_room.cheer(spot)
			break
		elif i.no:
			SndBox.play("menu")
			if spot == 1 and mode != "versus" and picked[0] >= 0:
				picked[0] = -1
			else:
				go(_open_title)
			break
	for spot in 2:
		if not is_seen(spot) or cursor[spot] == 4:
			show_room.put(spot, "")
		elif picked[spot] < 0:
			show_room.put(spot, ArnCast.PLAYABLE[cursor[spot]], _variant(spot))
	if mode != "online" and picked[0] >= 0 and (picked[1] >= 0 or mode == "ladder"):
		if mode != "ladder":
			place = ArnCast.HOME[ArnCast.PLAYABLE[picked[1]]]
		_open("setup")


func _variant(spot: int) -> int:
	return 1 if spot == 1 and cursor[0] == cursor[1] else 0


# ---------------------------------------------------------------- the story

func _begin() -> void:
	if mode == "ladder":
		ladder = ArnLadder.new(ArnCast.PLAYABLE[picked[0]], level)
		_open_story()
	else:
		_open_fight()


func _open_story() -> void:
	_clear()
	screen = Screen.STORY
	var next: Dictionary = ladder.next()
	show_room = ArnShow.make(_stage(next.stage, next.night), ArnSave.data.calm)
	add_child(show_room)
	show_room.story = true
	show_room.put(0, ladder.hero)
	pages = []
	if ladder.at == 0 and ladder.tries == 1:
		for text: String in ArnLadder.story().world:
			pages.append({"text": text, "head": "THE LONG NIGHT"})
		pages.append({"text": ladder.person().why, "head": "THE LONG NIGHT"})
	var head: String = "Fight %d of %d    %s" % [ladder.at + 1, ArnLadder.FIGHTS, ArnStage.name_of(next.stage)]
	pages.append({"text": next.words[0], "head": head, "who": ArnCast.data(ladder.hero).name, "tone": ArnCast.color(ladder.hero), "both": true})
	pages.append({"text": next.words[1], "head": head, "who": next.name, "tone": ArnCast.color("shadow" if next.variant == 2 else next.id), "both": true})
	page = 0
	flat.typed = 0.0
	SndBox.music("castle" if ladder.at == 4 else "town")


func _open_ending() -> void:
	_clear()
	screen = Screen.ENDING
	show_room = ArnShow.make(_stage("temple", true), ArnSave.data.calm, true)
	add_child(show_room)
	show_room.put(0, ladder.hero, 0, "win")
	pages = []
	for text: String in ladder.person().ending:
		pages.append({"text": text, "head": ArnCast.data(ladder.hero).name.to_upper()})
	var better: bool = ArnSave.ladder_done(ladder.hero, ladder.level, ladder.tries, ladder.seconds())
	@warning_ignore("integer_division")
	pages.append({"text": "The Lantern burns.\nLevel %d, %d %s, %d:%02d of fighting.%s" % [ladder.level, ladder.tries, "try" if ladder.tries == 1 else "tries", ladder.seconds() / 60, ladder.seconds() % 60, "\nThe best so far!" if better else ""], "head": "THE END"})
	page = 0
	flat.typed = 0.0
	SndBox.music("town")
	SndBox.play("heal")


func _step_story() -> void:
	if screen == Screen.STORY and pages[page].get("both", false):
		var next: Dictionary = ladder.next()
		show_room.put(1, next.id, next.variant)
	var i: Dictionary = ArnPad.menu()
	if ArnPad.hit("pause") and screen == Screen.STORY:
		go(_open_fight)
	elif i.yes or i.no:
		if not flat.story_done():
			flat.typed = 9999.0
		elif page < pages.size() - 1:
			page += 1
			flat.typed = 0.0
			SndBox.play("menu")
		else:
			SndBox.play("select")
			go(_open_fight if screen == Screen.STORY else _open_title)


# ---------------------------------------------------------------- the fight

## Straight to the first step, or to where it was left.
func _open_lesson() -> void:
	picked = [ArnCast.PLAYABLE.find(ArnLesson.HERO), ArnCast.PLAYABLE.find(ArnLesson.OTHER)]
	place = "temple"
	_open_fight()


func _lessons_done() -> void:
	ArnSave.data.lesson = ArnLesson.STEPS.size()
	ArnSave.write()
	result = {"title": "YOU KNOW ENOUGH", "tone": ArnStyle.LAMP, "lines": ["The rest is practice. The night is long."], "rows": [{"id": "ladder", "text": "The Long Night"}, {"id": "again", "text": "The lessons again"}, {"id": "title", "text": "To the title"}] as Array[Dictionary]}
	_open("result")


func _open_fight() -> void:
	result = {}
	_clear()
	screen = Screen.FIGHT
	var ids: Array[String] = []
	var variants: PackedInt32Array = [0, 0]
	var where: String = place
	var night: bool = false
	var strength: int = level
	hud.names = ["", ""]
	if mode == "ladder":
		var next: Dictionary = ladder.next()
		ids = [ladder.hero, next.id]
		variants[1] = next.variant
		where = next.stage
		night = next.night
		strength = next.level
		hud.names[1] = next.name
	else:
		if mode == "online":
			meet.open_fight()
			where = place
		ids = [ArnCast.PLAYABLE[picked[0]], ArnCast.PLAYABLE[picked[1]]]
		variants[1] = 1 if ids[0] == ids[1] else 0
	var alone: bool = mode in ["practice", "lesson"]
	fight = ArnFight.make(ids, variants, _stage(where, night), _rng.randi() % 99999, 1 if alone else ArnSave.data.rounds, 0 if alone else 60, ArnSave.data.calm)
	fight.short = alone
	if mode == "online":
		fight.bout = meet.net.begin()
		fight.sim = fight.bout.sim
	_cpus = [null, null]
	if mode in ["ladder", "cpu"]:
		_cpus[1] = FightCpu.new(strength, _rng.randi() % 99999)
	for i in 2:
		if hud.names[i] == "":
			hud.names[i] = ArnCast.data(ids[i]).name
		hud.names[i] = hud.names[i].to_upper()
		hud.faces[i] = face(ids[i], variants[i])
		hud.tones[i] = ArnCast.color("shadow" if variants[i] == 2 else ids[i])
	add_child(fight)
	hud.online = ""
	hud.alarm = ""
	hud.practice = alone
	hud.calm = ArnSave.data.calm
	hud.watch(fight)
	hud.visible = true
	if mode == "practice":
		practice = ArnPractice.new()
		_layer.add_child(practice)
		_layer.move_child(practice, hud.get_index() + 1)
		practice.begin(fight)
	if mode == "lesson":
		lesson = ArnLesson.new()
		_layer.add_child(lesson)
		_layer.move_child(lesson, hud.get_index() + 1)
		lesson.finished.connect(_lessons_done)
		lesson.begin(fight, ArnSave.data.lesson % ArnLesson.STEPS.size())
	SndBox.music("boss" if night else fight.stage.tune)


func _place_back() -> void:
	practice.reset()
	if practice.get_meta("wall", false):
		var half: int = fight.sim.rules.half_x
		fight.sim.fighters[0].x = half - 1700
		fight.sim.fighters[1].x = half - 500
		fight.camera.reset(fight.sim)


func _step_fight(closed: bool, listed: bool) -> void:
	if mode == "online":
		meet.step_fight(closed, listed)
		return
	if over != "":
		if over != "result" and ArnPad.hit("pause") and not closed and menu.open and over == "pause" and clock > _opened_at + 2:
			_open_none()
		if over != "result":
			return
	elif ArnPad.hit("pause") and not closed and not listed:
		SndBox.play("menu")
		_open("pause")
		return
	var a: int = 0 if closed or over != "" else _buttons(0)
	var b: int = 0
	if lesson != null:
		var both: PackedInt32Array = lesson.think(a)
		a = both[0]
		b = both[1]
	elif practice != null:
		_practice_keys()
		var both: PackedInt32Array = practice.think(a)
		a = both[0]
		b = both[1]
	elif _cpus[1] != null:
		b = _cpus[1].think(fight.sim, 1) if fight.will_step() else 0
	else:
		b = 0 if closed or over != "" else _buttons(1)
	fight.tick(a, b)
	fight.display()
	hud.step()
	if lesson != null:
		if over == "":
			lesson.watch()
			ArnSave.data.lesson = maxi(ArnSave.data.lesson, lesson.at)
	elif practice != null:
		practice.watch()
	elif fight.sim.phase_id == FightSim.FIGHT and ladder != null and mode == "ladder":
		ladder.steps += 1
	if fight.sim.phase_id == FightSim.OVER and over == "" and not busy():
		_finish()


## The button that has closed a list is no punch: it counts again once it has been let go.
func _buttons(player: int) -> int:
	var now: int = ArnPad.bits(player)
	_let_go[player] &= now
	return now & ~_let_go[player]


func _practice_keys() -> void:
	if ArnPad.hit("reset"):
		_place_back()
	elif ArnPad.hit("record"):
		practice.start_record()
	elif ArnPad.hit("play"):
		practice.dummy = 7
	elif ArnPad.hit("boxes"):
		practice.boxes = not practice.boxes


func _finish() -> void:
	var w: int = fight.sim.winner
	if mode != "versus":
		ArnSave.combo_done(fight.most_hits[0])
		ArnSave.write()
	if mode == "ladder":
		if w == 0:
			ladder.won()
			go(_open_ending if ladder.done() else _open_story)
		else:
			ladder.lost()
			var rows: Array[Dictionary] = [{"id": "again", "text": "Light it again"}, {"id": "title", "text": "Leave for the title"}]
			result = {"title": "YOUR LAMP IS OUT", "tone": ArnStyle.HOT, "lines": ["%s stands between you and the lantern." % hud.names[1].capitalize(), "Try %d" % ladder.tries], "rows": rows}
			_open("result")
		return
	var rows: Array[Dictionary] = [{"id": "again", "text": "Once more"}, {"id": "select", "text": "Choose again"}, {"id": "title", "text": "Leave for the title"}]
	result = {"title": "NOBODY WINS" if w < 0 else "%s WINS" % hud.names[w], "tone": ArnStyle.PAPER if w < 0 else hud.tones[w].lightened(0.25),
		"lines": ["%d : %d rounds" % [fight.sim.wins[0], fight.sim.wins[1]], "longest combo  %d and %d hits" % [fight.most_hits[0], fight.most_hits[1]]], "rows": rows}
	_open("result")
