class_name MapLayer
extends Node
## What lies over the picture of the game: the pencil and the jobs, slips of paper that speak, one last line, and the curtain between two rooms.
##   layer = MapLayer.over(screens, tale); add_child(layer)
##   layer.behind(build)          it goes dark, this happens; who builds calls opens(), and the light comes back
##   layer.dims(0.3)              a quiet scene makes it darker than the hour does

const SHEETS: Dictionary = {"odo_hole": "res://game/ui/map_hole.webp"}      # what somebody holds out during a talk
const FADE: int = 16                     # steps the picture needs to go dark, and to come back

var hud: MapHud
var whisper: MapWhisper
var arrow: MapArrow
var screens: TalScreens
var quick: bool = false                  # tests: no fading
var _curtain: ColorRect
var _dims: int = 0                       # above 0: it goes dark, below 0: it comes back
var _then: Callable = Callable()
var _line: Label
var _large: bool = false                 # the one line stands there: no slip beside it
var _sheet: TextureRect
var _held: float = 0.0                   # how far the sheet has come out, 0 to 1


static func over(s: TalScreens, tale: TalGame) -> MapLayer:
	var m := MapLayer.new()
	m.screens = s
	m.process_mode = Node.PROCESS_MODE_ALWAYS          # the light comes back also when a screen is opened very fast
	var low := CanvasLayer.new()
	low.layer = 30
	low.process_mode = Node.PROCESS_MODE_PAUSABLE
	m.add_child(low)
	m.hud = MapHud.new()
	m.whisper = MapWhisper.new()
	m.arrow = MapArrow.new()
	for c: Control in [m.arrow, m.hud, m.whisper]:
		c.set("screens", s)
		c.set("tale", tale)
		low.add_child(c)
	m._line = Label.new()
	m._line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	m._line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m._line.modulate.a = 0.0
	low.add_child(m._line)
	m._sheet = TextureRect.new()
	m._sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m._sheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	m._sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._sheet.visible = false
	low.add_child(m._sheet)
	var top := CanvasLayer.new()
	top.layer = 60
	m.add_child(top)
	m._curtain = ColorRect.new()
	m._curtain.color = Color(0.075, 0.055, 0.075, 0.0)
	m._curtain.visible = false
	m._curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	m._curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(m._curtain)
	return m


## It goes dark, this happens, the light comes back.
func behind(does: Callable) -> void:
	if quick:
		does.call_deferred()
		return
	_then = does
	_dims = 1


func opens() -> void:
	_dims = -FADE if not quick else 0
	_curtain.color.a = 1.0 if not quick else 0.0
	_curtain.visible = _curtain.color.a > 0.0


func dims(much: float) -> void:
	if _dims == 0:
		_curtain.color.a = much
		_curtain.visible = much > 0.0


func is_closing() -> bool:
	return _dims > 0


func is_moving() -> bool:
	return _dims != 0


## The one line at the end, on the ground under the picture.
func line(words: String) -> void:
	_line.text = words
	_large = true
	whisper.waits = true
	_line.add_theme_font_override("font", screens.look.theme.default_font)
	_line.add_theme_font_size_override("font_size", screens.look.px(1.7))
	_line.add_theme_color_override("font_color", Color("#fff0cc"))
	_line.add_theme_color_override("font_outline_color", Color("#241a26"))
	_line.add_theme_constant_override("outline_size", screens.look.px(0.4))
	_line.offset_top = -screens.look.size * 3.6
	_line.offset_bottom = -screens.look.size * 1.2
	var fade := create_tween()
	fade.tween_property(_line, "modulate:a", 1.0, 1.2)
	fade.tween_interval(4.0)
	fade.tween_property(_line, "modulate:a", 0.0, 1.2)
	fade.tween_callback(func() -> void: _large = false)


## Odo's map with the hole in it: it is seen as long as they talk about it, at the right, where nobody stands.
func _holds() -> void:
	var box := screens.top as TalTalkBox
	var word: String = SHEETS.get(box.talk.id, "") if box != null else ""
	if word != "" and not _sheet.visible:
		_sheet.texture = load(word)
	_held = move_toward(_held, 1.0 if word != "" else 0.0, 1.0 / 26.0)
	_sheet.visible = _held > 0.0
	if not _sheet.visible:
		_sheet.texture = null
		return
	var view := screens.look.view
	var u := 1.0 - pow(1.0 - _held, 3.0)
	_sheet.size = Vector2(view.x * 0.37, view.x * 0.37 * 5.0 / 9.0)
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.position = Vector2(view.x * 0.605, view.y * (0.62 - 0.27 * u))
	_sheet.rotation = 0.05 - 0.09 * u
	_sheet.modulate.a = u


func _physics_process(_delta: float) -> void:
	_holds()
	whisper.waits = _large
	screens.remark.set_physics_process(not _large)
	if _dims > 0:
		_dims += 1
		_curtain.color.a = smoothstep(0.0, 1.0, float(_dims) / FADE)
		if _dims > FADE + 1:
			_dims = 0
			var does := _then
			_then = Callable()
			does.call()
	elif _dims < 0:
		_dims += 1
		_curtain.color.a = smoothstep(0.0, 1.0, float(-_dims) / FADE)
	_curtain.visible = _curtain.color.a > 0.0
