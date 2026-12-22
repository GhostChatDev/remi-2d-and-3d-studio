class_name Launcher
extends Control
## The front page: every game with its picture, one line and its keys; starts the one you choose and remembers it.
## A game is a folder games/<name>/ with a game.json: {"title", "line", "scene", "order", "kind", "players", "keys": [[what, keyboard, controller]],
## "tip", "touch": layouts for TchPad}; its picture is front/<name>.jpg (tools/make_front.gd).
## A game can be named from outside: index.html?game=blade, or on the command line  -- --game=blade

const MAIN: String = "res://main.tscn"
const EDGE: float = 56.0
const BACKDROP: String = "shader_type canvas_item;
uniform sampler2D a : filter_linear; uniform sampler2D b : filter_linear; uniform float turn = 1.0; uniform float drift = 0.0; uniform float up = 0.0;
uniform vec4 dark : source_color;
void fragment() {
	vec2 uv = (UV - 0.5) * (mix(0.86, 0.95, up) - 0.02 * sin(drift)) + 0.5 + vec2(0.012 * sin(drift * 0.7), 0.0);
	vec3 c = mix(texture(a, uv).rgb, texture(b, uv).rgb, smoothstep(0.0, 1.0, turn));
	float left = mix(smoothstep(0.06, 0.7, UV.x), 1.0, up);
	float low = 1.0 - smoothstep(mix(0.62, 0.7, up), 1.0, UV.y);
	COLOR = vec4(mix(dark.rgb, c, left * low), 1.0);
}"

static var _asked: bool = false            # the game named from outside is started once

var list: Array[Dictionary] = []
var cards: Array[FrontCard] = []
var at: int = 0
var sheet: FrontSheet = null
var _scene: ColorRect
var _head: HBoxContainer
var _text: VBoxContainer
var _kind: Label
var _title: Label
var _line: Label
var _play: Button
var _keys: Button
var _strip: ScrollContainer
var _grid: GridContainer
var _new_by_hand: bool = false             # this click has only just chosen the card
var _base: Vector2i
var _drift: float = 0.0


static func games() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for folder in DirAccess.get_directories_at("res://games"):
		var path := "res://games/%s/game.json" % folder
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
			var game: Dictionary = json.data
			game["folder"] = folder
			out.append(game)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("order", 99) < b.get("order", 99))
	return out


func _ready() -> void:
	TchPad.finish()
	TchPad.fingers = TchPad.fingers or TchPad.on_a_phone()
	FrontSave.read()
	list = games()
	_build()
	_base = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	get_window().size_changed.connect(_lay)
	resized.connect(_lay)
	_lay()
	_sound()
	SndBox.music("menu")
	for i in list.size():
		if list[i].folder == FrontSave.last:
			at = i
	choose(at)
	cards[at].grab_focus()
	var named := "" if _asked else _named()
	_asked = true
	for i in list.size():
		if list[i].folder == named:
			choose(i)
			start.call_deferred()


func _exit_tree() -> void:
	get_window().size_changed.disconnect(_lay)
	resized.disconnect(_lay)
	get_window().content_scale_size = _base


## The game a link or a command line asks for.
static func _named() -> String:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--game="):
			return word.get_slice("=", 1)
	if OS.has_feature("web"):
		return game_in(str(JavaScriptBridge.get_interface("window").location.search))
	return ""


## The game in the last part of a web address, such as "?game=blade&x=1".
static func game_in(search: String) -> String:
	for word in search.trim_prefix("?").split("&"):
		if word.begins_with("game="):
			return word.get_slice("=", 1).uri_decode()
	return ""


func _build() -> void:
	var back := ColorRect.new()
	back.color = FrontUi.BACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	_scene = ColorRect.new()
	_scene.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = BACKDROP
	m.set_shader_parameter("dark", FrontUi.BACK)
	_scene.material = m
	add_child(_scene)

	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 12)
	add_child(_head)
	var icon := TextureRect.new()
	icon.texture = load("res://front/icon.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(48, 48)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	_head.add_child(icon)
	var name_label := FrontUi.label("STUDIO ARCADE", 24, FrontUi.INK, 1.0, 3)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_child(name_label)
	_small("ABOUT", func(_b: Button) -> void: _open(FrontSheet.about()))
	_small("SOUND ON" if FrontSave.sound else "SOUND OFF", func(b: Button) -> void:
		FrontSave.sound = not FrontSave.sound
		b.text = "SOUND ON" if FrontSave.sound else "SOUND OFF"
		FrontSave.write()
		_sound())
	if OS.has_feature("pc"):
		_small("QUIT", func(_b: Button) -> void: get_tree().quit())

	_text = VBoxContainer.new()
	_text.add_theme_constant_override("separation", 8)
	add_child(_text)
	_kind = FrontUi.label("", 18, FrontUi.LIGHT, 0.6, 2)
	_text.add_child(_kind)
	_title = FrontUi.label("", 68, FrontUi.INK, 1.3)
	_title.add_theme_constant_override("line_spacing", -14)
	_text.add_child(_title)
	_line = FrontUi.label("", 22, Color("#ddd3ee"))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_child(_line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_text.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_text.add_child(row)
	_play = FrontUi.button("PLAY", 68, 26, true)
	_play.custom_minimum_size.x = 190
	_play.pressed.connect(start)
	row.add_child(_play)
	_keys = FrontUi.button("KEYS", 68, 22)
	_keys.pressed.connect(func() -> void: _open(FrontSheet.keys(list[at], false)))
	row.add_child(_keys)
	_text.add_child(FrontUi.label("Keyboard, controller or touch", 16, FrontUi.SOFT))

	_strip = ScrollContainer.new()
	_strip.follow_focus = true
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_strip)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 14)
	_strip.add_child(_grid)
	for i in list.size():
		var card := FrontCard.new(list[i])
		card.name = list[i].folder
		card.last = list[i].folder == FrontSave.last
		card.focus_entered.connect(func() -> void:
			_new_by_hand = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and at != i
			if at != i:
				SndBox.play("menu")
			choose(i))
		card.pressed.connect(func() -> void:       # a click on another game shows it, a second one starts it
			if _new_by_hand:
				_new_by_hand = false
			else:
				start())
		_grid.add_child(card)
		cards.append(card)
	for i in cards.size():
		cards[i].focus_neighbor_left = cards[i].get_path_to(cards[posmod(i - 1, cards.size())])
		cards[i].focus_neighbor_right = cards[i].get_path_to(cards[(i + 1) % cards.size()])


func _small(text: String, what: Callable) -> void:
	var b := FrontUi.button(text, 56, 16)
	b.pressed.connect(func() -> void: what.call(b))
	_head.add_child(b)


## Wide: the picture fills the right, the games are a row below. Upright (a phone in one hand): picture, words, then two columns.
func _lay() -> void:
	var window := get_window().size
	var upright := window.y > window.x
	var base := Vector2i(_base.y, _base.x) if upright else _base
	if get_window().content_scale_size != base:
		get_window().content_scale_size = base          # calls this again with the new size
		return
	var edge := 28.0 if upright else EDGE
	_head.position = Vector2(edge, 20)
	_head.size = Vector2(size.x - edge * 2, 56)
	var wide := size.x if upright else maxf(size.x * 0.74, size.y * 0.86 * 16.0 / 9.0)
	_scene.size = Vector2(wide, wide * 9.0 / 16.0)
	_scene.position = Vector2(size.x - wide, 90.0 if upright else 0.0)
	(_scene.material as ShaderMaterial).set_shader_parameter("up", float(upright))
	_title.add_theme_font_size_override("font_size", 56 if upright else 68)
	_text.position = Vector2(edge, _scene.size.y + 40.0 if upright else 122.0)
	_text.size = Vector2(minf(size.x - edge * 2, 600), 0)
	_grid.columns = 2 if upright else maxi(cards.size(), 1)
	var card := (size.x - edge * 2 - 18) * 0.5 if upright else 214.0
	for c in cards:
		c.fit(card)
	var top := _text.position.y + 360.0 if upright else size.y - (card * 9.0 / 16.0 + FrontCard.NAME_TALL) - 24.0
	_strip.position = Vector2(edge, top)
	_strip.size = Vector2(size.x - edge * (2.0 if upright else 1.0), size.y - top)
	for i in cards.size():
		var above: Control = _play if not upright or i < 2 else cards[i - 2]
		cards[i].focus_neighbor_top = cards[i].get_path_to(above)
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(cards[mini(i + 2, cards.size() - 1)]) if upright else NodePath(".")


func choose(i: int) -> void:
	var m := _scene.material as ShaderMaterial
	m.set_shader_parameter("a", FrontCard.picture(list[at].folder))
	m.set_shader_parameter("b", FrontCard.picture(list[i].folder))
	m.set_shader_parameter("turn", 0.0)
	create_tween().tween_property(m, "shader_parameter/turn", 1.0, 0.3)
	at = i
	for k in cards.size():
		cards[k].chosen = k == i
	_kind.text = "%s   /   %s" % [str(list[i].get("kind", "")).to_upper(), str(list[i].get("players", "")).to_upper()]
	_title.text = list[i].get("title", "")
	_line.text = list[i].get("line", "")
	_play.focus_neighbor_bottom = _play.get_path_to(cards[i])
	_keys.focus_neighbor_bottom = _keys.get_path_to(cards[i])


## Plays the chosen game; the first time it shows the keys before.
func start() -> void:
	var game := list[at]
	SndBox.play("select")
	if not game.folder in FrontSave.seen:
		_open(FrontSheet.keys(game, true))
		return
	_go(game)


func _go(game: Dictionary) -> void:
	if not game.folder in FrontSave.seen:
		FrontSave.seen.append(game.folder)
	FrontSave.last = game.folder
	FrontSave.write()
	SndBox.stop_music(0.3)
	TchPad.begin(game.get("touch", {}))
	get_tree().change_scene_to_file(game.scene)


func _open(p_sheet: FrontSheet) -> void:
	_shut()
	sheet = p_sheet
	sheet.closed.connect(_shut)
	sheet.go.connect(func() -> void: _go(list[at]))
	add_child(sheet)
	for c: Control in [_head, _text, _strip]:
		c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED


func _shut() -> void:
	if sheet == null:
		return
	for c: Control in [_head, _text, _strip]:
		c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	sheet.queue_free()
	sheet = null
	cards[at].grab_focus()


func _sound() -> void:
	AudioServer.set_bus_mute(0, not FrontSave.sound)


func _process(delta: float) -> void:
	_drift += delta * 0.25
	(_scene.material as ShaderMaterial).set_shader_parameter("drift", _drift)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		TchPad.fingers = true
	elif event is InputEventKey:
		TchPad.fingers = false
