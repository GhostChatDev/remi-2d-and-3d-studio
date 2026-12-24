class_name BlaGame
extends Node
## EMBERLINE. Title, map of the stages, play, talks, results, trials. This file only decides what comes when:
## the world is BlaStage, the marks are BlaRank, what is kept is BlaSave, all pictures of the screens are BlaScreens.

enum Mode { TITLE, HOW, SETTINGS, MAP, PLAY, TALK, PAUSE, CARD, RESULT, OVER, ENDING, TRIALS }

const LIVES: int = 3
const TITLE_ROWS: Array[String] = ["START", "TRIALS", "HOW TO PLAY", "SETTINGS", "NEW JOURNEY", "LEAVE"]
const PAUSE_ROWS: Array[String] = ["GO ON", "MUSIC", "SOUNDS", "LESS MOTION", "BACK TO THE MAP", "LEAVE THE GAME"]
const SETTINGS_ROWS: Array[String] = ["BACK", "MUSIC", "SOUNDS", "LESS MOTION"]      # from the title; the same places as in the pause
const SKILL_CARDS: Dictionary = {
	"anvil": ["ANVIL FALL", "IN THE AIR: DOWN + BLADE", "BREAKS CRACKED STONE AND GLASS HEARTS"],
	"gale": ["GALE STEP", "IN THE AIR: UP + BLADE", "RISES ONCE MORE. HAMMERS ARE SLOW TO LOOK UP"],
	"rush": ["THE STEP BETWEEN", "SPECIAL BUTTON", "THROUGH FOES, SHOTS AND THORNS. CATCHES THE WIND ITSELF"]}

var view: ActPixelView
var hud: Node2D
var save: BlaSave
var mode: Mode = Mode.TITLE
var before: Mode = Mode.TITLE        # where settings and how-to lead back to
var row: int = 0                     # the marked line of a menu
var pick: int = 0                    # the marked stage on the map
var steps: int = 0                   # steps in this mode
var stage: BlaStage = null
var rank: BlaRank = null
var lives: int = LIVES
var falls: int = 0
var talk: BlaTalk = null
var after_talk: Callable = Callable()
var result: Dictionary = {}
var news: bool = false               # the result is a new best
var card: Array = []
var trial: BlaTrial = null
var word: String = ""
var word_left: int = 0
var hp_meter := SprBig.Meter.new()
var boss_meter := SprBig.Meter.new()
var boss_shown: float = 0.0          # the bar of the warden fills
var wipe: int = 0                    # a curtain between two places
var _next: Callable = Callable()
var _wait: int = 0
var _then: Callable = Callable()
var _sure: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	BlaKeys.setup()
	BlaSongs.add()
	save = BlaSave.open()
	_apply_settings()
	view = ActPixelView.new()
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = Node2D.new()
	hud.draw.connect(func() -> void: BlaScreens.draw(self, hud))
	view.hud.add_child(hud)
	to_title()


func _exit_tree() -> void:
	get_tree().paused = false
	ActJuice.calm = false


func _input(event: InputEvent) -> void:
	BlaKeys.seen(event)


func _apply_settings() -> void:
	SndBox.set_volume("Music", save.data.music)
	SndBox.set_volume("Sfx", save.data.sfx)
	ActJuice.calm = save.data.calm


func go(to: Mode) -> void:
	mode = to
	steps = 0
	row = 0
	_sure = false
	TchPad.use("play" if to == Mode.PLAY else "menu")
	get_tree().paused = to in [Mode.TALK, Mode.PAUSE, Mode.CARD, Mode.RESULT, Mode.OVER]
	if to == Mode.PLAY and is_instance_valid(stage):
		stage.hero.set("_before", 0x3ff)       # the button that closed a menu is no jump


func say(text: String) -> void:
	word = text
	word_left = 80


## The curtain closes, `what` happens behind it, it opens.
func curtain(what: Callable) -> void:
	if wipe == 0:
		wipe = 30
		_next = what


func later(n: int, what: Callable) -> void:
	_wait = n
	_then = what


func empty_world() -> void:
	ActStep.reset()
	_wait = 0
	for c in view.world.get_children():
		view.world.remove_child(c)
		c.free()
	stage = null
	trial = null


func to_title() -> void:
	empty_world()
	view.world.add_child(BlaTitle.new())
	SndBox.music("menu")
	go(Mode.TITLE)


func to_map() -> void:
	empty_world()
	SndBox.music("town")
	pick = 3 if open("dusk") and not save.data.won else clampi(pick, 0, 3)
	go(Mode.MAP)


func open(id: String) -> bool:
	return id != "dusk" or save.data.wardens.size() >= 3


func stage_id(i: int) -> String:
	return (BlaStages.ORDER + ["dusk"] as Array[String])[i]


func start_stage(id: String) -> void:
	empty_world()
	rank = BlaRank.new()
	lives = LIVES
	falls = 0
	stage = BlaStage.make(id, save.skills(), save.data.lamps.size())
	_bind()
	stage.talk.connect(func(what: String) -> void: talk_first(what))
	stage.lamp_found.connect(_lamp)
	stage.boss_came.connect(_boss_came)
	stage.boss_fell.connect(_boss_fell)
	stage.fell.connect(_fell)
	SndBox.music(stage.data.music)
	go(Mode.PLAY)


func _bind() -> void:
	view.world.add_child(stage)
	stage.said.connect(say)
	stage.hit_landed.connect(func(blow: String, _foe: ActFoe) -> void: rank.hit(blow, not stage.hero.on_floor))
	stage.foe_fell.connect(func(f: BlaFoe) -> void: rank.style += int(f.data.points))
	var h := stage.hero
	hp_meter = SprBig.Meter.new()
	h.jumped.connect(func(_kind: String) -> void: SndBox.play("jump", h.position))
	h.dashed.connect(func(_kind: String) -> void: SndBox.play("dash", h.position))
	h.landed.connect(func(speed: float) -> void: SndBox.play("blast" if speed > 7.0 else "step", h.position))
	h.attacked.connect(func(blow: String) -> void: SndBox.play({"great": "whoosh", "rush": "catch", "gale": "whoosh", "anvil": "whoosh"}.get(blow, "slash"), h.position, 0.12))
	h.shot.connect(func(_charged: bool) -> void: SndBox.play("shot", h.position))
	h.power_full.connect(func() -> void: SndBox.play("select", h.position))
	h.was_hurt.connect(func(damage: int) -> void:
		rank.was_hurt(damage)
		SndBox.play("hurt", h.position)
		SndBox.duck(-7.0, 0.3))


func start_trial(i: int) -> void:
	empty_world()
	rank = BlaRank.new()
	var t := BlaTrial.make(i)
	stage = t.stage
	_bind()
	trial = t
	t.begin()
	stage.fell.connect(func() -> void: curtain(start_trial.bind(t.i)))
	stage.hero.was_hurt.connect(func(_d: int) -> void:
		if t.data.get("clean", false) or t.data.task == "cuts":
			say("NOT A SCRATCH ALLOWED")
			later(24, func() -> void: curtain(start_trial.bind(t.i))))
	SndBox.music("fight_1")
	go(Mode.PLAY)
	pick = i


## A talk that is heard once in a journey; in later tries it is skipped.
func talk_first(id: String, then: Callable = Callable()) -> void:
	if not save.add("seen", id):
		if then.is_valid():
			then.call()
		return
	start_talk(id, then)


func start_talk(id: String, then: Callable = Callable()) -> void:
	talk = BlaTalk.start(id)
	after_talk = then
	go(Mode.TALK)


func _lamp() -> void:
	if save.add("lamps", stage.id):
		stage.hero.feel.max_hp += BlaFeel.LAMP_HP
	stage.hero.heal(99)
	rank.style += 500
	save.write()
	SndBox.play("level_up")
	say("HIDDEN LAMP  +HEALTH")


func _boss_came(b: BlaBoss) -> void:
	boss_meter = SprBig.Meter.new()
	boss_shown = 0.0
	SndBox.music("fight_1" if b.kind == "vesper" else "boss", 0.8)
	b.broken_open.connect(func() -> void:
		say("BROKEN OPEN")
		SndBox.play("ko"))
	b.phase_changed.connect(func(_i: int) -> void: SndBox.play("door"))


func _boss_fell(_b: BlaBoss) -> void:
	SndBox.play("ko")
	SndBox.stop_music(1.0)
	later(150, func() -> void: start_talk(stage.id + "_end", _stage_won))


func _stage_won() -> void:
	var id := stage.id
	var seconds := stage.clock / 60.0
	result = rank.result(seconds, stage.data.par, stage.foes_down, stage.foes_all, falls)
	result.merge({"id": id, "seconds": seconds, "hits": rank.best_hits, "down": stage.foes_down, "foes_all": stage.foes_all, "hurt": rank.hurt})
	news = save.result(id, result.letter, seconds)
	save.add("wardens", id)
	var skill: String = BlaBoss.ALL[stage.data.boss].skill
	var fresh := skill != "" and save.add("skills", skill)
	if id == "dusk":
		save.data.won = true
	save.write()
	if fresh:
		card = SKILL_CARDS[skill]
		SndBox.play("level_up")
		go(Mode.CARD)
	else:
		_show_result()


func _show_result() -> void:
	SndBox.music("town")
	go(Mode.RESULT)


func _after_result() -> void:
	if result.id == "dusk":
		curtain(func() -> void:
			empty_world()
			view.world.add_child(BlaTitle.dawn())
			SndBox.music("menu")
			start_talk("ending", func() -> void: go(Mode.ENDING)))
		return
	curtain(func() -> void:
		to_map()
		if save.data.wardens.size() >= 3:
			talk_first("open", func() -> void: go(Mode.MAP))
			save.write())


func _fell() -> void:
	lives -= 1
	falls += 1
	SndBox.play("ko")
	if lives <= 0:
		later(70, func() -> void:
			SndBox.stop_music()
			go(Mode.OVER))
	else:
		later(56, func() -> void: curtain(func() -> void:
			stage.again()
			SndBox.music(stage.data.music)))


func _physics_process(_delta: float) -> void:
	steps += 1
	word_left = maxi(word_left - 1, 0)
	if wipe > 0:
		wipe -= 1
		if wipe == 15:
			_next.call()
		hud.queue_redraw()
		if wipe > 6:
			return
	if _wait > 0 and mode == Mode.PLAY:
		_wait -= 1
		if _wait == 0:
			_then.call()
	match mode:
		Mode.PLAY: _play()
		Mode.TALK: _talk()
		Mode.TITLE: _title()
		Mode.PAUSE, Mode.SETTINGS: _settings()
		Mode.HOW:
			if steps > 8 and (BlaKeys.ok() or Input.is_action_just_pressed("bla_pause")):
				_back()
		Mode.MAP: _map()
		Mode.TRIALS: _trials()
		Mode.CARD:
			if steps > 40 and BlaKeys.ok():
				_show_result()
		Mode.RESULT:
			if steps > 100 and BlaKeys.ok():
				_after_result()
			elif steps > 10 and BlaKeys.ok():
				steps = 100
		Mode.OVER: _over()
		Mode.ENDING:
			if steps > 120 and (BlaKeys.ok() or Input.is_action_just_pressed("bla_pause")):
				curtain(to_title)
	hud.queue_redraw()


func _move_row(count: int) -> void:
	var by := BlaKeys.way("act_up", "act_down")
	if by != 0:
		row = posmod(row + by, count)
		_sure = false
		SndBox.play("menu")


func _title() -> void:
	_move_row(TITLE_ROWS.size())
	if Input.is_action_just_pressed("bla_pause"):
		return leave()
	if steps < 10 or not BlaKeys.ok():
		return
	SndBox.play("select")
	match row:
		0:
			curtain(func() -> void:
				to_map()
				talk_first("start", func() -> void: go(Mode.MAP))
				save.write())
		1: curtain(func() -> void:
			empty_world()
			pick = 0
			go(Mode.TRIALS))
		2, 3:
			before = Mode.TITLE
			go(Mode.HOW if row == 2 else Mode.SETTINGS)
		4:
			if _sure:
				save.new_journey()
				save.write()
				say("THE ROAD IS EMPTY AGAIN")
			_sure = not _sure
		5: leave()


func leave() -> void:
	get_tree().paused = false
	SndBox.stop_music()
	get_tree().change_scene_to_file(Launcher.MAIN)


func _back() -> void:
	SndBox.play("menu")
	go(before)


## The lines of the list that is open: from the title there is no play to go on with and no map to go back to.
func rows() -> Array[String]:
	return PAUSE_ROWS if mode == Mode.PAUSE else SETTINGS_ROWS


func _settings() -> void:
	_move_row(rows().size())
	if Input.is_action_just_pressed("bla_pause") and steps > 1:
		return _close_settings()
	var by := BlaKeys.way("act_left", "act_right")
	if row in [1, 2] and by != 0:
		var key := "music" if row == 1 else "sfx"
		save.data[key] = clampf(snappedf(save.data[key] + by * 0.1, 0.1), 0.0, 1.0)
		_apply_settings()
		SndBox.play("select")
	if steps < 6 or not (BlaKeys.ok() or (row == 3 and by != 0)):
		return
	match row:
		0: _close_settings()
		3:
			save.data.calm = not save.data.calm
			_apply_settings()
			SndBox.play("select")
		4:
			save.write()
			if trial != null:
				curtain(func() -> void:
					empty_world()
					go(Mode.TRIALS))
			else:
				curtain(to_map)
		5:
			save.write()
			leave()


func _close_settings() -> void:
	save.write()
	go(Mode.PLAY if mode == Mode.PAUSE else before)


func _map() -> void:
	var by := BlaKeys.way("act_left", "act_right")
	if by != 0:
		pick = posmod(pick + by, 4)
		SndBox.play("menu")
	if Input.is_action_just_pressed("bla_pause"):
		curtain(to_title)
	elif steps > 8 and BlaKeys.ok():
		if open(stage_id(pick)):
			SndBox.play("select")
			curtain(start_stage.bind(stage_id(pick)))
		else:
			SndBox.play("block")
			say("THREE KEYS OPEN THE TOWER")


func _trials() -> void:
	var n := BlaTrials.ALL.size()
	var by := BlaKeys.way("act_up", "act_down") + BlaKeys.way("act_left", "act_right") * 5
	if by != 0:
		pick = posmod(pick + by, n)
		SndBox.play("menu")
	if Input.is_action_just_pressed("bla_pause"):
		curtain(to_title)
	elif steps > 8 and BlaKeys.ok():
		SndBox.play("select")
		curtain(start_trial.bind(pick))


func _over() -> void:
	_move_row(2)
	if steps > 40 and BlaKeys.ok():
		curtain(start_stage.bind(stage.id) if row == 0 else to_map)


func _talk() -> void:
	talk.step()
	if BlaKeys.ok():
		talk.press()
	if talk.over() or (steps > 20 and Input.is_action_just_pressed("bla_pause")):
		talk = null
		var then := after_talk
		after_talk = Callable()
		go(Mode.PLAY)
		if then.is_valid():
			then.call()


func _play() -> void:
	if Input.is_action_just_pressed("bla_pause") and wipe == 0:
		SndBox.play("menu")
		return go(Mode.PAUSE)
	var h := stage.hero
	hp_meter.step(float(h.hp) / h.feel.max_hp)
	if ActStep.running():
		rank.step()
	if is_instance_valid(stage.boss):
		var b := stage.boss
		if b.st == "sleep" and boss_shown >= 1.0:
			b.start()
			say("CUT!")
		elif steps > 20 or boss_shown > 0.0:
			boss_shown = minf(boss_shown + 0.016, 1.0)
		boss_meter.step(float(maxi(b.hp, 0)) / int(b.data.hp))
	if trial != null and _wait == 0 and trial.step():
		var best: float = save.data.trials.get(trial.data.id, INF)
		news = trial.seconds() < best
		if news:
			save.data.trials[trial.data.id] = snappedf(trial.seconds(), 0.01)
			save.write()
		SndBox.play("level_up")
		say("GOLD!" if trial.gold() else "DONE!")
		later(90, func() -> void: curtain(start_trial.bind(trial.i + 1) if trial.i + 1 < BlaTrials.ALL.size() else func() -> void:
			empty_world()
			go(Mode.TRIALS)))
