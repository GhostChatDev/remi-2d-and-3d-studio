class_name MapTitle
extends TalScreen
## The title: the name in our own lettering over the landing by evening, any key, then Go on, Start, saved games, settings. The picture behind it is the game's own (MapGame._title).

const PICTURE: String = "res://game/ui/title.webp"
const COMES: int = 40                    # steps until it is fully there

var mode: String = "press"               # press, "", new, load, hard
var _slot: int = 0                        # the slot a new game goes into, while the difficulty is chosen
var _t: int = 0
var _name: TextureRect
var _press: Label


func build() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var small := mode in ["new", "load", "hard"]
	_name = TextureRect.new()
	_name.texture = load(PICTURE) if ResourceLoader.exists(PICTURE) else null
	_name.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_name.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	var wide := minf(look.view.x * (0.30 if small else 0.50), look.view.y * (0.52 if small else 0.90))
	_name.size = Vector2(wide, wide * 0.5)
	var bar := maxf(look.view.x - look.view.y * 16.0 / 9.0, 0.0) * 0.5         # a wide phone: dark at both sides of the picture
	_name.position = Vector2((look.view.x - bar * 2.0) * 0.955 + bar - wide, look.view.y * 0.035)
	add_child(_name)
	if mode == "press":
		return _build_press()
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * (13.0 if not small else 24.0), look.view.x * 0.6)
	all.add_theme_constant_override("separation", look.px(0.12))
	add_child(all)
	if mode == "":
		_first_list(all)
	elif mode == "hard":
		_levels(all)
	else:
		_slots(all)
	var top := _name.position.y + _name.size.y + look.size * 0.2
	all.position = Vector2(_name.position.x + (wide - all.custom_minimum_size.x) * 0.5, top)
	all.position.x = minf(all.position.x, look.view.x * 0.97 - all.custom_minimum_size.x)
	var needs := all.get_combined_minimum_size().y
	if top + needs > look.view.y * 0.985:                    # large letters: the name makes room
		all.position.y = maxf(look.view.y * 0.985 - needs, look.size * 0.3)
		_name.visible = all.position.y > _name.position.y + _name.size.y * 0.75


## A small slip of paper on the wall: over bunting and lit windows plain letters are hard to read.
func _build_press() -> void:
	_press = look.label(_press_words(), 1.25, look.ink)
	var paper := StyleBoxTexture.new()
	paper.texture = load("res://game/ui/slip.webp")
	paper.set_texture_margin_all(26)
	_press.add_theme_stylebox_override("normal", paper)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_press.size = Vector2(look.size * 12.0, look.size * 2.3)
	_press.position = Vector2(_name.position.x + (_name.size.x - _press.size.x) * 0.5, _name.position.y + _name.size.y + look.size * 1.0)
	add_child(_press)


## The thumbs come a moment after the game, so this is asked again and again.
func _press_words() -> String:
	return t("map_ui.touch" if TchPad.on() else "map_ui.press")


func _first_list(all: VBoxContainer) -> void:
	var last := _last()
	if last > 0:
		all.add_child(_slip(t("map_ui.go_on"), func() -> void: host.start("load", last), "go_on"))
	all.add_child(_slip(t("map_ui.start"), _new, "new"))
	if range(1, TalSlots.COUNT + 1).any(func(n: int) -> bool: return g.slots.look(n).is != "empty"):
		all.add_child(_slip(t("map_ui.saves"), _to.bind("load"), "load"))
	all.add_child(_slip(t("map_ui.settings"), func() -> void: host.open("settings"), "settings"))
	if not OS.has_feature("web"):
		all.add_child(_slip(t("map_ui.leave"), func() -> void: host.chosen.emit("quit", 0), "leave"))


func _slip(text: String, does: Callable, id_: String) -> Button:
	var b := look.button(text, does, id_)
	b.custom_minimum_size.y = maxf(look.px(2.3), look.finger)
	b.add_theme_font_size_override("font_size", look.px(1.25))
	return b


## The slot that was played last, else any good one.
func _last() -> int:
	var last: int = TalSettings.now.slot
	if last > 0 and _is_good(last):
		return last
	for n in range(1, TalSlots.COUNT + 1):
		if _is_good(n):
			return n
	return 0


func _is_good(n: int) -> bool:
	var s := g.slots.look(n)
	return s.is in ["good", "second"] and not s.newer


## A free slot is taken without a question.
func _new() -> void:
	var n := MapSaves.free_slot(g)
	if n > 0:
		_slot = n
		_to("hard")
	else:
		_to("new")


func _to(m: String) -> void:
	mode = m
	_chosen_id = "slot_1" if m in ["new", "load"] else "hard_%d" % MapHard.USUAL if m == "hard" else ""
	SndBox.play("select")
	host.set("_quiet", 3)
	rebuild()


func _slots(all: VBoxContainer) -> void:
	for n in range(1, TalSlots.COUNT + 1):
		var s := g.slots.look(n)
		var words := t("title.empty") if s.is == "empty" else t("save.broken") if s.is == "broken" else t("save.newer") if s.newer else "%s   %s" % [t("room." + s.room), _played(s.steps)]
		var b := _slip("%d   %s" % [n, words], _pick.bind(n), "slot_%d" % n)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		all.add_child(b)
	all.add_child(_slip(t("map_ui.back"), _to.bind(""), "back"))


@warning_ignore("integer_division")
func _played(steps: int) -> String:
	return "%d:%02d" % [steps / 216000, steps / 3600 % 60]


func _pick(n: int) -> void:
	SndBox.play("select")
	var s := g.slots.look(n)
	if mode == "load":
		if _is_good(n):
			host.start("load", n)
		else:
			host.toasts.say(t("save.empty") if s.is == "empty" else t("save.broken"))
		return
	host.ask(t("map_ui.new_over"), [[t("map_ui.yes_new"), func() -> void:
		_slot = n
		_to("hard")], [t("map_ui.back"), Callable()]])


## How hard it is to be. What is not open yet says how it is opened.
func _levels(all: VBoxContainer) -> void:
	var which := _slip(t("map_ui.hard_which"), func() -> void: pass, "which_one")       # a heading on a slip, not a choice
	which.focus_mode = FOCUS_NONE
	which.mouse_filter = MOUSE_FILTER_IGNORE
	all.add_child(which)
	for n in range(1, MapHard.MOST + 1):
		var open_ := n <= MapHard.opened()
		var words := "%d  %s   %s" % [n, t("map_ui.hard_%d" % n), t("map_ui.hard_%d_says" % n) if open_ else t("map_ui.hard_%d_locked" % n)]
		var b := _slip(words, func() -> void:
			MapHard.pending = n
			host.start("new", _slot), "hard_%d" % n)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not open_
		b.focus_mode = FOCUS_ALL if open_ else FOCUS_NONE
		all.add_child(b)
	all.add_child(_slip(t("map_ui.back"), _to.bind(""), "back"))


func first() -> String:
	return {"": "go_on" if _last() > 0 else "new", "press": "", "hard": "hard_%d" % MapHard.USUAL}.get(mode, "slot_1")


func back() -> bool:
	if mode in ["new", "load", "hard"]:
		_to("")
	return true


func yes() -> void:
	if mode == "press":
		_to("")
	else:
		super()


## Any key at all, any button, a finger.
func _input(event: InputEvent) -> void:
	if mode != "press" or _t < 12 or not is_visible_in_tree():
		return
	var pressed: bool = event is InputEventKey and event.pressed and not event.echo or event is InputEventJoypadButton and event.pressed or event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed
	if pressed:
		_to.call_deferred("")


func _physics_process(_delta: float) -> void:
	_t += 1
	var there := smoothstep(0.0, 1.0, float(_t) / COMES)
	if is_instance_valid(_name) and _t <= COMES and mode == "press":
		_name.modulate.a = there
		_name.position.y = look.view.y * (0.035 - 0.02 * (1.0 - there))
	if is_instance_valid(_press) and mode == "press":
		_press.text = _press_words()
		_press.modulate.a = there * (1.0 if ActJuice.calm else 0.86 + 0.14 * sin(_t * 0.06))
