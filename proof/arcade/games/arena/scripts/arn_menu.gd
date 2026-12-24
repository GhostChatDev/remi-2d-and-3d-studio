class_name ArnMenu
extends Control
## A list of lines to choose from, for keys, pad and mouse. A line: {"id", "text", "value" (shown at the right, left and right
## change it), "hint", "off" (cannot be chosen), "cmd" (a command drawn as arrows and buttons)}.

signal chosen(id: String)
signal turned(id: String, way: int)
signal back

var title: String = ""
var rows: Array[Dictionary] = []
var at: int = 0
var top: int = 0                      ## first line shown
var shown: int = 11                   ## lines that fit
var open: bool = false
var dark: float = 0.0                 ## how dark the picture behind becomes
var origin := Vector2(80, 300)
var row_height: float = 44.0
var letters: int = 28
var wide: float = 460.0
var foot: String = ""

var _t: int = 0
var _hold: int = 0


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = TEXTURE_FILTER_LINEAR
	visible = false


func show_rows(a_title: String, a_rows: Array[Dictionary], keep_place: bool = false) -> void:
	title = a_title
	rows = a_rows
	if not keep_place:
		at = 0
		top = 0
		_t = 0
		while at < rows.size() - 1 and rows[at].get("off", false):
			at += 1
	at = clampi(at, 0, maxi(rows.size() - 1, 0))
	open = true
	visible = true
	TchPad.use("menu")                    # the lines can be touched themselves
	mouse_filter = MOUSE_FILTER_PASS
	queue_redraw()


func close() -> void:
	open = false
	visible = false
	TchPad.use("play")


func id_at() -> String:
	return rows[at].id if at < rows.size() else ""


func step(input: Dictionary) -> void:
	_t += 1
	queue_redraw()
	if not open:
		return
	if input.y == 0:                                   # holding a direction goes on by itself
		var held: int = int(Input.is_action_pressed(ArnPad.action(0, "down")) or Input.is_action_pressed(ArnPad.action(1, "down"))) - int(Input.is_action_pressed(ArnPad.action(0, "up")) or Input.is_action_pressed(ArnPad.action(1, "up")))
		_hold = _hold + 1 if held != 0 else 0
		if _hold > 24 and _hold % 5 == 0:
			input.y = held
	if input.y != 0:
		_move(signi(input.y))
	elif input.x != 0 and rows[at].has("value"):
		SndBox.play("menu")
		turned.emit(id_at(), signi(input.x))
	elif input.yes and not rows[at].get("off", false):
		SndBox.play("select")
		if rows[at].has("value") and not rows[at].get("press", false):
			turned.emit(id_at(), 1)
		else:
			chosen.emit(id_at())
	elif input.no:
		SndBox.play("menu")
		back.emit()


func _move(way: int) -> void:
	for i in rows.size():
		at = posmod(at + way, rows.size())
		if not rows[at].get("off", false):
			break
	top = clampi(top, at - shown + 1, at)
	SndBox.play("menu")


func _row_rect(i: int) -> Rect2:
	return Rect2(origin.x - 14, origin.y + (i - top) * row_height, wide, row_height - 5)


func _gui_input(e: InputEvent) -> void:
	if not open:
		return
	if e is InputEventMouse:
		for i in range(top, mini(top + shown, rows.size())):
			if _row_rect(i).has_point(e.position) and not rows[i].get("off", false):
				if at != i:
					at = i
					SndBox.play("menu")
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					accept_event()
					SndBox.play("select")
					if rows[i].has("value") and not rows[i].get("press", false):
						turned.emit(rows[i].id, 1 if e.position.x > _row_rect(i).get_center().x else -1)
					else:
						chosen.emit(rows[i].id)
				return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			back.emit()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			top = clampi(top + 1, 0, maxi(0, rows.size() - shown))
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			top = maxi(0, top - 1)


func _draw() -> void:
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(ArnStyle.INK, dark))
	if title != "":
		ArnStyle.text(self, origin + Vector2(-14, -30), title, 46, ArnStyle.PAPER, -1, true, 12)
	for i in range(top, mini(top + shown, rows.size())):
		var row: Dictionary = rows[i]
		var r: Rect2 = _row_rect(i)
		var k: float = ArnStyle.arrive((_t - (i - top) * 1.5) / 10.0)
		r.position.x -= (1.0 - k) * 60.0
		var here: bool = i == at
		var off: bool = row.get("off", false)
		if here:
			var glow: float = 0.86 + 0.14 * sin(_t * 0.12)
			ArnStyle.plate(self, Rect2(r.position + Vector2(5, 5), r.size), 10, Color(ArnStyle.INK, 0.6), Color(ArnStyle.INK, 0.6))
			ArnStyle.plate(self, r, 10, Color(ArnStyle.LAMP * glow, 1.0), Color(Color("#f0802a") * glow, 1.0))
		else:
			ArnStyle.plate(self, r, 10, Color(ArnStyle.INK, 0.62 * k), Color(ArnStyle.INK, 0.40 * k))
		var c: Color = ArnStyle.INK if here else (ArnStyle.PAPER if not off else ArnStyle.SOFT)
		var base := Vector2(r.position.x + 20, r.position.y + r.size.y * 0.5 + letters * 0.36)
		ArnStyle.text(self, base, row.text, letters, Color(c, k), -1, not off and not row.has("cmd"))
		if row.has("cmd"):
			ArnStyle.command(self, Vector2(r.position.x + 330, r.get_center().y), row.cmd, 25)
		if row.has("value"):
			var v: String = str(row.value)
			ArnStyle.text(self, Vector2(r.end.x - 34, base.y), v, letters, Color(c, k), 1, true)
			if here and not row.get("press", false):
				var w: float = ArnStyle.width(v, letters, true)
				var y: float = r.get_center().y
				draw_colored_polygon([Vector2(r.end.x - 22, y - 8), Vector2(r.end.x - 9, y), Vector2(r.end.x - 22, y + 8)], c)
				draw_colored_polygon([Vector2(r.end.x - 46 - w, y - 8), Vector2(r.end.x - 59 - w, y), Vector2(r.end.x - 46 - w, y + 8)], c)
	if rows.size() > shown:
		var bar := Rect2(origin.x + wide - 2, origin.y, 5, shown * row_height - 6)
		draw_rect(bar, Color(ArnStyle.INK, 0.7))
		draw_rect(Rect2(bar.position + Vector2(0, bar.size.y * top / rows.size()), Vector2(5, bar.size.y * shown / rows.size())), ArnStyle.LAMP)
	var hint: String = rows[at].get("hint", foot) if at < rows.size() else foot
	if hint != "":
		ArnStyle.block(self, Vector2(origin.x, origin.y + mini(shown, rows.size()) * row_height + 26), hint, 19, ArnStyle.PAPER, maxf(wide, 560.0))
