class_name FxSquash
extends RefCounted
## Squash and stretch by whole rows of pixels: a landing takes a few rows from the body for some steps, a jump gives it a few. What it loses in
## height it gets in width, and the feet stay where they are. Rows, not percent: so a drawn body stays a drawn body and does not turn to mush.
##   squash.play("land", 3)      squash.step(body, feet)  in every step      Only the picture: box and rules do not know it.
## `body` is a node of its own below the hero (SprActor, a Sprite2D, set_skin). A hero who draws himself in draw_shape() has to do it there.

## Rows for each step, of a body of 60 px.
const PLAYS: Dictionary = {
	"jump": [[3, 4, 3, 2, 1, 1]],
	"dash": [[-3, -3, -2, -1]],
	"dash_end": [[1, 1]],
	"hurt": [[-3, -2, -1]],
	"land": [[-1, -1], [-3, -3, -2, -1], [-5, -5, -4, -2, -1, 1], [-7, -7, -6, -5, -3, -1, 1, 1]],
}

var rows: int = 0                      # now; below 0: pressed together
var tall: float = 1.0
var _left: Array[int] = []
var _item: CanvasItem = null           # whose picture is changed now


func play(what: String, weight: int = 1) -> void:
	var all: Array = PLAYS[what]
	_left = []
	for r: int in all[clampi(weight, 1, all.size()) - 1]:
		_left.append(roundi(r * tall))


## The change of the picture: `high` px of the body, in the px of who the body hangs on.
static func shape(by: int, high: float, feet: Vector2) -> Transform2D:
	var k := (high + by) / high
	return Transform2D(Vector2(1.0 / k, 0), Vector2(0, k), feet - Vector2(feet.x / k, feet.y * k))


func step(body: CanvasItem, feet: Vector2, high: float, much: float) -> void:
	if ActStep.running():
		rows = roundi((_left.pop_front() if not _left.is_empty() else 0) * much)
	if _item != null and (_item != body or rows == 0):
		if is_instance_valid(_item):
			RenderingServer.canvas_item_set_transform(_item.get_canvas_item(), _item.get_transform())
		_item = null
	if rows != 0 and body != null:
		_item = body
		var over := body.get_parent() as CanvasItem
		var at := over.get_global_transform().affine_inverse() * feet if over != null else feet
		RenderingServer.canvas_item_set_transform(body.get_canvas_item(), shape(rows, high, at) * body.get_transform())
