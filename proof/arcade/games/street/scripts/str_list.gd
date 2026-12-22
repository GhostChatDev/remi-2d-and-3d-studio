class_name StrList
extends RefCounted
## A list to choose from with up and down. A row is {"text"} plus "do" (what happens on OK), or "values" + "get" + "set"
## for something that left and right change; "bar" shows it as a volume from 0 to 10.

var rows: Array[Dictionary] = []
var at: int = 0
var glide: float = 0.0


func _init(with_rows: Array[Dictionary]) -> void:
	rows = with_rows


## Gives true when something was chosen or changed.
func step(pressed: int) -> bool:
	glide = move_toward(glide, float(at), maxf(0.2, absf(at - glide) * 0.4))
	if pressed & (StrPad.UP | StrPad.DOWN):
		at = posmod(at + (1 if pressed & StrPad.DOWN else -1), rows.size())
		SndBox.play("select", null, 0.0)
	var row := rows[at]
	var turn := (1 if pressed & StrPad.RIGHT else 0) - (1 if pressed & StrPad.LEFT else 0)
	if row.has("get"):
		if pressed & StrPad.OK and turn == 0:
			turn = 1
		if turn == 0:
			return false
		var many: int = row.values.size()
		var now: int = (row.get as Callable).call()
		var next := clampi(now + turn, 0, many - 1) if row.has("bar") else posmod(now + turn, many)
		(row.set as Callable).call(next)
		SndBox.play("select", null, 0.0)
		return true
	if pressed & StrPad.OK and row.has("do"):
		SndBox.play("menu", null, 0.0)
		(row.do as Callable).call()
		return true
	return false


func draw(on: CanvasItem, corner: Vector2, wide: float, line: float = 16.0) -> void:
	on.draw_rect(Rect2(corner.x - 6, corner.y + roundf(glide * line) - 4, wide + 12, 15), Color(StrUi.FIRE, 0.9))
	on.draw_rect(Rect2(corner.x - 6, corner.y + roundf(glide * line) - 4, wide + 12, 1), StrUi.GOLD)
	for i in rows.size():
		var y := corner.y + i * line
		var here := i == at
		var color := StrUi.PALE if here else StrUi.DIM
		StrUi.text(on, rows[i].text, Vector2(corner.x, y), color)
		if not rows[i].has("get"):
			continue
		var now: int = (rows[i].get as Callable).call()
		if rows[i].has("bar"):
			for k in rows[i].values.size() - 1:
				on.draw_rect(Rect2(corner.x + wide - 81 + k * 8, y - 1 - k / 3, 6, 8 + k / 3), StrUi.INK)
				on.draw_rect(Rect2(corner.x + wide - 80 + k * 8, y - k / 3, 4, 6 + k / 3), (StrUi.GOLD if k < now else StrUi.EDGE))
		else:
			var what := str(rows[i].values[now])
			StrUi.text(on, ("← %s →" if here else "%s") % what, Vector2(corner.x + wide, y), color, 1.0)
