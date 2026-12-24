class_name FrontCard
extends Button
## One game on the front page: its picture with round corners, its name, and a mark on the one played last.

const SHADER: String = "shader_type canvas_item;
uniform vec2 size = vec2(200.0, 112.0); uniform float lit = 0.0; uniform vec4 edge : source_color = vec4(1.0);
void fragment() {
	vec2 q = abs(UV * size - size * 0.5) - size * 0.5 + 12.0;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 12.0;
	vec3 c = texture(TEXTURE, UV).rgb * mix(0.62, 1.05, lit);
	c = mix(c, edge.rgb, lit * smoothstep(-4.5, -3.0, d));
	COLOR = vec4(c, 1.0 - smoothstep(-1.0, 0.0, d));
}"
const NAME_TALL: float = 32.0

static var _shader: Shader

var game: Dictionary = {}
var chosen: bool = false
var last: bool = false
var _lit: float = 0.0
var _picture: TextureRect
var _name: Label
var _mark: PanelContainer


static func picture(folder: String) -> Texture2D:
	var path := "res://front/%s.jpg" % folder
	return load(path) if ResourceLoader.exists(path) else load("res://front/icon.png")


func _init(p_game: Dictionary = {}) -> void:
	game = p_game
	mouse_filter = Control.MOUSE_FILTER_PASS          # a finger that starts here may scroll the row
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_picture = TextureRect.new()
	_picture.texture = picture(game.get("folder", ""))
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("edge", FrontUi.LIGHT)
	_picture.material = m
	add_child(_picture)
	_name = FrontUi.label(game.get("title", ""), 18, FrontUi.SOFT, 0.5)
	_name.clip_text = true
	add_child(_name)
	_mark = PanelContainer.new()
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.add_theme_stylebox_override("panel", FrontUi.box(FrontUi.LIGHT, Color.TRANSPARENT, 0, 9, 8))
	_mark.add_child(FrontUi.label("LAST PLAYED", 13, FrontUi.BACK, 0.7))
	_mark.position = Vector2(10, 10)
	add_child(_mark)


func fit(wide: float) -> void:
	custom_minimum_size = Vector2(wide, wide * 9.0 / 16.0 + NAME_TALL)
	_picture.size = Vector2(wide, wide * 9.0 / 16.0)
	_picture.pivot_offset = _picture.size * 0.5
	_name.position = Vector2(4, _picture.size.y + 4)
	_name.size = Vector2(wide - 8, NAME_TALL - 4)
	(_picture.material as ShaderMaterial).set_shader_parameter("size", _picture.size)


func _process(delta: float) -> void:
	_mark.visible = last
	var want := 1.0 if chosen else (0.45 if is_hovered() else 0.0)
	if is_equal_approx(_lit, want):
		return
	_lit = move_toward(_lit, want, delta * 6.0)
	(_picture.material as ShaderMaterial).set_shader_parameter("lit", _lit)
	_name.add_theme_color_override("font_color", FrontUi.SOFT.lerp(FrontUi.INK, _lit))
	_picture.scale = Vector2.ONE * (0.96 + 0.04 * _lit)
