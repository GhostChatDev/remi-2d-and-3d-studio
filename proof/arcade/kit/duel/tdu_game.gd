class_name TduGame
extends Node
## A painted duel from the title to the last boss, for any book (TduBook.open). A duel itself is TduStage; here is only what comes before and after it.
## From outside: -- ladder=nerin      or  left=remi right=fisher stage=roof level=3

const LADDER: String = "BOSS LADDER"
const DUEL: String = "ONE DUEL"
const CHANCE: String = "ALL RANDOM"
const TWO: String = "TWO PLAYERS"
const LEARN: String = "LEARN"
const SETTINGS: String = "SETTINGS"
const PICTURE: String = "PICTURE"
const LEAVE: String = "LEAVE"
const MOVES: String = "SKILL (%s): shot    ahead + SKILL: rush    down + SKILL: up    bar full: the great one"
const PAUSE: String = "act_pause"
const TOUCH: Dictionary = {"play": {"move": "cross", "buttons": [["X", "CUT"], ["A", "JUMP"], ["B", "DODGE"], ["Y", "HEAVY"], ["LB", "GUARD"], ["RB", "SKILL"]]}}
const NUMBERS: Array[String] = ["no", "the only boss", "both bosses", "all three bosses", "all four bosses", "all five bosses", "all six bosses"]

var stage: TduStage
var menu: TduMenu
var place: String = ""                 # title, you, they, two_a, two_b, chance, duel, learn, settings, pause, end, moves, won, ending
var you: String = ""
var they: String = ""
var rung: int = -1                     # of the ladder; -1: a single duel
var versus := TduVersus.new()
var learn: TduLearn
var hand := TduHand.new()
var _was: int = 0
var _how: Dictionary = {}
var _tries: int = 0


func _ready() -> void:
	you = TduBook.ORDER[0]
	they = TduBook.ORDER[-1]
	TduSave.read()
	ActInput.setup()
	if not InputMap.has_action(PAUSE):
		InputMap.add_action(PAUSE)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ESCAPE
		var button := InputEventJoypadButton.new()
		button.device = -1
		button.button_index = JOY_BUTTON_START
		InputMap.action_add_event(PAUSE, key)
		InputMap.action_add_event(PAUSE, button)
	Input.joy_connection_changed.connect(_unplugged)
	var over := CanvasLayer.new()
	over.layer = 30
	add_child(over)
	menu = TduMenu.new()
	over.add_child(menu)
	over.add_child(versus)
	menu.chosen.connect(_chosen)
	menu.back.connect(_back)
	TchPad.begin(TOUCH)      # the arcade does it too; alone nobody else would
	_title()


func _exit_tree() -> void:
	TchPad.finish()
	SndBox.stop_music(0.2)


# --- the screens ----------------------------------------------------------------------------------------------------------------------------------

func _title() -> void:
	place = "title"
	menu.left = true
	rung = -1
	var two := _two()
	_open({"left": two[0], "right": two[1], "stage": TduBook.STAGES.keys().pick_random(), "level": 4, "left_level": 4}, false)
	stage.aside = 420.0
	SndBox.music("menu")
	TchPad.use("off")
	menu.dims = 0.42
	menu.ask(TduBook.TITLE, [LADDER, DUEL, CHANCE] + ([TWO] if can_be_two() else []) + [LEARN, SETTINGS] + ([LEAVE] if can_leave() else []), false, TduBook.LINE)
	if not TduSave.learned and TduSave.won.is_empty():
		menu.sub = "new here? LEARN takes two minutes"


## Two different ones.
func _two() -> Array[String]:
	var all := TduBook.ORDER.duplicate()
	all.shuffle()
	return [all[0], all[1]]


func _open(how: Dictionary, played: bool) -> void:
	if stage != null:
		remove_child(stage)
		stage.queue_free()
	_how = how
	stage = TduStage.of(how)
	stage.shows_bars = played
	if played:
		hand = TduHand.new()
		if how.get("two", false):
			var other := TduHand.new()
			stage.waits = [func() -> void: hand.hears(TduPads.read(0)), func() -> void: other.hears(TduPads.read(1))]
			stage.control[0] = func() -> int: return hand.press(TduPads.read(0), stage.sim, 0)
			stage.control[1] = func() -> int: return other.press(TduPads.read(1), stage.sim, 1)
		else:
			stage.control[0] = func() -> int: return hand.press(_alone(), stage.sim, 0)
			stage.waits = [func() -> void: hand.hears(_alone())]
	stage.over.connect(_ended)
	if played:
		stage.happened.connect(_shakes)
	add_child(stage)
	move_child(stage, 0)


static func _alone() -> int:
	return ActInput.read() | TduPads.triggers(TduPads.last)


## card: first one sees who fights whom.
func _duel(how: Dictionary, card: bool = false) -> void:
	place = "duel"
	menu.close()
	if learn != null:
		learn.queue_free()
		learn = null
	_open(how.merged({"comes": card}, true), true)
	SndBox.music(TduBook.STAGES[how.stage].get("song", "fight_1"))
	TchPad.use("off" if card or how.get("two", false) else "play")
	if card:
		stage.runs = false
		versus.show_them(how.left, how.right, TduBook.STAGES[how.stage].name)


func _level() -> int:
	return TduSave.ONE_DUEL[TduSave.level]


## LEARN: one duel in which nobody can lose.
func _lessons() -> void:
	_duel(TduBook.LESSON.merged({"level": 1, "lessons": true}))
	learn = TduLearn.on(stage)
	stage.add_child(learn)
	learn.over.connect(func() -> void:
		TduSave.learned = true
		TduSave.write()
		TchPad.use("off")
		stage.runs = false
		place = "end"
		menu.dims = 0.55
		menu.ask("YOU ARE READY", [LADDER, "TITLE"], false, "deflect, wait for OPEN, then cut"))


func _set_menu(at: int) -> void:
	place = "settings"
	menu.ask(SETTINGS, ["LEVEL: " + TduSave.LEVELS[TduSave.level], "MUSIC: %d" % TduSave.music, "SOUND: %d" % TduSave.sound, "CALM: " + ("ON" if TduSave.calm else "OFF"), "RUMBLE: " + ("ON" if TduSave.rumble else "OFF"), PICTURE, "BACK"], false, "calm: no shaking, no flashes")
	menu.at = at


func _turn(at: int) -> void:
	match at:
		0: TduSave.level = (TduSave.level + 1) % TduSave.LEVELS.size()
		1: TduSave.music = posmod(TduSave.music - 25, 125)
		2: TduSave.sound = posmod(TduSave.sound - 25, 125)
		3: TduSave.calm = not TduSave.calm
		4: TduSave.rumble = not TduSave.rumble
		5:
			_set_picture(0)
			return
		_:
			_title()
			return
	TduSave.use()
	TduSave.write()
	_set_menu(at)


## How it looks and how fast it goes. From the settings, and in the middle of a duel from PAUSE: the fight behind the menu shows at once what a word does.
func _set_picture(at: int) -> void:
	place = "picture"
	menu.dims = 0.45
	menu.ask(PICTURE, ["GRAPHICS: " + TduSave.picture.to_upper(), "FPS: %d" % TduSave.fps, "SHOW FPS: " + ("ON" if TduSave.shows else "OFF"), "BUTTONS: " + str(TduSave.BUTTONS.keys()[TduSave.buttons]), "BACK"], false, "stutters? take LOW, or FPS 30")
	menu.at = at


func _turn_picture(at: int) -> void:
	match at:
		0: TduSave.picture = ActPace.CHOICES[(ActPace.CHOICES.find(TduSave.picture) + 1) % ActPace.CHOICES.size()]
		1: TduSave.fps = 30 if TduSave.fps == 60 else 60
		2: TduSave.shows = not TduSave.shows
		3: TduSave.buttons = (TduSave.buttons + 1) % TduSave.BUTTONS.size()
		_:
			_leaves_picture()
			return
	TduSave.use()
	TduSave.write()
	stage.pace.use()
	TchPad.resized()
	_set_picture(at)


func _leaves_picture() -> void:
	if stage.shows_bars:                       # a duel waits behind it
		_pause()
	else:
		menu.dims = 0.72
		_set_menu(5)


func _choose() -> void:
	place = "you"
	menu.dims = 0.72
	menu.ask("WHO ARE YOU?", TduBook.ORDER + [TduMenu.RANDOM], true)


func _climb() -> void:
	var one: Dictionary = TduBook.BOSSES[rung]
	var foe: String = one.who if one.who != you else TduBook.ORDER[0 if you != TduBook.ORDER[0] else 1]          # nobody meets himself on the way up
	_duel({"left": you, "right": foe, "stage": one.stage, "level": clampi(one.level + TduSave.level - 1, 1, 5)}, true)


func _chosen(id: String) -> void:
	match place:
		"title":
			match id:
				LADDER, DUEL:
					rung = 0 if id == LADDER else -1
					_choose()
				TWO:
					rung = -1
					place = "two_a"
					menu.dims = 0.72
					menu.ask("LEFT: WHO ARE YOU?", TduBook.ORDER + [TduMenu.RANDOM], true, TduPads.SAYS[0] if Input.get_connected_joypads().size() < 2 else "first controller")
				LEARN:
					rung = -1
					_lessons()
				SETTINGS:
					menu.dims = 0.72
					_set_menu(0)
				CHANCE:
					rung = -1
					place = "chance"
					menu.dims = 0.72
					menu.ask("WHO WILL IT BE?", TduBook.ORDER + [TduMenu.RANDOM], true)
					menu.at = TduBook.ORDER.size()
					menu.take()
				LEAVE:
					_leave()
		"you":
			you = id
			if rung >= 0:
				_tries = 0
				_climb()
			else:
				place = "they"
				menu.ask("AGAINST WHOM?", TduBook.ORDER + [TduMenu.RANDOM], true)
				menu.at = mini(2, TduBook.ORDER.size() - 1)
		"two_a":
			you = id
			place = "two_b"
			menu.ask("RIGHT: WHO ARE YOU?", TduBook.ORDER + [TduMenu.RANDOM], true, TduPads.SAYS[1] if Input.get_connected_joypads().is_empty() else "controller")
			menu.at = 1
		"two_b":
			they = id
			_duel({"left": you, "right": they, "stage": TduBook.STAGES.keys().pick_random(), "level": 3, "two": true}, true)
		"settings":
			_turn(menu.at)
		"picture":
			_turn_picture(menu.at)
		"chance":
			you = id
			var others := TduBook.ORDER.filter(func(one: String) -> bool: return one != you)
			_duel({"left": you, "right": others.pick_random(), "stage": TduBook.STAGES.keys().pick_random(), "level": _level()}, true)
		"they":
			they = id
			_duel({"left": you, "right": they, "stage": TduBook.STAGES.keys().pick_random(), "level": _level()}, true)
		"pause", "end", "won", "moves", "ending":
			_word(id)


func _word(id: String) -> void:
	match id:
		"GO ON":
			_go_on()
		PICTURE:
			_set_picture(0)
		"AGAIN":
			if _how.has("lessons"):
				_lessons()
			elif place == "ending":
				rung = 0
				_tries = 0
				_climb()
			else:
				_duel(_how)
		LADDER:
			rung = 0
			_choose()
		"NEXT":
			rung += 1
			_climb()
		"MOVES":
			place = "moves"
			menu.ask("MOVES", ["GO ON"], false, "")
			menu.sub = MOVES % TduPads.name_of("SKILL")
		"OTHER FIGHTERS":
			rung = -1
			if _how.get("two", false):
				place = "title"
				_chosen(TWO)
			else:
				_choose()
		"RANDOM AGAIN":
			var two := _two()
			_duel({"left": two[0], "right": two[1], "stage": TduBook.STAGES.keys().pick_random(), "level": _level(), "two": _how.get("two", false)}, true)
		"THE END":
			place = "ending"
			menu.dims = 0.86
			menu.ask("THE END", ["AGAIN", "TITLE"])
			menu.tale.assign(TduBook.PEOPLE[you].talk[2])
			menu.who = you
		"TITLE":
			_title()


func _back() -> void:
	match place:
		"title": _leave()
		"pause", "moves": _go_on()
		"picture": _leaves_picture()
		"you", "they", "end", "won", "two_a", "two_b", "settings", "ending": _title()


func _go_on() -> void:
	place = "duel"
	menu.close()
	stage.runs = true
	hand = TduHand.new()
	TchPad.use("off" if _how.get("two", false) else "play")


func _pause() -> void:
	place = "pause"
	stage.runs = false
	TchPad.use("off")
	menu.dims = 0.62
	menu.ask("PAUSE", ["GO ON", "MOVES", PICTURE, "AGAIN", "TITLE"])


func _ended(winner: int) -> void:
	if place != "duel":                       # behind the title they start anew
		_open.call_deferred(_how, false)
		return
	versus.visible = false
	TchPad.use("off")
	menu.dims = 0.34
	if winner >= 0:                            # the words stand beside whoever has won
		create_tween().tween_property(stage, "aside", 420.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	place = "end"
	var foe: String = TduBook.PEOPLE[_how.right].name
	if winner == 0 and rung >= 0 and rung == TduBook.BOSSES.size() - 1:
		place = "won"
		SndBox.play("level_up", null, 0.0)
		TduSave.beaten(you, _tries + TduBook.BOSSES.size())
		menu.ask(TduBook.WON, ["THE END", "TITLE"], false, "%s, %d duels" % [NUMBERS[mini(TduBook.BOSSES.size(), 6)], _tries + TduBook.BOSSES.size()])
	elif winner == 0 and rung >= 0:
		SndBox.play("level_up", null, 0.0)
		menu.ask("YOU WIN", ["NEXT", "TITLE"], false, "next: " + str(TduBook.PEOPLE[TduBook.BOSSES[rung + 1].who].name))
	elif rung >= 0:
		_tries += 1
		menu.ask("%s WINS" % foe.to_upper(), ["AGAIN", "TITLE"], false, "watch the blade, then tap GUARD")
	elif _how.get("two", false):
		menu.ask("NOBODY WINS" if winner < 0 else "%s WINS" % str(TduBook.PEOPLE[[_how.left, _how.right][winner]].name).to_upper(), ["AGAIN", "RANDOM AGAIN", "OTHER FIGHTERS", "TITLE"])
	else:
		menu.ask("YOU WIN" if winner == 0 else "%s WINS" % foe.to_upper(), ["AGAIN", "RANDOM AGAIN", "OTHER FIGHTERS", "TITLE"])
	if winner >= 0 and place == "end" and menu.sub == "":
		menu.sub = "\"%s\"" % TduBook.PEOPLE[[_how.left, _how.right][winner]].talk[1]


## The controller tells the hands who was hit, and how hard.
func _shakes(e: Dictionary) -> void:
	if not TduSave.rumble or not e.id in ["hit", "counter", "repel", "broken", "ko", "block"]:
		return
	var two: bool = _how.get("two", false)
	for who in 2 if two else 1:
		var pad := TduPads.pad_of(who, Input.get_connected_joypads()) if two else TduPads.last
		if pad < 0:
			continue
		var weight := clampf(float(e.get("level", 3)) / 4.0, 0.25, 1.0)
		var mine: bool = (e.who == who) == (e.id in ["broken", "ko"])      # it happened to him
		match e.id:
			"repel": Input.start_joy_vibration(pad, 0.7, 0.2, 0.10)          # sharp: metal on metal
			"block": Input.start_joy_vibration(pad, 0.2, 0.1 if not mine else 0.3, 0.07)
			_: Input.start_joy_vibration(pad, 0.4 * weight, weight if mine else 0.35 * weight, 0.10 + 0.14 * weight)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		TduPads.last = event.device
	elif event is InputEventKey:
		TduPads.last = -1


## A controller whose battery is empty loses nobody a round.
func _unplugged(device: int, there: bool) -> void:
	if not there and (device == TduPads.last or _how.get("two", false)):
		TduPads.last = -1
		if place == "duel" and not versus.visible:
			_pause()


## One phone has room for two thumbs, not for four: two people need keys or a controller.
static func can_be_two() -> bool:
	return not TchPad.fingers or not Input.get_connected_joypads().is_empty()


static func can_leave() -> bool:
	return ResourceLoader.exists(TduBook.ARCADE) or not OS.has_feature("web")


func _leave() -> void:
	if ResourceLoader.exists(TduBook.ARCADE):
		get_tree().change_scene_to_file.call_deferred(TduBook.ARCADE)
	elif can_leave():
		get_tree().quit()


func _physics_process(_delta: float) -> void:
	var held := ActInput.read()
	var fresh := held & ~_was
	_was = held
	if versus.visible:
		if versus.step(fresh) and place == "duel":
			stage.runs = true
			hand = TduHand.new()
			TchPad.use("off" if _how.get("two", false) else "play")
		return
	if place == "duel" and stage != null and stage.coming() and fresh != 0 and stage.fighters[0].comes.clock > 8:
		stage.arrive()
	menu.left = place in ["title", "settings", "picture", "end", "won"]
	if stage != null and stage.hud != null:                 # behind a menu there are no other words
		stage.hud.writing.visible = not menu.visible
		stage.hud.visible = stage.shows_bars and not place in ["ending", "end", "won"]
	if learn != null:
		learn.visible = not menu.visible
	if menu.visible:
		menu.step(fresh)
	if Input.is_action_just_pressed(PAUSE):
		if place == "duel":
			_pause()
		elif place in ["pause", "moves"]:
			_go_on()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and place == "duel":
		_pause()
