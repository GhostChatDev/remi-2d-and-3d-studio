extends Node
## The living street as a game: give this script to the first node of your main scene (street/game.tscn is that scene). Works in a web build too.
## scene: "day", "night" or "pier". F1 shows how it runs. SETTING=light|middle|high chooses, else the machine is guessed and watched.
@export_enum("day", "night", "pier") var scene: String = "day"
var world: Node3D
var words := Label.new()


func _ready() -> void:
	world = (load("res://life/street/%s.gd" % scene) as Script).new()
	add_child(world)
	if not "life" in world:                                  # no budget there that sees to it
		get_viewport().msaa_3d = Viewport.MSAA_4X
	if ResourceLoader.exists("res://fine.gdshader"):         # the last hand on the picture, as a sheet of glass before it
		_glass()
	words.position = Vector2(16, 12)
	words.visible = false
	var top := CanvasLayer.new()
	top.layer = 5
	top.add_child(words)
	add_child(top)


func _glass() -> void:
	var l := CanvasLayer.new()
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = (load("res://fine.gdshader") as Shader).code.replace("uniform float sharp", "uniform sampler2D seen : hint_screen_texture, filter_linear;\nuniform float sharp").replace("TEXTURE_PIXEL_SIZE", "SCREEN_PIXEL_SIZE").replace("texture(TEXTURE, UV", "texture(seen, SCREEN_UV")
	var m := ShaderMaterial.new()
	m.shader = s
	r.material = m
	l.add_child(copy)
	l.add_child(r)
	add_child(l)


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F1:
		words.visible = not words.visible


func _process(_dt: float) -> void:
	if words.visible and "life" in world:
		var b: Node = world.life.budget
		words.text = "%d pictures a second, %.1f ms, %s, step %d\ncars %d, people %d" % [Engine.get_frames_per_second(), b.second_ms, b.setting, b.step, world.life.traffic.here(), world.life.walkers.walkers.size()]
