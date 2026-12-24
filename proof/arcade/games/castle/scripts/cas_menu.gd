class_name CasMenu
extends RefCounted
## A list to choose from, with one line of help for the chosen row. A row: {"text", "go": func(), and if wanted:
## "value": func() -> String, "turn": func(dir: int), "line": String, "off": bool, "icon": id}.

const REPEAT: int = 9                  # steps between two moves while the stick is held
const LINE := Color("#140c1c")
const BACK := Color("#1c1426")
const GOLD := Color("#d8a848")
const PALE := Color("#f4e8c8")
const DIM := Color("#8a7a90")

var title: String
var rows: Array[Dictionary] = []
var i: int = 0
var back: Callable = Callable()        # what the button for "no" does
var wide: int = 176
var at: Vector2 = Vector2(160, 90)     # middle of the panel
var note: String = ""                  # stands under the title
var table: Array = []                  # rows of three short texts under the title: what, keys, controller
var bare: bool = false                 # no panel behind it: the title screen
var typing: Callable = Callable()      # func(text: String): letters go here
var age: int = 0
var _held: int = 0


static func make(head: String, list: Array, on_back: Callable = Callable()) -> CasMenu:
	var m := CasMenu.new()
	m.title = head
	m.rows.assign(list)
	m.back = on_back
	while m.i < m.rows.size() - 1 and m.rows[m.i].get("off", false):
		m.i += 1
	return m


static func _new_press(a: String) -> bool:
	return Input.is_action_just_pressed(a)


func step() -> void:
	age += 1
	if age < 4:
		return
	var way := int(Input.is_action_pressed("act_down")) - int(Input.is_action_pressed("act_up"))
	_held = _held + 1 if way != 0 else 0
	if way != 0 and (_held == 1 or (_held > 20 and _held % REPEAT == 0)):
		i = posmod(i + way, rows.size())
		SndBox.play("menu")
	var side := int(_new_press("act_right")) - int(_new_press("act_left"))
	var row := rows[i]
	if side != 0 and row.has("turn"):
		row.turn.call(side)
		SndBox.play("menu")
	if typing.is_null() and _new_press("cas_pause") or _new_press("act_dash") and typing.is_null():
		if back.is_valid():
			SndBox.play("menu")
			back.call()
	elif _new_press("act_jump") or _new_press("ui_accept") or (_new_press("act_attack") and typing.is_null()):
		if row.get("off", false) or not row.has("go"):
			SndBox.play("block")
		else:
			SndBox.play("select")
			row.go.call()


func draw(on: CanvasItem) -> void:
	var help: String = rows[i].get("line", "")
	var lines := SprFont.wrap(help, wide - 20)
	var notes := SprFont.wrap(note, wide - 20) if note != "" else ""
	var note_high := (notes.count("\n") + 1) * 12 + 3 if note != "" else 0
	note_high += table.size() * 10 + (4 if not table.is_empty() else 0)
	var help_high := 0 if rows.all(func(r: Dictionary) -> bool: return r.get("line", "") == "") else 30
	var n := mini(rows.size(), (174 - 28 - note_high - help_high) / 14)
	var first := clampi(i - n / 2, 0, rows.size() - n)
	var high := 24 + note_high + n * 14 + help_high + 4
	var r := Rect2((at - Vector2(wide, high) * 0.5).floor(), Vector2(wide, high))
	if not bare:
		panel(on, r)
		SprFont.draw(on, title, Vector2(at.x, r.position.y + 8), GOLD, {"align": 0.5, "shadow": LINE})
	var y := r.position.y + 22
	if note != "":
		SprFont.draw(on, notes, Vector2(r.position.x + 10, y), PALE)
		y += (notes.count("\n") + 1) * 12 + 3
	for k in table.size():
		for n_ in 3:
			SprFont.draw(on, table[k][n_], Vector2(r.position.x + [10, 122, 212][n_], y), GOLD if k == 0 else (PALE if n_ > 0 else Color("#c8b8d0")), {"small": k == 0})
		y += 10
	y += 4 if not table.is_empty() else 0
	for k in range(first, first + n):
		var row := rows[k]
		var c := DIM if row.get("off", false) else (Color("#fff6c8") if k == i else PALE.darkened(0.15))
		if k == i:
			var beat := 0.5 + 0.12 * sin(age * 0.12)
			on.draw_rect(Rect2(r.position.x + 6, y - 3, wide - 12, 13), Color(Color("#8a2440"), beat))
			CasProps.flame(on, Vector2(r.position.x + 13, y + 7), age / 6)
		var x := r.position.x + 22
		if row.has("icon"):
			CasProps.icon(on, row.icon, Vector2(x + 5, y + 4), CasArms.colour(row.icon) if CasArms.ALL.has(row.icon) or CasArms.THROWN.has(row.icon) else GOLD)
			x += 15
		SprFont.draw(on, row.text, Vector2(x, y), c, {"shadow": LINE})
		if row.has("value"):
			SprFont.draw(on, row.value.call(), Vector2(r.end.x - 12, y), c, {"align": 1.0, "shadow": LINE})
		y += 14
	if first > 0:
		SprFont.draw(on, "↑", Vector2(r.end.x - 9, r.position.y + 20 + note_high), GOLD)
	if first + n < rows.size():
		SprFont.draw(on, "↓", Vector2(r.end.x - 9, y - 12), GOLD)
	if help_high > 0 and not bare:
		on.draw_rect(Rect2(r.position.x + 10, y + 1, wide - 20, 1), Color(GOLD, 0.4))
		SprFont.draw(on, lines, Vector2(r.position.x + 10, y + 6), Color("#c8b8d0"))


## A dark sheet with a thin golden edge and small corners.
static func panel(on: CanvasItem, r: Rect2) -> void:
	on.draw_rect(r.grow(3), LINE)
	on.draw_rect(r.grow(2), GOLD.darkened(0.2))
	on.draw_rect(r.grow(1), LINE)
	on.draw_rect(r, Color(BACK, 0.97))
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		on.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), LINE)
		on.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), GOLD)
		on.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color("#8a2440"))
