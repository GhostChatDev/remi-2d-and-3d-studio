class_name TduGame
extends Node
## TIDE DUEL from the title to the last boss. A duel itself is TduStage; here is only what comes before and after it.
## From outside: -- ladder=nerin      or  left=remi right=fisher stage=roof level=3

const LADDER: String = "BOSS LADDER"
const DUEL: String = "ONE DUEL"
const CHANCE: String = "ALL RANDOM"
const LEAVE: String = "LEAVE"
const PAUSE: String = "act_pause"
const SONGS: Dictionary = {"toll": "fight_1", "street": "fight_2", "roof": "boss"}

var stage: TduStage
var menu: TduMenu
var place: String = ""                 # title, you, they, duel, pause, end, moves, won
var you: String = "remi"
var they: String = "toll_keeper"
var rung: int = -1                     # of the ladder; -1: a single duel
var level: int = 2
var hand := TduHand.new()
var _was: int = 0
var _how: Dictionary = {}
var _tries: int = 0


func _ready() -> void:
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
	var over := CanvasLayer.new()
	over.layer = 30
	add_child(over)
	menu = TduMenu.new()
	over.add_child(menu)
	menu.chosen.connect(_chosen)
	menu.back.connect(_back)
	_title()


func _exit_tree() -> void:
	SndBox.stop_music(0.2)


# --- the screens ----------------------------------------------------------------------------------------------------------------------------------

func _title() -> void:
	place = "title"
	rung = -1
	var two := _two()
	_open({"left": two[0], "right": two[1], "stage": TduBook.STAGES.keys().pick_random(), "level": 4, "left_level": 4}, false)
	SndBox.music("menu")
	TchPad.use("off")
	menu.dims = 0.42
	menu.ask("TIDE DUEL", [LADDER, DUEL, CHANCE, LEAVE], false, "deflect, dodge, strike back")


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
		stage.control[0] = func() -> int: return hand.press(ActInput.read(), stage.sim, 0)
	stage.over.connect(_ended)
	add_child(stage)
	move_child(stage, 0)


func _duel(how: Dictionary) -> void:
	place = "duel"
	menu.close()
	_open(how, true)
	SndBox.music(SONGS[how.stage])
	TchPad.use("play")


func _climb() -> void:
	var one: Dictionary = TduBook.BOSSES[rung]
	_duel({"left": you, "right": one.who, "stage": one.stage, "level": one.level})


func _chosen(id: String) -> void:
	match place:
		"title":
			match id:
				LADDER, DUEL:
					rung = 0 if id == LADDER else -1
					place = "you"
					menu.dims = 0.72
					menu.ask("WHO ARE YOU?", TduBook.ORDER + [TduMenu.RANDOM], true)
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
				menu.at = 2
		"chance":
			you = id
			var others := TduBook.ORDER.filter(func(one: String) -> bool: return one != you)
			_duel({"left": you, "right": others.pick_random(), "stage": TduBook.STAGES.keys().pick_random(), "level": level})
		"they":
			they = id
			_duel({"left": you, "right": they, "stage": TduBook.STAGES.keys().pick_random(), "level": level})
		"pause", "end", "won", "moves":
			_word(id)


func _word(id: String) -> void:
	match id:
		"GO ON":
			_go_on()
		"AGAIN":
			_duel(_how)
		"NEXT":
			rung += 1
			_climb()
		"MOVES":
			place = "moves"
			menu.ask("MOVES", ["GO ON"], false, "")
			menu.sub = "SKILL: shot    ahead + SKILL: rush    down + SKILL: up    bar full: the great one"
		"OTHER FIGHTERS":
			place = "you"
			rung = -1
			menu.dims = 0.72
			menu.ask("WHO ARE YOU?", TduBook.ORDER + [TduMenu.RANDOM], true)
		"RANDOM AGAIN":
			var two := _two()
			_duel({"left": two[0], "right": two[1], "stage": TduBook.STAGES.keys().pick_random(), "level": level})
		"TITLE":
			_title()


func _back() -> void:
	match place:
		"title": _leave()
		"pause", "moves": _go_on()
		"you", "they", "end", "won": _title()


func _go_on() -> void:
	place = "duel"
	menu.close()
	stage.runs = true
	hand = TduHand.new()
	TchPad.use("play")


func _pause() -> void:
	place = "pause"
	stage.runs = false
	TchPad.use("off")
	menu.dims = 0.62
	menu.ask("PAUSE", ["GO ON", "MOVES", "AGAIN", "TITLE"])


func _ended(winner: int) -> void:
	if place != "duel":                       # behind the title they start anew
		_open.call_deferred(_how, false)
		return
	TchPad.use("off")
	menu.dims = 0.50
	place = "end"
	var foe: String = TduBook.PEOPLE[_how.right].name
	if winner == 0 and rung >= 0 and rung == TduBook.BOSSES.size() - 1:
		place = "won"
		SndBox.play("level_up", null, 0.0)
		menu.ask("THE TIDE IS YOURS", ["AGAIN", "TITLE"], false, "all three bosses, %d tries" % (_tries + TduBook.BOSSES.size()))
	elif winner == 0 and rung >= 0:
		SndBox.play("level_up", null, 0.0)
		menu.ask("YOU WIN", ["NEXT", "TITLE"], false, "next: " + str(TduBook.PEOPLE[TduBook.BOSSES[rung + 1].who].name))
	elif rung >= 0:
		_tries += 1
		menu.ask("%s WINS" % foe.to_upper(), ["AGAIN", "TITLE"], false, "watch the blade, then tap GUARD")
	else:
		menu.ask("YOU WIN" if winner == 0 else "%s WINS" % foe.to_upper(), ["AGAIN", "RANDOM AGAIN", "OTHER FIGHTERS", "TITLE"])


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred(Launcher.MAIN)


func _physics_process(_delta: float) -> void:
	var held := ActInput.read()
	var fresh := held & ~_was
	_was = held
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
