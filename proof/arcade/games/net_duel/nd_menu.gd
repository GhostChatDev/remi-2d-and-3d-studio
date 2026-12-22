class_name NdMenu
extends Control
## All pages: a column of buttons on the left, the running match behind it on the right.

var game: NdGame
var page: String = ""
var _box: VBoxContainer
var _side: VBoxContainer
var _said: Label
var _said_t: float = 0.0
var _shade: ColorRect
var _live: Array[Callable] = []      # words that change while the page is open


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = NdUi.theme()
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_shade = ColorRect.new()
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; uniform float all = 0.0; void fragment() { COLOR = vec4(0.045, 0.05, 0.13, max(all, 0.93 * (1.0 - smoothstep(0.22, 0.72, UV.x)))); }"
	_shade.material = m
	add_child(_shade)
	_box = VBoxContainer.new()
	_box.position = Vector2(64, 44)
	_box.add_theme_constant_override("separation", 7)
	add_child(_box)
	_side = VBoxContainer.new()
	_side.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	_side.grow_horizontal = GROW_DIRECTION_BEGIN
	_side.grow_vertical = GROW_DIRECTION_BOTH
	_side.offset_right = -64
	_side.add_theme_constant_override("separation", 6)
	add_child(_side)
	_said = NdUi.label("", 21, NdUi.GOLD, true)
	_said.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_said.position = Vector2(64, size.y - 46)
	add_child(_said)


func _process(delta: float) -> void:
	_said_t -= delta
	_said.visible = _said_t > 0.0


func say(text: String) -> void:
	_said.text = text
	_said_t = 5.0
	SndBox.play("warn")


func close() -> void:
	page = ""
	visible = false
	TchPad.use("play")


func open(name: String) -> void:
	page = name
	visible = true
	TchPad.use("off")                    # these buttons can be touched themselves
	_live.clear()
	for c: Node in _box.get_children() + _side.get_children():
		c.get_parent().remove_child(c)   # not free(): this may be called by one of these buttons
		c.queue_free()
	(_shade.material as ShaderMaterial).set_shader_parameter("all", 0.55 if name in ["pause", "result", "help"] else 0.0)
	call("_page_" + name)
	var stops: Array = _box.get_children().filter(func(c: Node) -> bool: return c is Button or c is LineEdit)
	if stops.is_empty():
		return
	stops[0].focus_neighbor_top = stops[0].get_path_to(stops[-1])     # the list is a ring
	stops[-1].focus_neighbor_bottom = stops[-1].get_path_to(stops[0])
	for c: Control in stops:
		if c is Button and not (c as Button).disabled:   # not a field: Escape would first end the writing
			c.grab_focus()
			break


func refresh() -> void:
	for what in _live:
		what.call()


## Escape: one page back, from the title out of the game.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("nd_pause")):
		return
	get_viewport().set_input_as_handled()
	match page:
		"title": game.leave_game()
		"pause": game.pause(false)
		"options": open("pause" if game.mode == NdGame.Mode.FIGHT else "title")
		"result", "ending", "lobby": game.to_title()
		_: open("title")


func _title(big: String, small: String, size_px: int = 46) -> void:
	_box.add_child(NdUi.label(big, size_px, NdUi.INK, true))
	var l := NdUi.label(small, 18, NdUi.GOLD)
	_box.add_child(l)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_box.add_child(gap)


func _button(text: Variant, what: Callable) -> Button:
	var b := NdUi.button(text, what)
	_box.add_child(b)
	return b


func _choice(text: Callable, change: Callable) -> Button:
	var b := NdUi.choice(text, change)
	_box.add_child(b)
	return b


func _text(text: String, color := NdUi.SOFT, size_px: int = 17) -> Label:
	var l := NdUi.label(text, size_px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 430
	_box.add_child(l)
	return l


func _back() -> void:
	_button("BACK", func() -> void: open("title"))


# --- pages ------------------------------------------------------------------------------------------------------------

func _page_title() -> void:
	_title("LONG LINE", "Two fighters, one wire, any distance.", 72)
	_button("THE LONG LINE   -   a tour of four stations", func() -> void: open("tour"))
	_button("PLAY ONLINE", func() -> void: open("online"))
	_button("TWO PLAYERS HERE", func() -> void: open("here"))
	_button("HAUL   -   two to four carry one thing", func() -> void: open("haul"))
	_button("TRY A LINE", func() -> void: open("free"))
	_button("WATCH THE LAST MATCH", game.watch_last)
	_button("HOW TO PLAY", func() -> void: open("help"))
	_button("OPTIONS", func() -> void: open("options"))
	_button("LEAVE", game.leave_game)
	if NdSave.tour_steps > 0:
		_text("Best tour: %s, %d lost" % [NdSave.clock(NdSave.tour_steps), NdSave.tour_lost], NdUi.MINT)


func _rules_choice() -> void:
	_choice(func() -> String: return "RULES   <  %s  >" % ("3D: side steps, strings, walls" if game.rules == "arena_3d" else "2D: motions, jumps, supers"), func(_way: int) -> void:
		game.rules = "classic_2d" if game.rules == "arena_3d" else "arena_3d"
		open.call_deferred(page))


func _place_choice() -> void:
	_choice(func() -> String: return "WHERE   <  %s  >" % NdScene.NAMES[game.place], func(way: int) -> void:
		game.place = posmod(game.place + way, NdScene.NAMES.size()))


func _fighter_choice(player: int, words: String) -> void:
	_choice(func() -> String: return "%s   <  %s  >" % [words, game.fighter_name(player)], func(way: int) -> void:
		game.picks[player] = posmod(game.picks[player] + way, 2)
		refresh())


func _page_tour() -> void:
	_title("THE LONG LINE", "Win at four stations, each one farther away.")
	_button("START", game.start_tour)
	_rules_choice()
	_fighter_choice(0, "YOU")
	var who := _text("", NdUi.INK)
	_live.append(func() -> void: who.text = "%s: %s" % [game.fighter_name(0).capitalize(), FightData.load_id(game.fighters()[game.picks[0] % 2]).line])
	_back()
	for n in NdRival.STATIONS.size():
		var s := NdRival.STATIONS[n]
		var row := NdUi.label("%s   %d ms   %d %% lost" % [s.name, s.ping, s.loss * 100], 19, NdUi.INK, true)
		_side.add_child(row)
		_side.add_child(NdUi.label("%s: %s." % [s.who.capitalize(), NdRival.fighter(n, game.rules).more.style], 17, NdUi.GOLD))
	_side_panel()
	_text("The farther away, the later you see what the other one does, and the more often the match has to go back.")
	refresh()


## Puts the words at the right on a dark panel, so that they can be read over the match.
func _side_panel() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", NdUi.flat(NdUi.DEEP, NdUi.GOLD, 4, 22))
	(p.get_theme_stylebox("panel") as StyleBoxFlat).skew = Vector2.ZERO
	var inner := VBoxContainer.new()
	for c in _side.get_children():
		c.reparent(inner, false)
	p.add_child(inner)
	_side.add_child(p)


func _page_free() -> void:
	_title("TRY A LINE", "Set it as bad as you like and feel what rollback hides.")
	_button("START", game.start_free)
	var f := game.free_line
	for row: Array in [["ping", "PING", "ms, there and back", 20, 0, 300], ["jitter", "JITTER", "ms", 5, 0, 80], ["loss", "LOST", "% of all packets", 1, 0, 30], ["level", "FAR END", "of 5", 1, 1, 5]]:
		_choice(func() -> String: return "%s   <  %d  >   %s" % [row[1], f[row[0]], row[2]], func(way: int) -> void: f[row[0]] = clampi(f[row[0]] + way * int(row[3]), row[4], row[5]))
	_rules_choice()
	_fighter_choice(0, "YOU")
	_fighter_choice(1, "THEM")
	_place_choice()
	_back()


func _page_here() -> void:
	_title("TWO PLAYERS HERE", "One machine, two pairs of hands.")
	_button("START", game.start_here)
	_rules_choice()
	_fighter_choice(0, "LEFT")
	_fighter_choice(1, "RIGHT")
	_place_choice()
	_text("Left: W A S D and U I J K, or the first controller.\nRight: arrows and number pad 4 5 1 2, or the second controller.")
	_back()


## A web page may not open a direct line (UDP). Says so instead of offering buttons that cannot work.
func _in_browser() -> bool:
	if OS.has_feature("web"):
		_back()
		_text("A web page cannot open a direct line to another machine. For online play take the version for Windows, macOS or Linux. The tour, the haul with a helper and two players at one machine work here.", NdUi.INK)
	return OS.has_feature("web")


func _page_online() -> void:
	_title("PLAY ONLINE", "Direct from machine to machine.")
	if _in_browser():
		return
	_button("HOST A MATCH", game.host_online)
	var to := LineEdit.new()
	to.text = NdSave.address
	to.placeholder_text = "address, such as 192.168.1.20"
	to.custom_minimum_size = Vector2(400, 42)
	_button("JOIN THIS ADDRESS:", func() -> void: game.join_online(to.text))
	to.text_submitted.connect(game.join_online)
	_box.add_child(to)
	_name_row()
	_delay_choice()
	if OS.has_feature("pc"):
		_button("TEST: A SECOND WINDOW HERE", func() -> void: game.second_window())
	_back()
	_text("In one house this works at once. Across the internet the host must let UDP port %d in at the router, or both use a VPN." % NetEnet.PORT)


func _name_row() -> void:
	var name_edit := LineEdit.new()
	name_edit.text = NdSave.name
	name_edit.max_length = 16
	name_edit.placeholder_text = "your name"
	name_edit.custom_minimum_size = Vector2(400, 42)
	name_edit.text_changed.connect(func(text: String) -> void:
		NdSave.name = text.strip_edges() if text.strip_edges() != "" else "Player"
		NdSave.write())
	_box.add_child(name_edit)


func _delay_choice() -> void:
	_choice(func() -> String: return "INPUT DELAY   <  %s  >" % ("by ping" if NdSave.delay < 0 else "%d steps" % NdSave.delay), func(way: int) -> void:
		NdSave.delay = posmod(NdSave.delay + 1 + way, 6) - 1
		NdSave.write())


func _page_lobby() -> void:
	var l := game.lobby
	_title("HOSTING" if l.is_host else "JOINING", "Waiting for the other player..." if l.is_host else "Calling %s ..." % NdSave.address)
	var head := _box.get_child(1) as Label
	var ready := _button("READY", func() -> void: l.me.ready = not l.me.ready)
	var pick := _choice(func() -> String: return "YOU   <  %s  >" % FightData.load_id(l.fighter_of(l.me)).name.to_upper(), func(way: int) -> void:
		l.me.pick = posmod(l.me.pick + way, 2)
		l.me.ready = false)
	var rule: Button
	if l.is_host:
		rule = _choice(func() -> String: return "RULES   <  %s  >" % ("3D" if l.rules == "arena_3d" else "2D"), func(_way: int) -> void:
			l.rules = "classic_2d" if l.rules == "arena_3d" else "arena_3d"
			l.me.ready = false)
	else:
		_text("")
		rule = null
	_delay_choice()
	_button("LEAVE", game.to_title)
	var other := NdUi.label("", 24, NdUi.INK, true)
	var state := NdUi.label("", 18, NdUi.SOFT)
	_side.add_child(other)
	_side.add_child(state)
	_side_panel()
	if l.is_host:
		_text("Others in this house join at:   %s" % "   ".join(NetEnet.my_addresses()), NdUi.MINT)
	_live.append(func() -> void:
		(pick.get_meta("again") as Callable).call()
		if rule != null:
			(rule.get_meta("again") as Callable).call()
		var here: bool = not l.them.is_empty()
		var could: bool = not ready.disabled
		ready.disabled = not here or l.trouble != ""
		ready.text = "READY - waiting for the other one" if l.me.ready else "READY?"
		if here and l.trouble == "":
			head.text = "Connected.  Ping %d ms.  Rules: %s.  Score %d : %d" % [l.ping, "3D" if l.rules == "arena_3d" else "2D", game.score[0], game.score[1]]
			other.text = String(l.them.name).to_upper()
			state.text = "%s\n%s" % [FightData.load_id(l.fighter_of(l.them)).name, "READY" if l.them.ready else "is choosing"]
		else:
			other.text = "NOBODY YET" if l.trouble == "" else "NO LINE"
			state.text = l.trouble_text()
		if not could and not ready.disabled:   # the other one has just come: the next press is the one that counts
			ready.grab_focus())
	refresh()


func _page_pause() -> void:
	var online: bool = game.kind == NdGame.Kind.ONLINE
	_title("PAUSE" if not online else "MENU", "" if not online else "The match goes on: the other one is still there.")
	_button("GO ON", func() -> void: game.pause(false))
	_sound_choices()
	if game.rival != null:
		_button("SHOW THE FAR END  (T)", func() -> void:
			game.toggle_other()
			game.pause(false))
	_button("GIVE UP", game.to_title)
	_moves()


func _sound_choices() -> void:
	for row: Array in [["music", "MUSIC"], ["sfx", "SOUND"]]:
		_choice(func() -> String: return "%s   <  %d %%  >" % [row[1], roundi((NdSave as Script).get(row[0]) * 100)], func(way: int) -> void:
			(NdSave as Script).set(row[0], snappedf(clampf((NdSave as Script).get(row[0]) + way * 0.1, 0.0, 1.0), 0.1))
			NdSave.apply()
			NdSave.write())
	_choice(func() -> String: return "LESS MOTION   <  %s  >" % ("on" if NdSave.calm else "off"), func(_way: int) -> void:
		NdSave.calm = not NdSave.calm
		NdSave.write())
	_choice(func() -> String: return "LINE PANEL (N)   <  %s  >" % ("on" if NdSave.panel else "off"), func(_way: int) -> void:
		NdSave.panel = not NdSave.panel
		NdSave.write())


## The moves of the fighter on this machine, next to the pause menu.
func _moves() -> void:
	var f: FightBody = game.bout.sim.fighters[game.bout.who]
	_side.add_child(NdUi.label(f.data.name.to_upper(), 22, NdUi.GOLD, true))
	var shown: Array[String] = []        # the first with a command; the others follow on it in a string
	for m: Dictionary in f.data.table():
		if m.cmd != "" and shown.size() < 16 and not shown.has(m.cmd):
			_side.add_child(NdUi.label("%s     %s" % [m.cmd, m.name], 16))
			shown.append(m.cmd)
	_side.add_child(NdUi.label("6 forward   4 back   2 down   8 up,  L P  R P  L K  R K = U I J K", 14, NdUi.SOFT))
	_side_panel()


func _page_options() -> void:
	_title("OPTIONS", "")
	_name_row()
	_sound_choices()
	_delay_choice()
	_back()


func _page_help() -> void:
	_title("HOW TO PLAY", "")
	_text("MOVE   W A S D, arrows, or the left stick. Away from the other one is guard. In 3D a tap up or down is a side step.", NdUi.INK)
	_text("STRIKE   U I = left and right hand,  J K = left and right foot  (X Y A B). U and J together throw.", NdUi.INK)
	_text("LANTERN  O (left shoulder): ten seconds of light, once a round. SUPER  L (right shoulder) when the gold bar is full.", NdUi.INK)
	_text("THE LINE   Your own hands always answer at once. The far end is guessed for some steps; when the guess was wrong the match goes back and plays those steps again. The bars at the bottom show how far.", NdUi.INK)
	_text("INPUT DELAY makes your hands a little later and the guesses fewer. 2 is a good start, 0 for a short line.", NdUi.INK)
	_text("N  line panel     T  what the far end sees     ESC  pause", NdUi.MINT)
	_back()


func _page_result() -> void:
	var bout := game.bout
	var w: int = bout.sim.winner
	var won: bool = w == bout.who
	var big := "DRAW"
	var small := ""
	match bout.ended:
		"over":
			if w >= 0:
				big = ("YOU WIN" if won else "YOU LOSE") if game.kind != NdGame.Kind.HERE else game.hud.names[w] + " WINS"
		"left":
			big = "THEY LEFT"
			small = "The other player has gone. The match does not count."
		"lost":
			big = "NO LINE"
			small = "Nothing was heard for five seconds."
		"desync":
			big = "STOPPED"
			small = "The two machines did not agree. A report was written: %s" % bout.report_path
	_title(big, small, 64)
	match game.kind:
		NdGame.Kind.TOUR:
			if won:
				_button("NEXT: %s" % NdRival.STATIONS[game.station + 1].name, game.next_station)
			else:
				_button("TRY AGAIN", game.start_station)
		NdGame.Kind.ONLINE:
			if bout.ended == "over":
				_button("PLAY AGAIN   (%d : %d)" % [game.score[0], game.score[1]], game.rematch)
		_:
			_button("AGAIN", game.again)
	_button("WATCH THE MATCH", game.watch_last)
	_button("TITLE", game.to_title)
	_side.add_child(NdUi.label("%s   rounds %d : %d" % [NdSave.clock(bout.end_step), bout.sim.wins[0], bout.sim.wins[1]], 22, NdUi.INK, true))
	if bout.net != null:
		var n := bout.net
		for row: Array in [["Ping", "%d ms" % n.ping], ["Went back", "%d times" % n.rollbacks], ["Deepest", "%d steps" % n.deepest], ["Steps played again", str(n.replayed)], ["Stood still", "%d steps" % n.waits], ["Packets lost", "%d %%" % roundi(n.loss * 100)], ["Sounds kept from playing twice", str(n.watcher.saved)], ["Check numbers that agree", str(n.sums.size())]]:
			_side.add_child(NdUi.label("%s     %s" % row, 18, NdUi.SOFT))
	_side_panel()


func _page_ending() -> void:
	_title("THE LINE IS OPEN", "Four stations, one wire, and you at both ends of it.", 58)
	_text("The Static takes off the mask. Under it sits an old operator who has kept the last station for thirty years, and fought everyone who called, because it was the only way to talk to somebody.", NdUi.INK, 19)
	_text("\"Call again,\" he says. \"It is a long line, but it holds.\"", NdUi.GOLD, 19)
	_text("Time %s     Matches lost %d%s" % [NdSave.clock(game.tour_steps), game.tour_lost, "     NEW BEST" if game.new_best else ""], NdUi.MINT, 22)
	_button("TITLE", game.to_title)
	_button("WATCH THE LAST MATCH", game.watch_last)


func _page_haul() -> void:
	_title("HAUL", "Ninety kilos, four handles, three bridges, one storm.")
	_button("WITH A HELPER", func() -> void: game.start_haul("alone"))
	if _in_browser():
		return
	_button("HOST FOR FRIENDS", func() -> void: game.start_haul("host"))
	var to := LineEdit.new()
	to.text = NdSave.address
	to.placeholder_text = "address, such as 192.168.1.20"
	to.custom_minimum_size = Vector2(400, 42)
	_button("JOIN THIS ADDRESS:", func() -> void: game.start_haul("join", to.text))
	_box.add_child(to)
	_name_row()
	_back()
	_text("The last mast has lost its coil and a storm is coming. Take a handle each, turn the coil through the gate, up the ramp and over the bridges. When the flags stand out, do not be on a bridge. When a ring lies on the floor, keep the coil out of it: lightning strikes there.", NdUi.INK)
	_text("Move W A S D, look with the mouse. E takes and lets go. Q calls. V talks to those who stand near.", NdUi.SOFT)
	if NdSave.haul_steps > 0:
		_text("Best: %s     coil at %d %%" % [NdSave.clock(NdSave.haul_steps), NdSave.haul_care], NdUi.MINT)
