class_name CasGame
extends Node
## Lowcandle House. Holds the picture, the menus, talk, fades and settings; the two ways to play are CasPlayHouse and
## CasPlayTurn. The world stands still whenever something lies over it.

const KEYS: Dictionary = {"cas_pause": [[KEY_ESCAPE], JOY_BUTTON_START], "cas_map": [[KEY_M, KEY_TAB], JOY_BUTTON_BACK], "cas_flask": [[KEY_Q, KEY_R], JOY_BUTTON_RIGHT_STICK]}
const FADE: int = 9                       # steps to black and again back

var view: ActPixelView
var hud: Node2D
var play: CasPlay = null
var menu: CasMenu = null
var title: CasTitle = null
var ending: CasEnding = null
var map_open: bool = false
var lines: Array[String] = []             # talk: "Name|what is said"
var line_t: int = 0
var toasts: Array[Dictionary] = []        # {"icon", "text", "line", "left"}
var place_text: String = ""
var place_left: int = 0
var saved: Dictionary = {}
var settings: Dictionary = {"music": 0.8, "sfx": 0.9, "calm": false}
var bot: Callable = Callable()            # func() -> int, bits of ActInput
var clock: int = 0
var _after: Callable
var _fade: int = 0                        # above 0: goes dark, below 0: comes back
var _middle: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -50
	add_actions()
	ActPattern.extra["brood"] = CasFoes.brood
	CasMusic.ready()
	view = ActPixelView.new()
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = Node2D.new()
	hud.draw.connect(_draw_all)
	view.hud.add_child(hud)
	saved = CasSave.read()
	settings.merge(saved.get("settings", {}), true)
	apply_settings()
	to_title()


func _exit_tree() -> void:
	get_tree().paused = false


static func add_actions() -> void:
	ActInput.setup()
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action][0]:
			var k := InputEventKey.new()
			k.physical_keycode = key
			InputMap.action_add_event(action, k)
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = KEYS[action][1]
		InputMap.action_add_event(action, b)


func apply_settings() -> void:
	SndBox.set_volume("Music", settings.music)
	SndBox.set_volume("Sfx", settings.sfx)
	ActJuice.calm = settings.calm


func save(part: String, what: Dictionary) -> void:
	saved[part] = what
	saved["settings"] = settings
	if not CasSave.write(saved):
		toast("item", "Not saved", "The disk would not take it.")


# ---- the order of things

func quiet() -> bool:
	return play != null and menu == null and lines.is_empty() and ending == null and not map_open and _fade == 0


func _physics_process(_delta: float) -> void:
	clock += 1
	var live := quiet()
	if _fade != 0:
		_step_fade()
	elif not lines.is_empty():
		_step_talk()
	elif menu != null:
		menu.step()
	elif ending != null:
		ending.step()
	elif map_open:
		if ["cas_map", "cas_pause", "act_dash", "act_jump"].any(func(a: String) -> bool: return Input.is_action_just_pressed(a)):
			map_open = false
			SndBox.play("menu")
	elif title != null:
		title.step()
	elif play != null:
		play.step()
		if quiet():
			if Input.is_action_just_pressed("cas_pause"):
				open_pause()
			elif Input.is_action_just_pressed("cas_map"):
				map_open = true
				SndBox.play("menu")
			elif Input.is_action_just_pressed("cas_flask"):
				play.flask()
	if live and quiet():
		place_left = maxi(place_left - 1, 0)
	if not toasts.is_empty() and (live or play == null):
		toasts[0].left -= 1
		if toasts[0].left <= 0:
			toasts.pop_front()
	if not is_inside_tree():                 # left for the arcade
		return
	if _fade == 0:
		TchPad.use("play" if quiet() else "menu")
	var stop := play != null and not quiet()
	if get_tree().paused and not stop and play != null:
		play.hero._before = 0x3ff            # the button that closed a menu does nothing more
	get_tree().paused = stop
	if clock % 3 == 0 or not quiet() or _fade != 0:      # twenty pictures a second are enough for numbers
		hud.queue_redraw()


func through(middle: Callable) -> void:
	_middle = middle
	_fade = 1


func _step_fade() -> void:
	if _fade > 0:
		_fade += 1
		if _fade > FADE:
			_fade = -FADE
			_middle.call()
	else:
		_fade += 1


func darkness() -> float:
	return clampf(float(absi(_fade)) / FADE, 0.0, 1.0) if _fade != 0 else 0.0


func talk(what: Array, after: Callable = Callable()) -> void:
	lines.assign(what)
	line_t = 0
	_after = after


func _step_talk() -> void:
	line_t += 1
	var words := lines[0].get_slice("|", 1)
	if line_t < words.length() and line_t % 4 == 0:
		SndBox.play("step", null, 0.3)
	if line_t > 6 and (Input.is_action_just_pressed("act_jump") or Input.is_action_just_pressed("act_attack") or Input.is_action_just_pressed("ui_accept")):
		if line_t < words.length():
			line_t = words.length()
			return
		SndBox.play("menu")
		lines.pop_front()
		line_t = 0
		if lines.is_empty() and _after.is_valid():
			var f := _after
			_after = Callable()
			f.call()


func toast(icon: String, text: String, line: String = "") -> void:
	toasts.append({"icon": icon, "text": text, "line": line, "left": 170})


func say_place(text: String) -> void:
	place_text = text
	place_left = 130


# ---- where one can go

func _clear() -> void:
	if play != null:
		play.end()
	play = null
	menu = null
	ending = null
	map_open = false
	lines.clear()
	toasts.clear()
	place_left = 0
	if title != null:
		title.free()
	title = null


func to_title() -> void:
	_clear()
	title = CasTitle.new()
	title.game = self
	view.world.add_child(title)
	get_tree().paused = false


func start_house(new: bool) -> void:
	through(func() -> void:
		_clear()
		var p := CasPlayHouse.new()
		play = p
		p.begin(self, {} if new else saved.get("house", {})))


func start_turn(seed_wanted: int, step_: int) -> void:
	through(func() -> void:
		_clear()
		var p := CasPlayTurn.new()
		play = p
		p.begin(self, seed_wanted, step_))


func finish(which: String, facts: Array) -> void:
	through(func() -> void:
		_clear()
		ending = CasEnding.new()
		ending.begin(self, which, facts))


func leave() -> void:
	SndBox.stop_music(0.3)
	get_tree().paused = false
	get_tree().change_scene_to_file(Launcher.MAIN)


func close_menu() -> void:
	menu = null


func open_pause() -> void:
	var rows: Array = [{"text": "Go on", "go": close_menu}]
	rows.append_array(play.pause_rows())
	var next := play.goal()
	if not next.is_empty():
		rows[0]["line"] = "Next: %s." % next.text
	rows.append({"text": "How to play", "go": func() -> void: open_help(open_pause)})
	rows.append({"text": "Sound and motion", "go": func() -> void: open_settings(open_pause)})
	rows.append({"text": "Leave for the title", "go": func() -> void: through(to_title)})
	menu = CasMenu.make("The clock stands still", rows, close_menu)


func open_settings(back: Callable) -> void:
	var volume := func(key: String) -> Dictionary:
		return {"text": "Music" if key == "music" else "Sounds", "value": func() -> String: return "%d %%" % roundi(settings[key] * 100),
			"turn": func(d: int) -> void: _change(key, clampf(snappedf(settings[key] + d * 0.1, 0.1), 0.0, 1.0)), "line": "Left and right."}
	var motion := func(_d: int = 0) -> void: _change("calm", not settings.calm)
	menu = CasMenu.make("Sound and motion", [volume.call("music"), volume.call("sfx"),
		{"text": "Less motion", "value": func() -> String: return "yes" if settings.calm else "no", "turn": motion, "go": motion, "line": "No shaking, no flashes, fewer sparks."},
		{"text": "Back", "go": back}], back)


func _change(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	saved["settings"] = settings
	CasSave.write(saved)


func open_help(back: Callable) -> void:
	var more := func() -> void:
		menu = CasMenu.make("Good to know", [{"text": "Back", "go": back}], back)
		menu.wide = 296
		menu.note = CasWords.HELP
	menu = CasMenu.make("How to play", [{"text": "Good to know", "go": more}, {"text": "Back", "go": back}], back)
	menu.wide = 296
	menu.table = CasWords.KEYS


func _input(event: InputEvent) -> void:
	if menu == null or menu.typing.is_null() or not event is InputEventKey or not event.pressed:
		return
	var key := event as InputEventKey
	if key.keycode == KEY_BACKSPACE:
		menu.typing.call("\b")
	elif key.unicode > 32 and key.unicode < 127:
		menu.typing.call(char(key.unicode).to_upper())


func _draw_all() -> void:
	CasHud.draw(self, hud)
