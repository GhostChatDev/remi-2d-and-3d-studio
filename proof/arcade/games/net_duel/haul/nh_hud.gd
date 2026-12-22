class_name NhHud
extends Control
## Clock, state of the coil, what the hands can do, who calls, and the menu of the haul.

var game: NhGame
var _said: String = ""
var _said_t: int = 0
var _panel: PanelContainer
var _ended: bool = false
var _t: int = 0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = NdUi.theme()


func _ready() -> void:
	say("BRING THE COIL TO THE LAST MAST", 260)
	_grab_mouse(true)


func say(text: String, steps: int = 150) -> void:
	_said = text
	_said_t = steps


func _grab_mouse(on: bool) -> void:
	TchPad.use("haul" if on else "off")
	if DisplayServer.get_name() != "headless" and not TchPad.on():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _draw() -> void:
	_t += 1
	_said_t = maxi(_said_t - 1, 0)
	var left: int = maxi(NhGame.CLOCK - game.clock, 0)
	var middle: float = size.x / 2.0
	draw_colored_polygon([Vector2(middle - 190, 14), Vector2(middle + 190, 14), Vector2(middle + 172, 72), Vector2(middle - 172, 72)], Color(0.04, 0.05, 0.12, 0.82))
	@warning_ignore("integer_division")
	NdUi.write(self, Vector2(middle - 152, 40), "STORM IN  %d:%02d" % [left / 3600, left / 60 % 60], 20, NdUi.INK if left > 1800 else NdUi.RED)
	NdUi.write(self, Vector2(middle + 152, 40), "COIL %d %%" % game.care, 20, NdUi.MINT if game.care > 50 else (NdUi.GOLD if game.care > 25 else NdUi.RED), 2)
	draw_rect(Rect2(middle - 152, 51, 304, 9), Color("#2a3050"))
	draw_rect(Rect2(middle - 152, 51, 304 * game.care / 100.0, 9), NdUi.MINT if game.care > 50 else (NdUi.GOLD if game.care > 25 else NdUi.RED))
	_draw_people()
	_draw_way()
	_draw_hands()
	if NhPlace.gust(game.clock) == 1 and _t % 20 < 13 and game.bolt_clock < 0:
		NdUi.write(self, Vector2(middle, 118), "WIND ON THE BRIDGES", 26, NdUi.RED, 1)
	if game.bolt_clock >= 0 and game.phase == NhGame.Phase.WORK:
		var in_ring: bool = NhGame._flat(game.coil.global_position, game.bolt_at) < NhPlace.RING_M
		NdUi.write(self, Vector2(middle, 118), "LIGHTNING - %s" % ("GET THE COIL OUT OF THE RING" if in_ring else "KEEP THE COIL OUT OF THE RING"), 26, NdUi.RED if in_ring else NdUi.GOLD, 1)
	if _said_t > 0:
		var y: float = size.y * 0.26
		draw_rect(Rect2(0, y - 40, size.x, 56), Color(0.04, 0.04, 0.10, 0.55 * minf(_said_t / 30.0, 1.0)))
		NdUi.write(self, Vector2(middle, y), _said, 34, Color(NdUi.INK, minf(_said_t / 30.0, 1.0)), 1, NdUi.wide())


func _draw_people() -> void:
	var y: float = 40
	for w in game.people():
		var color := NhWalker.COLORS[w.place_no % 4]
		draw_circle(Vector2(40, y - 6), 8, color)
		NdUi.write(self, Vector2(58, y), w.title.to_upper() + ("  *" if w.hold >= 0 else "") + ("  )))" if w.speaker.level > 0.02 or w.mine and game.talk.voice.level > NetVoice.QUIET else ""), 18, color.lightened(0.3))
		y += 28


## The way as a line at the right: where the coil is, and the checkpoints.
func _draw_way() -> void:
	var all: float = NhBot.along(NhPlace.WAY[-1])
	var x: float = size.x - 48
	var low: float = size.y - 90
	var high: float = 110
	draw_line(Vector2(x, low), Vector2(x, high), Color(0.04, 0.05, 0.12, 0.8), 9.0)
	var part: float = NhBot.along(game.coil.global_position) / all
	draw_line(Vector2(x, low), Vector2(x, lerpf(low, high, part)), NdUi.MINT, 4.0)
	for i in NhPlace.CHECKPOINTS.size():
		var y: float = lerpf(low, high, NhBot.along(NhPlace.CHECKPOINTS[i]) / all)
		draw_circle(Vector2(x, y), 8, Color(0.04, 0.05, 0.12, 0.9))
		draw_circle(Vector2(x, y), 5, NdUi.GOLD if i <= game.mark else Color("#59628a"))
	draw_circle(Vector2(x, high), 10, NdUi.MINT if game.phase == NhGame.Phase.WON else Color("#59628a"))
	draw_rect(Rect2(x - 9, lerpf(low, high, part) - 6, 18, 12), Color("#ffb36b"))


func _draw_hands() -> void:
	var own := game.me()
	if own == null:
		NdUi.write(self, size / 2.0, "Calling the host ..." if game.trouble == "" else "", 26, NdUi.INK, 1)
		return
	var text: String = ""
	if own.hold >= 0:
		var others := game.people().filter(func(w: NhWalker) -> bool: return w != own and w.hold >= 0).size()
		text = "E  LET GO" + ("" if others > 0 else "      too heavy for one: you can only drag it")
	elif own.nearest_handle(game._taken(own)) >= 0:
		text = "E  TAKE THE HANDLE"
	if text != "" and game.phase == NhGame.Phase.WORK:
		var wide: float = NdUi.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(size.x / 2.0 - wide / 2.0 - 18, size.y - 96, wide + 36, 40), Color(0.04, 0.05, 0.12, 0.8))
		NdUi.write(self, Vector2(size.x / 2.0, size.y - 68), text, 22, NdUi.GOLD, 1)
	for h in 4:                      # free handles shine through everything when the hands are free
		if own.hold < 0 and not game._taken(own).has(h) and not game.view.camera.is_position_behind(game.coil.handle(h)):
			var at := game.view.camera.unproject_position(game.coil.handle(h))
			draw_circle(at, 7 + 2 * sin(_t * 0.12), Color(NdUi.GOLD, 0.35))
			draw_circle(at, 3.5, NdUi.GOLD)
	for c: Array in game.talk.calls:
		var w := game.walkers.get_node_or_null(NodePath(c[0])) as NhWalker
		if w != null and not game.view.camera.is_position_behind(w.global_position):
			var at := game.view.camera.unproject_position(w.global_position + Vector3(0, 2.5, 0)).clamp(Vector2(60, 110), size - Vector2(60, 120))
			NdUi.write(self, at, "HERE!", 26, NhWalker.COLORS[w.place_no % 4], 1)


# --- menu ---------------------------------------------------------------------------------------------------------------

func toggle_menu() -> void:
	if _ended:
		return
	if _panel != null:
		_shut()
		return
	_open("PAUSE" if game.peer == null else "MENU", "The work goes on for the others." if game.peer != null else "")
	_add("GO ON", _shut)
	for row: Array in [["music", "MUSIC"], ["sfx", "SOUND"]]:
		_panel.get_child(0).add_child(NdUi.choice(func() -> String: return "%s   <  %d %%  >" % [row[1], roundi((NdSave as Script).get(row[0]) * 100)], func(way: int) -> void:
			(NdSave as Script).set(row[0], snappedf(clampf((NdSave as Script).get(row[0]) + way * 0.1, 0.0, 1.0), 0.1))
			NdSave.apply()
			NdSave.write()))
	_panel.get_child(0).add_child(NdUi.choice(func() -> String: return "LESS MOTION   <  %s  >" % ("on" if NdSave.calm else "off"), func(_way: int) -> void:
		NdSave.calm = not NdSave.calm
		NdSave.write()))
	if game.hosting and game.people().size() < NhGame.MOST:
		_add("CALL A HELPER", func() -> void:
			game.add_helper()
			_shut())
	if game.peer != null:
		_panel.get_child(0).add_child(NdUi.choice(func() -> String: return "VOICE   <  %s  >" % ("always open" if NdSave.talk_open else "hold V"), func(_way: int) -> void:
			NdSave.talk_open = not NdSave.talk_open
			NdSave.write()))
		if game.talk.voice.trouble != "":
			_words(game.talk.voice.trouble, NdUi.SOFT)
		if game.hosting:
			_words("Others join at  %s" % "   ".join(NetEnet.my_addresses()), NdUi.MINT)
	_add("LEAVE", game.leave)
	_words("Move W A S D     look with the mouse or arrows     run SHIFT\nE take or let go     Q call     V talk\nPad: A take   X call   RB talk   LB run   right stick look", NdUi.SOFT)
	_focus()
	game.menu_open = true
	if game.peer == null:
		get_tree().paused = true


func _shut() -> void:
	if _panel != null:
		_panel.queue_free()
	_panel = null
	game.menu_open = false
	get_tree().paused = false
	_grab_mouse(true)


func _open(big: String, small: String) -> void:
	if _panel != null:
		_panel.queue_free()
	process_mode = PROCESS_MODE_ALWAYS
	_grab_mouse(false)
	_panel = PanelContainer.new()
	var box := NdUi.flat(NdUi.DEEP, NdUi.GOLD, 4, 28)
	box.skew = Vector2.ZERO
	_panel.add_theme_stylebox_override("panel", box)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	_panel.add_child(inner)
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	_panel.grow_horizontal = GROW_DIRECTION_BOTH
	_panel.grow_vertical = GROW_DIRECTION_BOTH
	inner.add_child(NdUi.label(big, 44, NdUi.INK, true))
	if small != "":
		inner.add_child(NdUi.label(small, 20, NdUi.GOLD))


func _add(words: String, what: Callable) -> void:
	_panel.get_child(0).add_child(NdUi.button(words, what))


func _words(text: String, color: Color) -> void:
	_panel.get_child(0).add_child(NdUi.label(text, 16, color))


func _focus() -> void:
	for c in _panel.get_child(0).get_children():
		if c is Button:
			(c as Button).grab_focus()
			return


func end(big: String, small: String) -> void:
	_ended = true
	game.menu_open = true
	_open(big, small)
	if game.trouble == "":
		if game.hosting:
			_add("AGAIN", game.again)
		else:
			_words("The host can start again.", NdUi.SOFT)
	_add("LEAVE", game.leave)
	_panel.anchor_left = 0.0         # beside the coil in its place, not over it
	_panel.anchor_right = 0.0
	_panel.grow_horizontal = GROW_DIRECTION_END
	_panel.offset_left = 56
	_panel.offset_right = 56
	_focus()


func close_end() -> void:
	_ended = false
	_shut()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused and event.is_action_pressed("nd_pause"):   # the game itself sleeps
		get_viewport().set_input_as_handled()
		_shut()
	elif _ended and event.is_action_pressed("nd_pause"):
		get_viewport().set_input_as_handled()
		game.leave()
