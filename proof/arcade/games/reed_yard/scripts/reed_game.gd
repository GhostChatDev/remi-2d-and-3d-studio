class_name ReedGame
extends Node
## Reed Yard, the example of the kit combo: a gray yard, Kesra (a doll until she is painted), Mote, waves of foes, a counter, a pause, an end.
##   godot --path proof/arcade res://games/reed_yard/main.tscn
## What to change without programming: data/waves.json (who comes), data/words.json (all words), and the combo list of the kit.
## Your own hero: copy kit/combo/data/hero.json into data/ and name it in HERO. What is wrong in a file stands on the title in red.

const HERO: String = "res://kit/combo/data/hero.json"
const WAVES: String = "res://games/reed_yard/data/waves.json"
const WORDS: String = "res://games/reed_yard/data/words.json"
const TALL: float = 240.0
const BANKS: int = 7                   # tiles of earth at both ends of the yard
const AGAIN: String = "ONCE MORE"
const LEAVE: String = "LEAVE"
const HOLD: String = "HOLD FOR A WHOLE ROW"        # for hands that can't press fast
const PRESS: String = "PRESS FOR EACH BLOW"         # what the player reads for these stands in data/words.json, menu
const MENU_BITS: int = ActInput.JUMP | ActInput.ATTACK      # the buttons that say yes in a menu

enum Mode { TITLE, PLAY, WON, LOST }

var mode: Mode = Mode.TITLE
var view: ActPixelView
var s: CmbScene
var menu: ActMenu
var hud: ReedHud
var waves: Dictionary
var words: Dictionary
var wrong: Array[String] = []          # slips in the files, in plain sentences
var by_pad: bool = false               # the player holds a controller: hints name its buttons
var wave: int = -1                     # which one is on, from 0
var clock: int = 0                     # steps of this evening
var of_seed: int = 7
var _rest: int = 0
var _end_t: int = 0
var _muted: int = 0                    # buttons that were pressed for a menu; they count again once they were let go


func _ready() -> void:
	ActInput.setup()
	read(WAVES, WORDS, HERO)
	view = ActPixelView.new(Vector2i(1920, 1080))
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = ReedHud.new()
	hud.game = self
	view.hud.add_child(hud)
	_menu()
	build()
	SndBox.music("town")
	TchPad.use("menu")


## Takes the files in and collects what is wrong in them.
func read(of_waves: String, of_words: String, of_hero: String) -> void:
	var list := CmbList.open(of_hero)
	wrong = list.problems()
	waves = ReedBook.waves(of_waves, list.foes_file(), wrong)
	words = ReedBook.words(of_words, wrong)
	for sentence in wrong:
		push_warning("Reed Yard: " + sentence)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		by_pad = false
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		by_pad = true


func _exit_tree() -> void:
	s.bot = null
	CmbHero.easy = false
	get_tree().paused = false
	ActStep.reset()


## The letters of the menu are drawn sharp in the big picture: the list itself counts in fifths of it.
func _menu() -> void:
	menu = ActMenu.new()
	menu.file = "user://reed_yard.cfg"
	menu.may_pause = false
	menu.scale = Vector2.ONE * ReedHud.MENU
	menu.position = Vector2(960, 540) * (1.0 - ReedHud.MENU)
	menu.write = hud.menu_word
	menu.chosen.connect(_chosen)
	menu.opened.connect(_menu_opened)
	view.hud.add_child(menu)
	_holds(int(menu.settings.get("hold", 0)) == 1)


## The press that closes a menu is no blow and no jump.
func _menu_opened(open: bool) -> void:
	TchPad.use("menu" if open else "play")
	_muted = MENU_BITS


func _buttons() -> int:
	if mode != Mode.PLAY:
		return 0
	var now := ActInput.read()
	_muted &= now
	return now & ~_muted


## The menu offers the other way.
func _holds(on: bool) -> void:
	CmbHero.easy = on
	menu.pause_words = [ActMenu.GO_ON, "START AGAIN", PRESS if on else HOLD, "SOUND", "MUSIC", ActMenu.CALM, LEAVE]


func _keep_hold(on: bool) -> void:
	_holds(on)
	menu.settings["hold"] = int(on)
	var cfg := ConfigFile.new()
	cfg.set_value("game", "settings", menu.settings)
	cfg.save(menu.file)


func _chosen(word: String) -> void:
	match word:
		HOLD, PRESS: _keep_hold(word == HOLD)
		LEAVE:
			get_tree().paused = false
			get_tree().change_scene_to_file(Launcher.MAIN)
		_:
			build()
			begin()


## A fresh yard, empty but for Kesra and Mote.
func build() -> void:
	if s != null:
		s.clear()
	for c in view.world.get_children():
		c.free()
	view.world.add_child(ReedYardPicture.new())
	var map := CmbScene.yard(46, 17, 64, 3, BANKS)
	map.colours = ReedYardPicture.GROUND
	s = CmbScene.make(view.world, map, {"list": CmbList.open(HERO), "tall": TALL, "seed": of_seed})
	SndLayers.listen(s.hero)
	s.hero.died.connect(func() -> void: _over(Mode.LOST))
	s.crowd.beaten.connect(_beaten)
	s.mote.quiet = ["chain"]
	s.mote.said.connect(func(id: String, _how: Dictionary) -> void: hud.mote_says(id))
	s.counter.reached.connect(hud.reward)
	s.counter.ended.connect(func(count: int, _xp: int, by_hurt: bool) -> void: hud.chain_over(count, by_hurt))
	s.sparks.burst.connect(func(_f: CmbFoe, _k: String, _d: int) -> void: SndBox.play("catch", s.hero, 0.2))
	s.hero.slipped.connect(func(_f: Node) -> void: SndBox.play("whoosh", s.hero))
	s.hero.glint.connect(func() -> void: SndBox.play("coin", s.hero))
	s.hero.control = _buttons
	mode = Mode.TITLE
	wave = -1
	clock = 0


func begin() -> void:
	mode = Mode.PLAY
	menu.may_pause = true
	_muted = MENU_BITS                     # the press that began the evening is no blow
	SndBox.music("blade")
	TchPad.use("play")
	_rest = 50


func _physics_process(_delta: float) -> void:
	match mode:
		Mode.TITLE:
			if Input.is_action_just_pressed("act_attack") or Input.is_action_just_pressed("act_jump"):
				begin()
			elif Input.is_action_just_pressed(ActMenu.ACTION):
				_chosen(LEAVE)
		Mode.PLAY:
			if not get_tree().paused:
				clock += 1
				_rest -= int(_rest > 0)
				if _rest == 1:
					_next_wave()
		_:
			_end_t += 1
			if _end_t == 70:
				menu.ask([AGAIN, LEAVE] as Array[String], ReedHud.menu_y(700))
	hud.queue_redraw()


func _next_wave() -> void:
	wave += 1
	var w: Dictionary = waves.waves[wave]
	var mid := s.map.spawn("P")
	s.crowd.turns = int(w.turns)
	var x := s.hero.position.x
	var places: Array = [Vector2(maxf(x - 4.6 * TALL, (BANKS + 0.6) * 64), mid.y), Vector2(minf(x + 4.6 * TALL, (s.map.cols - BANKS - 0.6) * 64), mid.y)]
	for f in s.crowd.call_wave(w.names, s.world, TALL, places, w.get("over", {})):
		SndLayers.listen(f, {"as": "foe"})
	hud.mote_says(w.line)
	SndBox.play("warn")


func _beaten() -> void:
	if mode != Mode.PLAY:
		return
	if wave + 1 >= (waves.waves as Array).size():
		ActStep.slow(60, 0.35)
		return _over(Mode.WON)
	s.hero.heal(int(waves.heals))
	_rest = int(waves.rest)


func _over(how: Mode) -> void:
	if mode != Mode.PLAY:
		return
	mode = how
	_end_t = 0
	menu.may_pause = false
	s.crowd.stop = true
	s.shots.list.clear()                   # nothing flies on after the end
	if how == Mode.WON:
		hud.mote_says("won")
	SndBox.play("level_up" if how == Mode.WON else "ko")
	SndBox.music("town")
