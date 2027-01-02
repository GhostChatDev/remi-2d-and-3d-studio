extends Node
## Speaks with the 3D page of Remi Game Studio (web/remi/page/three.js). Only there: the start itself knows nothing of it. It is an autoload, so what was chosen is there before the land is built.
##   the page says    {"do": "wear", "game": {...}}  (game.look "arcade": big pixels and a dark line; "dream": the start's own air.gd)   {"do": "play"}   {"do": "studio"}   {"do": "move", "clip": "run"}   {"do": "turn", "by": 12.0}   {"do": "loud", "on": true}
##   the game says    {"e": "ready"}   {"e": "mode", "mode": "won", "coins": 7}   {"e": "worn"}   {"e": "level", "level": 1}

const WHO: Dictionary = {"mira": "res://art/hero.glb", "wanderer": "res://remi/people/wanderer.glb", "bram": "res://remi/people/bram.glb", "ysa": "res://remi/people/ysa.glb"}
const PARTS: Array[String] = ["hair", "coat", "legs", "boots", "scarf", "iris"]
const MOVES: Array[String] = ["idle", "run", "jump", "dash", "sword_1", "sword_2", "sword_3", "lift_light"]

## What a weak phone leaves out, step by step: share of the screen's points in 3D, and the shadows.
const LEVELS: Array[Dictionary] = [{"scale": 1.0, "shadow": true}, {"scale": 0.75, "shadow": true}, {"scale": 0.6, "shadow": false}]
const FEWEST: float = 40.0               # pictures a second: below that it goes one step down
const LOOK: float = 2.0                  # seconds for one verdict

## The arcade look, over the whole picture and under the buttons of the game: LINES dots from top to bottom, and a dark line
## where a bright thing meets a darker one. The colours stay as they are: in fewer tones the sky and the lamplight at night broke into stripes.
const LINES: float = 240.0
const ARCADE: String = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float lines = 240.0;
float luma(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }
void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	float px = max(2.0, floor(size.y / lines + 0.5));
	vec2 cell = (floor(SCREEN_UV * size / px) + 0.5) * px / size;
	vec2 step = vec2(px) / size;
	vec3 c = textureLod(screen, cell, 0.0).rgb;
	float over = 0.0;
	over = max(over, luma(textureLod(screen, cell + vec2(step.x, 0.0), 0.0).rgb) - luma(c));
	over = max(over, luma(textureLod(screen, cell - vec2(step.x, 0.0), 0.0).rgb) - luma(c));
	over = max(over, luma(textureLod(screen, cell + vec2(0.0, step.y), 0.0).rgb) - luma(c));
	over = max(over, luma(textureLod(screen, cell - vec2(0.0, step.y), 0.0).rgb) - luma(c));
	if (over > 0.22) c = mix(c, vec3(0.07, 0.03, 0.10), 0.9);
	COLOR = vec4(c, 1.0);
}"""

var _page: JavaScriptObject = null
var _ear: JavaScriptObject = null
var _main: GameMain = null
var _shown: String = "idle"
var _turning: float = 0.35               # radians a second that he turns by himself, until somebody turns him
var _worn: Dictionary = {}
var level: int = 0                       # which of LEVELS is painted: it only ever goes down, or the picture would flicker between two
var _slow: float = 0.0                   # seconds looked at since the last verdict, and pictures in them
var _pictures: int = 0
var _first: Dictionary = {}
var arcade: CanvasLayer = null           # the arcade look, when it is chosen


func _init() -> void:
	_first = {"hero": GameData.HERO.duplicate(), "foe": GameData.FOE.duplicate()}


func _ready() -> void:
	process_physics_priority = 5
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("RemiThree")
	if _page != null:
		_ear = JavaScriptBridge.create_callback(func(words: Array) -> void: hear(str(words[0]) if not words.is_empty() else ""))
		_page.tell = _ear
		wear(JSON.parse_string(str(_page.start)))
	_begin.call_deferred()


func _begin() -> void:
	while get_tree().current_scene == null:
		await get_tree().process_frame
	_main = get_tree().current_scene as GameMain
	_main.changed.connect(func(mode: String) -> void: say({"e": "mode", "mode": mode, "coins": GameMain.hero.coins}))
	_main.show_him()
	look(_worn.get("arcade", false))
	await get_tree().process_frame
	await get_tree().process_frame
	say({"e": "ready"})


func say(what: Dictionary) -> void:
	if _page != null:
		_page.heard(JSON.stringify(what))


func hear(line: String) -> void:
	var w: Variant = JSON.parse_string(line)
	if not w is Dictionary:
		return
	match w.get("do", ""):
		"wear":
			var before := _worn.duplicate(true)
			wear(w.get("game"))
			if _main == null:
				return
			if before.get("who") != _worn.who or before.get("isle") != _worn.isle or before.get("sky") != _worn.sky or before.get("dream") != _worn.dream:
				_main.show_him()
				_shade()
			elif before.get("paint") != _worn.paint:
				GameToon.dress(GameMain.hero.model, true, GameData.PAINT)
			look(_worn.arcade)
			say({"e": "worn"})
		"play":
			if _main != null:
				GameCamera.yaw = 0.0
				_main.build()
				_shade()
				_main.start()
		"studio":
			if _main != null:
				_main.show_him()
				_shade()
		"move":
			if w.get("clip") in MOVES:
				_shown = w.clip
				if _main != null and GameMain.showing():
					GameMain.hero.show_move(_shown, 0.08, 1.0, true)
		"turn":
			_turning = 0.0
			GameCamera.yaw -= deg_to_rad(clampf(float(w.get("by", 0.0)), -90.0, 90.0))
		"loud":
			SndBox.set_volume("Master", 1.0 if w.get("on", true) else 0.0)


## Whatever comes from outside is looked at piece by piece: a link may hold anything.
func wear(from: Variant) -> void:
	var g: Dictionary = from if from is Dictionary else {}
	var look: Dictionary = g.get("hero") if g.get("hero") is Dictionary else {}
	var feel: Dictionary = g.get("feel") if g.get("feel") is Dictionary else {}
	var who: String = look.who if look.get("who") is String and WHO.has(look.who) else "mira"
	var isle: String = g.isle if g.get("isle") is String and GameData.ISLES.has(g.isle) else "isles"
	var sky: String = g.sky if g.get("sky") is String and GameData.SKIES.has(g.sky) else "day"
	var paint := {}
	for part in PARTS:
		if look.get(part) is String and Color.html_is_valid(look[part]):
			var c := Color.html(look[part])
			paint[part] = c
			if part == "iris":
				paint.iris_dark = c.darkened(0.45)
				paint.iris_light = c.lightened(0.35)
	_worn = {"who": who, "isle": isle, "sky": sky, "paint": paint, "arcade": g.get("look") is String and g.look == "arcade", "dream": g.get("look") is String and g.look == "dream"}
	GameData.AIR = _worn.dream
	GameData.BODY = WHO[who]
	GameData.PAINT = paint
	GameData.ISLE = isle
	GameData.LAND = GameData.ISLES[isle].land
	GameData.THINGS = GameData.ISLES[isle].things
	GameData.SKY = sky
	var dial := func(name: String) -> float: return clampf(float(feel[name]), 0.0, 100.0) / 50.0 - 1.0 if feel.get(name) is float or feel.get(name) is int else 0.0      # -1 .. 1, 0 as tested
	GameData.HERO.speed = _first.hero.speed * pow(1.35, dial.call("speed"))
	GameData.HERO.jump = _first.hero.jump + (0.95 if dial.call("jump") > 0.0 else 0.30) * dial.call("jump")
	GameData.FOE.hp = roundi(_first.foe.hp * pow(2.0, dial.call("foes")))
	GameData.FOE.warn = _first.foe.warn * pow(1.6, -dial.call("foes"))
	GameData.FOE.speed = _first.foe.speed * pow(1.3, dial.call("foes"))


func _process(delta: float) -> void:
	watch(delta)


func look(on: bool) -> void:
	if on == (arcade != null):
		return
	if not on:
		arcade.queue_free()
		arcade = null
		return
	arcade = CanvasLayer.new()
	arcade.layer = 0                     # over the 3D picture, under the game's own words and buttons
	var glass := ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = ARCADE
	paint.set_shader_parameter("lines", LINES)
	glass.material = paint
	arcade.add_child(glass)
	add_child(arcade)


## One picture took so long. A single long one (another land is built, somebody looked at another page) says nothing about the phone.
func watch(delta: float) -> void:
	if _main == null or level >= LEVELS.size() - 1 or delta > 0.4:
		return
	_slow += delta
	_pictures += 1
	if _slow < LOOK:
		return
	if _pictures / _slow < FEWEST:
		paint_with(level + 1)
	_slow = 0.0
	_pictures = 0


func paint_with(to: int) -> void:
	level = clampi(to, 0, LEVELS.size() - 1)
	get_viewport().scaling_3d_scale = LEVELS[level].scale
	GameAir.strong = LEVELS.size() - 1 - level
	_shade()
	say({"e": "level", "level": level})


func _shade() -> void:                  # the light is made anew with every land
	for sun: DirectionalLight3D in _main.find_children("*", "DirectionalLight3D", true, false):
		sun.shadow_enabled = LEVELS[level].shadow


func _physics_process(delta: float) -> void:
	if _main == null or not GameMain.showing():
		return
	GameCamera.yaw += _turning * delta
	var hero := GameMain.hero
	hero.velocity.x = 0.0
	hero.velocity.z = 0.0
	hero.show_move(_shown, 0.12)
	if not hero.moves.is_playing():
		_shown = "idle" if _shown in ["jump", "lift_light"] else _shown
		hero.show_move(_shown, 0.10, 1.0, true)
