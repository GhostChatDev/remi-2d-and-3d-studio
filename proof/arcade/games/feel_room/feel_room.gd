class_name FeelRoom
extends Node
## The training room of the action kit: a course for the legs, a hall with foes, and a laboratory for boss patterns.
## All numbers of the hero are on the screen. Win: beat the trial boss. Lose: all health gone.
## Keys: 1 to 4 or Tab change the feel, Q the foe, E what the boss does, U unlocks a skill, Escape pauses.

const LEVEL: Array[String] = [
	"##########################################################################################",
	"#......................................#.............................#...................#",
	"#......................................#.............................#...................#",
	"#........................#...#.........#.............................#...................#",
	"#...................--|..#...#.........#.............................#...................#",
	"#.....................|..#...#.........#.............................#...................#",
	"#.....................|..#...#.........#.............................#...................#",
	"#.....................|..#...#.........#.............................#...................#",
	"#.....----............|..#...#.........#..........----....................---.....---....#",
	"#.....................|........===..##.%.................................................#",
	"#..P.............^^...|.............##.%......d..............f..........t............b...#",
	"############...###########################################################################",
]
const ROOMS: Array[Rect2i] = [Rect2i(0, 0, 640, 192), Rect2i(640, 0, 480, 192), Rect2i(1120, 0, 320, 192)]
const ROOM_NAMES: Array[String] = ["COURSE", "FOES", "BOSS LAB"]
const KEYS: Dictionary = {
	"room_feel": [KEY_TAB, JOY_BUTTON_BACK], "room_foe": [KEY_Q, JOY_BUTTON_LEFT_STICK], "room_boss": [KEY_E, JOY_BUTTON_RIGHT_STICK], "room_unlock": [KEY_U, JOY_BUTTON_INVALID],
	"room_pause": [KEY_ESCAPE, JOY_BUTTON_START]}
const DUMMY: Dictionary = {"brain": "stand", "size": Vector2i(14, 26), "hp": 9999, "touch": false, "sight": 0, "colour": Color("#b9a27a"), "juggle": 12}
const TRIAL: Dictionary = {"hp": 90, "damage": 3, "size": Vector2i(34, 42), "stay": 80, "patterns": {
		"run": {"type": "charge", "warn": 32, "speed": 3.4, "steps": 90, "dizzy": 80, "recover": 30}, "jump": {"type": "leap", "warn": 28, "steps": 40, "shock": 44, "recover": 32},
		"fan": {"type": "fan", "warn": 30, "count": 5, "spread": 70.0, "shots": 2, "every": 26, "recover": 34, "shot": {"speed": 1.9}},
		"rain": {"type": "rain", "warn": 38, "columns": 7, "gap": 38.0, "every": 9, "recover": 26}, "wave": {"type": "wave", "warn": 30, "speed": 2.6, "recover": 34},
		"spiral": {"type": "spiral", "warn": 40, "arms": 3, "steps": 100, "every": 9, "recover": 44, "shot": {"speed": 1.5}}},
	"phases": [{"from": 1.0, "order": ["run", "fan", "jump"], "rest": 36}, {"from": 0.6, "pick": ["run", "wave", "jump", "rain"], "rest": 24}, {"from": 0.25, "order": ["spiral", "wave", "run", "rain"], "rest": 14, "speed": 1.2}]}
const MENU: Array[String] = ["GO ON", "START AGAIN", "LESS MOTION", "LEAVE"]

enum Mode { TITLE, PLAY, PAUSE, WON, LOST }

var view: ActPixelView
var world: Node2D
var map: ActMap
var hero: ActHero
var camera: ActCamera
var shots: ActShots
var foe: ActFoe
var dummy: ActFoe
var boss: ActBoss
var door: ActSolid
var hud: Node2D
var mode: Mode = Mode.TITLE
var feel_i: int = 0
var foe_i: int = 0
var lab_i: int = -1              # -1: the trial, else a pattern type
var menu_i: int = 0
var clock: int = 0               # steps of this run
var jump_high: int = 0           # px, last jump
var jump_far: int = 0
var jump_steps: int = 0
var combo: int = 0
var combo_damage: int = 0
var combo_left: int = 0
var _air_from: Vector2
var _air_top: float
var _air_t: int = 0
var _foe_back: int = 0
var _said: String = ""
var _said_left: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ActInput.setup()
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var k := InputEventKey.new()
			k.physical_keycode = KEYS[action][0]
			InputMap.action_add_event(action, k)
			if KEYS[action][1] != JOY_BUTTON_INVALID:
				var b := InputEventJoypadButton.new()
				b.device = -1
				b.button_index = KEYS[action][1]
				InputMap.action_add_event(action, b)
	view = ActPixelView.new()
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = Node2D.new()
	hud.draw.connect(func() -> void: FeelHud.draw(self, hud))
	view.hud.add_child(hud)
	build()
	get_tree().paused = true


func _exit_tree() -> void:
	get_tree().paused = false


## A fresh world with the hero at the start.
func build() -> void:
	ActStep.reset()
	for c in view.world.get_children():
		c.free()
	world = view.world
	var back := Node2D.new()
	back.z_index = -10
	back.draw.connect(func() -> void: FeelHud.draw_back(back))
	map = ActMap.make(LEVEL, 16, [{"by": Vector2i(0, -72), "steps": 90, "wait": 40}])
	shots = ActShots.new()
	door = ActSolid.make(Rect2i(1112, 128, 12, 48))
	hero = ActHero.new()
	hero.feel = ActFeel.preset(ActFeel.names()[feel_i])
	camera = ActCamera.new()
	camera.rooms = ROOMS
	for n: Node in [back, map, door, shots, hero, ActJuice.new(), camera]:
		world.add_child(n)
	door.on = false
	hero.place(map.spawn("P"))
	camera.follow(hero)
	camera.room_changed.connect(_enter_room)
	hero.connected_hit.connect(func(attack_name: String, result: String) -> void:
		if result == "hit":
			_count(hero.feel.attacks[attack_name].damage))
	hero.died.connect(func() -> void: _end(Mode.LOST))
	hero.parried.connect(func(_f: Node) -> void: say("PARRY"))
	foe = null
	boss = null
	dummy = ActFoe.new()
	dummy.setup("dummy", DUMMY)
	world.add_child(dummy)
	dummy.place(map.spawn("d"))
	call_foe()
	clock = 0


func say(text: String) -> void:
	_said = text
	_said_left = 90


func said() -> String:
	return _said if _said_left > 0 else ""


func _count(damage: int) -> void:
	combo = combo + 1 if combo_left > 0 else 1
	combo_damage = combo_damage + damage if combo_left > 0 else damage
	combo_left = 50


func set_preset(i: int) -> void:
	feel_i = posmod(i, ActFeel.names().size())
	hero.feel = ActFeel.preset(ActFeel.names()[feel_i])
	say(ActFeel.names()[feel_i])


func call_foe() -> void:
	if is_instance_valid(foe):
		foe.queue_free()
	foe = ActFoe.make(ActFoe.KINDS.keys()[foe_i])
	world.add_child(foe)
	foe.place(map.spawn("f") - Vector2(0, 60 if foe.flies() else 0))
	_foe_back = 0


func lab_name() -> String:
	return "TRIAL" if lab_i < 0 else ActPattern.TYPES[lab_i]


## A boss with one pattern only, or the trial with all its phases.
func call_boss() -> void:
	if is_instance_valid(boss):
		for c: Variant in boss.children:
			if is_instance_valid(c):
				(c as Node).queue_free()
		boss.queue_free()
	shots.clear()
	var plan := TRIAL
	if lab_i >= 0:
		plan = {"hp": 9999, "stay": 90, "damage": 2, "patterns": {"a": {"type": ActPattern.TYPES[lab_i], "warn": 34, "recover": 40, "shock": 40}}, "phases": [{"from": 1.0, "order": ["a"], "rest": 40}]}
	boss = ActBoss.from(plan)
	world.add_child(boss)
	boss.place(map.spawn("b"))
	boss.phase_changed.connect(func(i: int) -> void: say("PHASE %d" % (i + 1)))
	if lab_i < 0:
		boss.died.connect(func(_b: ActFoe) -> void: _end(Mode.WON))
	boss.start()


func _enter_room(i: int) -> void:
	say(ROOM_NAMES[i])
	door.on = i == 2
	if i == 2:
		hero.place(Vector2(maxf(hero.position.x, 1136), hero.position.y))
		call_boss()
	elif is_instance_valid(boss):
		boss.queue_free()


func _end(how: Mode) -> void:
	if mode == Mode.PLAY:
		mode = how
		menu_i = 0


func _physics_process(_delta: float) -> void:
	_said_left = maxi(_said_left - 1, 0)
	match mode:
		Mode.PLAY: _play()
		Mode.TITLE:
			if Input.is_action_just_pressed("act_jump"):
				_go_on()
		Mode.PAUSE: _menu()
		_:
			if Input.is_action_just_pressed("act_jump") and hero.st in ["dead", "stand"]:
				build()
				_go_on()
	if Input.is_action_just_pressed("room_pause"):
		if mode == Mode.PLAY:
			mode = Mode.PAUSE
			menu_i = 0
			get_tree().paused = true
		elif mode == Mode.PAUSE:
			_go_on()
		else:
			leave()
	hud.queue_redraw()


func _go_on() -> void:
	mode = Mode.PLAY
	hero.set("_before", 0x3ff)        # the button that closed the menu is no jump
	get_tree().paused = false


func leave() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(Launcher.MAIN)


func _menu() -> void:
	menu_i = posmod(menu_i + int(Input.is_action_just_pressed("act_down")) - int(Input.is_action_just_pressed("act_up")), MENU.size())
	if not Input.is_action_just_pressed("act_jump"):
		return
	match menu_i:
		0: _go_on()
		1:
			build()
			_go_on()
		2: ActJuice.calm = not ActJuice.calm
		3: leave()


func _play() -> void:
	if ActStep.running():
		clock += 1
		combo_left = maxi(combo_left - 1, 0)
	for i in ActFeel.names().size():
		if Input.is_physical_key_pressed(KEY_1 + i) and feel_i != i:
			set_preset(i)
	if Input.is_action_just_pressed("room_feel"):
		set_preset(feel_i + 1)
	if Input.is_action_just_pressed("room_foe"):
		foe_i = (foe_i + 1) % ActFoe.KINDS.size()
		call_foe()
		say(foe.kind)
	if Input.is_action_just_pressed("room_boss"):
		lab_i = lab_i + 1 if lab_i + 1 < ActPattern.TYPES.size() else -1
		say(lab_name())
		if camera.room == 2:
			call_boss()
	if Input.is_action_just_pressed("room_unlock"):
		say("FOUND: DOUBLE JUMP" if "air_jump" in hero.feel.off else "NOTHING TO FIND")
		hero.feel.unlock("air_jump")
	if not is_instance_valid(foe) or foe.st == "dead":
		_foe_back += 1
		if _foe_back > 120:
			call_foe()
	_measure()


## Height, width and time of the last jump, as they really were.
func _measure() -> void:
	if hero.on_floor:
		if _air_t > 2:
			jump_high = int(_air_from.y - _air_top)
			jump_far = int(absf(hero.position.x - _air_from.x))
			jump_steps = _air_t
		_air_t = 0
		_air_from = hero.position
		_air_top = hero.position.y
	elif ActStep.running():
		_air_t += 1
		_air_top = minf(_air_top, hero.position.y)
