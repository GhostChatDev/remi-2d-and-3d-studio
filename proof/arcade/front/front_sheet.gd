class_name FrontSheet
extends Control
## A sheet over the front page: the keys of a game before you play it the first time, or what this place is.

signal closed
signal go

var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _first: Button


func _init(head: String, small: String) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.06, 0.78)
	dark.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dark)
	_panel = PanelContainer.new()
	var s := FrontUi.box(Color("#1b142b"), Color(FrontUi.LIGHT, 0.55), 2, 36, 22)
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	_panel.add_theme_stylebox_override("panel", s)
	add_child(_panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 10)
	_panel.add_child(all)
	all.add_child(FrontUi.label(small.to_upper(), 16, FrontUi.LIGHT, 0.5, 2))
	all.add_child(FrontUi.label(head, 38, FrontUi.INK, 1.0))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_scroll.add_child(_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.name = "Row"
	all.add_child(row)


## The keys of one game. `start`: the button says that the game begins now.
static func keys(game: Dictionary, start: bool) -> FrontSheet:
	var s := FrontSheet.new(game.title, "Before the first time" if start else "Keys")
	var table := GridContainer.new()
	var thumbs := TchPad.fingers and game.has("touch")
	table.columns = 2 if thumbs else 3
	table.size_flags_horizontal = SIZE_EXPAND_FILL
	table.add_theme_constant_override("h_separation", 22)
	table.add_theme_constant_override("v_separation", 7)
	var rows: Array = [["", "ON THE PICTURE"]] + thumb_rows(game) if thumbs else [["", "KEYBOARD", "CONTROLLER"]] + game.get("keys", [])
	for row: Array in rows:
		for i in table.columns:
			var top: bool = row == rows[0]
			var l := FrontUi.label(row[i], 15 if top else 19, FrontUi.SOFT if top or i == 0 else FrontUi.INK, 0.4 if i > 0 else 0.0)
			l.size_flags_horizontal = SIZE_EXPAND_FILL
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			table.add_child(l)
	s._body.add_child(table)
	s.words("The buttons appear with the first touch. A thumb may slide from one to the next." if thumbs else "On a touch screen buttons appear on the picture.", FrontUi.SOFT)
	s.words(game.get("tip", ""), FrontUi.LIGHT)
	if start:
		s._add("PLAY", true, func() -> void: s.go.emit())
	s._add("BACK", not start, func() -> void: s.closed.emit())
	return s


## The keys of a game in the words that stand on its thumb buttons. What has no such button is left out.
static func thumb_rows(game: Dictionary) -> Array:
	const PLACES: Dictionary = {"Stick, cross": "Left thumb", "Left stick": "Left thumb", "Right stick": "Swipe over the picture", "Start": "The two bars, top right",
		"Left stick in": "L3", "Right stick in": "R3", "Cross up": "UP", "Back": "BACK"}
	var out: Array = []
	for row: Array in game.get("keys", []):
		var which: String = (row[0] as String).get_slice(":", 0).to_lower() if ":" in row[0] else "play"      # "Haul: run" is a key of the layout "haul"
		var layout: Dictionary = game.touch.get(which, game.touch.play)
		var found: Array[String] = []
		for pad: String in (row[2] as String).split("  ", false):
			var both: Array[String] = []                    # "Up + X" becomes "Up + BLADE"
			for part in pad.split(" + "):
				var id: String = PLACES.get(part, part)
				if not TchLayout.CODES.has(id):
					both.append(id)
				for b: Array in layout.get("buttons", []):
					if b[0] == id:
						both.append(b[1])
			if both.size() == pad.count(" + ") + 1:
				found.append(" + ".join(both))
		if not found.is_empty():
			out.append([row[0], "   ".join(found)])
	return out


static func about() -> FrontSheet:
	var s := FrontSheet.new("What is this?", "Studio Arcade")
	s.words("Eight small games and a training room, made to find out how close a small studio can come to the feel of great fighting and action games: how a hit stops time for a moment, how a jump forgives, how a line of 200 milliseconds can be hidden.")
	s.words("Everything you see and hear is made by code: bodies, stages, pixels, sounds and tunes. Names, people, moves and stories are our own. The games share one set of parts for fighting rules, bodies, hits, sound, touch and online play.")
	s.words("The games were tested by machines that play them and by looking at pictures. Whether they feel right in your hands only you can say.")
	s.words("Your progress stays on this machine. Nothing is sent anywhere, except to the players you connect to yourself.")
	s.words("Made with the Godot Engine", FrontUi.LIGHT)
	s.words(Engine.get_license_text(), FrontUi.SOFT, 14)
	s.words("Parts inside the engine", FrontUi.LIGHT)
	var parts := ""
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts:
			parts += "%s: (c) %s. %s\n" % [c.name, ", ".join(p.copyright), p.license]
	s.words(parts, FrontUi.SOFT, 13)
	var texts := Engine.get_license_info()
	for id: String in texts:
		s.words(id + "\n" + texts[id], FrontUi.SOFT, 12)
	s._add("BACK", true, func() -> void: s.closed.emit())
	return s


func words(text: String, color: Color = FrontUi.INK, px: int = 19) -> void:
	if text == "":
		return
	var l := FrontUi.label(text, px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	_body.add_child(l)


func _add(text: String, main: bool, what: Callable) -> void:
	var b := FrontUi.button(text, 64, 22, main)
	b.pressed.connect(what)
	_panel.find_child("Row", true, false).add_child(b)
	if _first == null:
		_first = b


func _ready() -> void:
	resized.connect(_lay)
	_lay()
	_first.grab_focus()


func _lay() -> void:
	var room := Vector2(minf(size.x - 48, 860), minf(size.y - 40, 680))
	_panel.size = room
	_panel.position = ((size - room) * 0.5).floor()


## Up and down turn the page, for keys and controller.
func _process(delta: float) -> void:
	_scroll.scroll_vertical += int(Input.get_axis("ui_up", "ui_down") * 900.0 * delta)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
