extends Node
## Title screen and settings. The yard runs behind it. Works with keyboard, controller and touch.
## Settings are kept in user://settings.json, apart from the game save.

const SETTINGS: String = "user://settings.json"
const LANGUAGES: Dictionary = {"en": "English", "fr": "Français"}

var settings: Dictionary = {"language": "en", "music": 0.8, "sound": 0.8, "effects": true, "reduced_motion": false, "instant_text": false}
var yard: Yard
var menu: VBoxContainer
var layer: CanvasLayer
var playing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var json := JSON.new()   # unlike JSON.parse_string, a damaged file prints no error
	if FileAccess.file_exists(SETTINGS) and json.parse(FileAccess.get_file_as_string(SETTINGS)) == OK and json.data is Dictionary:
		var saved: Dictionary = json.data
		for k: String in settings:
			if typeof(saved.get(k)) == typeof(settings[k]):
				settings[k] = saved[k]
	yard = (load("res://main.tscn") as PackedScene).instantiate()
	yard.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(yard)
	yard.player.controls_enabled = false
	yard.show_hud(false)
	yard.game.talking = true   # holds the clock and the sweeper
	yard.rig.yaw = -0.35
	layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color("#1a142099")
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 520.0
	layer.add_child(shade)
	menu = VBoxContainer.new()
	menu.position = Vector2(64, 72)
	menu.custom_minimum_size.x = 390.0
	menu.add_theme_constant_override("separation", 10)
	layer.add_child(menu)
	_build()
	_apply()


func _build() -> void:
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.text = "Relay Yard"
	RunGame.style_label(title, 64)
	menu.add_child(title)
	_button("menu_play", play).grab_focus()
	_button("menu_language", func() -> void:
		var ids := LANGUAGES.keys()
		settings.language = ids[(ids.find(settings.language) + 1) % ids.size()]
		_apply()
		_build(), LANGUAGES[settings.language])
	for key: String in ["music", "sound"]:
		var row := Label.new()
		row.text = tr("menu_" + key)
		RunGame.style_label(row, 20)
		menu.add_child(row)
		var slider := HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.1
		slider.value = settings[key]
		slider.custom_minimum_size.y = 32.0
		slider.value_changed.connect(func(v: float) -> void:
			settings[key] = v
			_apply())
		menu.add_child(slider)
	for key: String in ["effects", "reduced_motion", "instant_text"]:
		var check := CheckButton.new()
		check.text = tr("menu_" + key)
		check.button_pressed = settings[key]
		check.custom_minimum_size.y = 48.0
		check.add_theme_font_size_override("font_size", 20)
		check.toggled.connect(func(on: bool) -> void:
			settings[key] = on
			_apply())
		menu.add_child(check)


func _button(text: String, action: Callable, value: String = "") -> Button:
	var b := Button.new()
	b.text = tr(text) + ("" if value == "" else ": " + value)
	b.custom_minimum_size.y = 56.0
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	menu.add_child(b)
	return b


func _apply() -> void:
	TranslationServer.set_locale(settings.language)
	for pair: Array in [["Music", settings.music], ["SFX", settings.sound]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pair[1], 0.0001)))
		AudioServer.set_bus_mute(bus, pair[1] <= 0.0)
	yard.rig.reduced_motion = settings.reduced_motion
	yard.story.box.chars_per_second = 0.0 if settings.instant_text else 50.0
	Style3D.set_effects(yard.art, settings.effects)
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))


func play() -> void:
	playing = true
	layer.hide()
	menu.process_mode = Node.PROCESS_MODE_DISABLED
	yard.game.retry()
	yard.show_hud(true)


func _process(delta: float) -> void:
	if not playing and not settings.reduced_motion:
		yard.rig.yaw = -0.35 + 0.12 * sin(Time.get_ticks_msec() * 0.00025)
	var pressed_menu := Input.is_action_just_pressed("ui_cancel") and playing and yard.game.state != RunGame.State.PLAYING
	if pressed_menu:   # Escape after a finished run goes back to the title
		playing = false
		menu.process_mode = Node.PROCESS_MODE_INHERIT
		layer.show()
		_build()
		yard.game.retry()
		yard.show_hud(false)
		yard.player.controls_enabled = false
		yard.game.talking = true
