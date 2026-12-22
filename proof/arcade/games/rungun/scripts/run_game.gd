class_name RunGame
extends Node
## Brass and Boots: the frame round the stage. Title, how to play, five parts joined by a closing circle, pause, going on
## after the last life, the parade with the count, and the end.

enum Mode { TITLE, HOW, PLAY, PAUSE, CONTINUE, COUNT, WON, LOST }

const TITLE_MENU: Array[String] = ["ONE PLAYER", "TWO PLAYERS", "HOW TO PLAY", "LEAVE"]
const PAUSE_MENU: Array[String] = ["GO ON", "MUSIC", "SOUNDS", "LESS MOTION", "GIVE UP", "LEAVE"]
const BACK_AFTER: int = 86                 # steps from a fall to the next balloon
const WIPE: int = 34                       # steps to close or open the circle
const CARD: int = 110                      # steps the name of a part is shown
const COUNT_DOWN: int = 9 * 60
const SOUNDS: String = "res://games/rungun/sound/"

var view: ActPixelView
var stage: RunStage
var score: RunScore = RunScore.new()
var hud: RunHud
var mode: Mode = Mode.TITLE
var two: bool = false
var part_i: int = 0
var menu_i: int = 0
var t: int = 0                             # steps in this mode
var clock: int = 0                         # steps since the start, for loops of the picture
var wipe: float = 1.0                      # 0 open, 1 closed
var wipe_to: float = 0.0
var card: int = 0
var next_part: int = -1
var back_in: Array[int] = [0, 0]           # steps until each hero comes back
var go_t: int = 0                          # the arrow
var count_i: int = 0                       # line of the count
var count_n: int = 0
var new_best: bool = false
var walk_off: bool = false
var _kept: Array = []                      # what the heroes carry into the next part


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RunPad.setup(false)
	_load_sounds()
	view = ActPixelView.new()
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = RunHud.new()
	hud.game = self
	view.hud.add_child(hud)
	to_title()


func _exit_tree() -> void:
	get_tree().paused = false
	ActStep.reset()


static func _load_sounds() -> void:
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOUNDS + "levels.json"))
	for id: String in levels:
		SndBox.add(id, load(SOUNDS + id + ".wav"), levels[id])
	for i in range(1, 5):
		SndBox.add("run_parade_%d" % i, load(SOUNDS + "run_parade_%d.wav" % i))


func go(to: Mode) -> void:
	mode = to
	t = 0
	menu_i = 0
	TchPad.use("play" if to == Mode.PLAY else "menu")
	get_tree().paused = to in [Mode.PAUSE, Mode.CONTINUE]


func to_title() -> void:
	_drop_stage()
	go(Mode.TITLE)
	wipe = 1.0
	wipe_to = 0.0
	SndBox.music("run_parade_4")


func new_game(players: int) -> void:
	two = players == 2
	RunPad.setup(two)
	score = RunScore.new()
	_kept = []
	start_part(0)


func start_part(which: int) -> void:
	_drop_stage()
	part_i = which
	var buttons: Array = [_buttons.bind(0)]
	if two:
		buttons.append(_buttons.bind(1))
	stage = RunStage.build(which, buttons)
	stage.finished.connect(_part_done)
	stage.scored.connect(_on_scored)
	stage.freed.connect(func(kind: String) -> void: score.set_free(kind))
	stage.hero_down.connect(func(h: RunHero) -> void: back_in[h.who] = BACK_AFTER)
	stage.opened.connect(func() -> void: go_t = 130)
	view.world.add_child(stage)
	for h in stage.heroes:
		h.picked.connect(func(what: String, at: Vector2) -> void:
			if RunPickup.POINTS.has(what):
				_on_scored(RunPickup.POINTS[what], at - Vector2(0, 14), h.who))
		if h.who < _kept.size():
			h.gun_id = _kept[h.who][0]
			h.ammo = _kept[h.who][1]
			h.bombs = _kept[h.who][2]
	back_in = [0, 0]
	walk_off = false
	next_part = -1
	card = CARD
	wipe = 1.0
	wipe_to = 0.0
	go_t = 0
	go(Mode.PLAY)
	SndBox.music(stage.part.music)


func _drop_stage() -> void:
	get_tree().paused = false
	ActStep.reset()
	if stage != null:
		stage.free()
		stage = null


func _buttons(who: int) -> int:
	if walk_off:
		return ActInput.RIGHT
	return RunPad.read(who) if mode == Mode.PLAY and wipe < 0.6 else 0


func _on_scored(points: int, at: Vector2, who: int) -> void:
	RunFx.pop(at, str(points))
	if score.add(who, points):
		SndBox.play("run_fanfare")
		RunFx.pop(at - Vector2(0, 12), "ONE MORE LIFE", Color("#8df0a0"))


func _part_done() -> void:
	_kept = stage.heroes.map(func(h: RunHero) -> Array: return [h.gun_id, h.ammo, h.bombs])
	walk_off = stage.boss == null and not stage.part.gates[-1].has("boss")
	next_part = part_i + 1
	if not walk_off:
		for h in stage.heroes:
			h.cheer = "win"
		SndBox.play("run_fanfare")
		card = -100                        # a moment to cheer first
	else:
		wipe_to = 1.0


func _physics_process(_delta: float) -> void:
	t += 1
	clock += 1
	wipe = move_toward(wipe, wipe_to, 1.0 / WIPE)
	match mode:
		Mode.TITLE: _title()
		Mode.HOW:
			if _pressed("run_ok") or _pressed("run_pause"):
				SndBox.play("select")
				go(Mode.TITLE)
		Mode.PLAY: _play()
		Mode.PAUSE: _pause()
		Mode.CONTINUE: _continue()
		Mode.COUNT: _count()
		Mode.WON, Mode.LOST:
			if t > 60 and _pressed("run_ok"):
				to_title()
	hud.queue_redraw()


static func _pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action)


func _move_in(list: Array) -> void:
	var by := int(_pressed("run_down")) - int(_pressed("run_up"))
	if by != 0:
		menu_i = posmod(menu_i + by, list.size())
		SndBox.play("menu")


func _title() -> void:
	_move_in(TITLE_MENU)
	if _pressed("run_pause"):
		leave()
	elif _pressed("run_ok") and wipe_to == 0.0:
		SndBox.play("select")
		match menu_i:
			0, 1: new_game(menu_i + 1)
			2: go(Mode.HOW)
			3: leave()


func leave() -> void:
	_drop_stage()
	SndBox.stop_music()
	get_tree().change_scene_to_file(Launcher.MAIN)


func _play() -> void:
	if not stage.done:
		score.steps += 1
	if card > 0:
		card -= 1
	elif card < 0:
		card += 1
		if card == 0:
			wipe_to = 1.0
	go_t = maxi(go_t - 1, 0)
	for i in stage.heroes.size():
		if back_in[i] > 0:
			back_in[i] -= 1
			if back_in[i] == 0:
				_after_fall(i)
	if next_part >= 0 and wipe >= 1.0 and card == 0:
		if next_part < RunParts.ALL.size():
			start_part(next_part)
		else:
			_begin_count()
	elif _pressed("run_pause") and next_part < 0:
		SndBox.play("menu")
		go(Mode.PAUSE)


func _after_fall(who: int) -> void:
	if stage.done:
		return
	if score.lose(who):
		stage.back_to_life(stage.heroes[who])
	elif stage.heroes.all(func(h: RunHero) -> bool: return h.st == "dead" and back_in[h.who] == 0):
		go(Mode.CONTINUE)


func _pause() -> void:
	_move_in(PAUSE_MENU)
	var by := int(_pressed("run_right")) - int(_pressed("run_left"))
	if by != 0 and menu_i in [1, 2]:
		var bus := "Music" if menu_i == 1 else "Sfx"
		SndBox.set_volume(bus, clampf(snappedf(SndBox.volume(bus), 0.1) + by * 0.1, 0.0, 1.0))
		SndBox.play("menu")
	if _pressed("run_pause"):
		return go(Mode.PLAY)
	if not _pressed("run_ok"):
		return
	SndBox.play("select")
	match menu_i:
		0: go(Mode.PLAY)
		3: ActJuice.calm = not ActJuice.calm
		4: to_title()
		5: leave()


func _continue() -> void:
	if t % 60 == 0:
		SndBox.play("run_count")
	if t > 20 and _pressed("run_ok"):
		score.go_on()
		go(Mode.PLAY)
		for h in stage.heroes:
			stage.back_to_life(h)
		SndBox.play("run_fanfare")
	elif t >= COUNT_DOWN or _pressed("run_pause"):
		score.save()
		_drop_stage()
		go(Mode.LOST)
		SndBox.stop_music()


func _begin_count() -> void:
	_drop_stage()
	go(Mode.COUNT)
	wipe_to = 0.0
	count_i = 0
	count_n = 0
	var band := score.band()
	SndBox.music("run_parade_%d" % clampi(1 + band * 3 / maxi(RunParts.captives() - 1, 1), 1, 4))


## Line after line the numbers run up and their points go into the score.
func _count() -> void:
	var lines := score.count(two)
	if t < 90 or count_i > lines.size():
		return
	if count_i == lines.size():
		new_best = score.save()
		count_i += 1
		t = 90
		return
	var line: Array = lines[count_i]
	var by := maxi(line[1] / 30, 1)
	if count_n < line[1]:
		if clock % 3 == 0 or line[1] > 30:
			var more := mini(by, line[1] - count_n)
			count_n += more
			score.points[0] += more * line[2]
			SndBox.play("run_count", null, 0.0)
		t = 91
	elif t > 91 + 36:
		count_i += 1
		count_n = 0
		t = 90


func count_over() -> bool:
	return mode == Mode.COUNT and count_i > 3


func _input(event: InputEvent) -> void:
	if mode == Mode.COUNT and count_over() and t > 150 and event.is_action_pressed("run_ok"):
		go(Mode.WON)
