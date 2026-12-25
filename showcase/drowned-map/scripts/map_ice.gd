class_name MapIce
extends Node2D
## A bridge of ice over black water: it grows from one bank to the other as soon as its flag is set, and from then on it carries.
##   rooms.json: "ice": [from, to, height over the base line, flag]

const GROWS: int = 80                      # steps
const PALE: Array[Color] = [Color("#2f6f8c"), Color("#8fd3e6"), Color("#e6fbff")]

var game: MapGame
var from: float
var to: float
var y: float
var flag: String
var _t: int = 0
var _holds: bool = false
var _pack := ActBatch.new()


static func of(g: MapGame) -> MapIce:
	if not g.stage.row.has("ice"):
		return null
	var row: Array = g.stage.row.ice
	var i := MapIce.new()
	i.game = g
	i.from = float(row[0])
	i.to = float(row[1])
	i.y = g.stage.up(float(row[2]))
	i.flag = row[3]
	i.z_index = -5
	if i.flag in g.tale.now.flags:
		i._t = GROWS
		i._carries()
	g.view.world.add_child(i)
	return i


func _carries() -> void:
	if _holds:
		return
	_holds = true
	game.stage.place.ground._board([Vector2(from, y), Vector2(to, y)], "unseen")


func _physics_process(_delta: float) -> void:
	if _t >= GROWS or not flag in game.tale.now.flags or not ActStep.running():
		return
	if _t == 0:
		SndBox.play("duel_ice", null, 0.0)
		if game.nerin != null:
			game.nerin.skin.play("frost")
	_t += 1
	if _t >= GROWS - 10:
		_carries()
	queue_redraw()


func _draw() -> void:
	if _t == 0:
		return
	var end := lerpf(from, to, smoothstep(0.0, 1.0, float(_t) / GROWS))
	var x := from
	var n := 0
	while x < end:                                     # floes side by side, each a little different, with teeth below
		var wide := minf(88.0 + 34.0 * sin(n * 2.7), end - x)
		var low := 26.0 + 14.0 * sin(n * 1.9 + 1.0)
		var dip := 2.0 * sin(n * 3.1)
		_pack.poly(PackedVector2Array([Vector2(x, y + dip), Vector2(x + wide, y + dip * 0.4), Vector2(x + wide * 0.86, y + low * 0.8), Vector2(x + wide * 0.55, y + low * 1.7), Vector2(x + wide * 0.18, y + low)]), Color(PALE[0], 0.86))
		_pack.poly(PackedVector2Array([Vector2(x + 2, y + dip), Vector2(x + wide - 2, y + dip * 0.4), Vector2(x + wide * 0.90, y + 13), Vector2(x + wide * 0.10, y + 15)]), Color(PALE[1], 0.95))
		_pack.line(Vector2(x + 4, y + dip + 1.5), Vector2(x + wide - 5, y + dip * 0.4 + 1.5), Color(PALE[2], 1.0), 4.0)
		_pack.line(Vector2(x + wide * 0.35, y + 5), Vector2(x + wide * 0.52, y + low), Color(PALE[2], 0.55), 2.0)
		x += wide + 1.0
		n += 1
	_pack.flush(self)
