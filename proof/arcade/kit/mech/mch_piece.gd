class_name MchPiece
extends Node2D
## A part that has come off: it flies, trails smoke, turns, bounces, lies there a while. A wheel rolls away on its own.
##   MchPiece.throw(world, sheet, sheet.look("gun", "burnt"), place, Vector2(2.4, -4.0), {"rolls": false, "flip": false, "smokes": true})

const FALL: float = 0.2                # px a step and step
const LIES: int = 260                  # steps, if the word "lies" says nothing else
const LOST: int = 600
const TURNS: float = PI / 8.0          # a picture of pixels turns in steps

var v: Vector2
var spin: float = 0.0
var rolls: bool = false
var smokes: bool = true
var rests: bool = false
var lies: int = LIES
var foot: float                        # px from its middle to the floor
var _sheet: MchSheet
var _from: Rect2
var _box: Vector2                      # px of what is painted in it
var _angle: float = 0.0
var _flip: bool = false
var _t: int = 0
var _lies: int = 0


static func throw(world: Node, sheet: MchSheet, look: Dictionary, place: Vector2, speed: Vector2, words: Dictionary = {}) -> MchPiece:
	var p := MchPiece.new()
	p._sheet = sheet
	p._from = look.from
	p._box = look.box.size
	p.rolls = words.get("rolls", false)
	p.smokes = words.get("smokes", true)
	p.lies = words.get("lies", LIES)
	p._flip = words.get("flip", false)
	p.foot = (look.box as Rect2).size.y * 0.5 if p.rolls else minf(look.box.size.x, look.box.size.y) * 0.45
	p.v = speed
	p.spin = speed.x * randf_range(0.05, 0.09) / sheet.scale
	p.position = place
	p.z_index = 28
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if sheet.smooth() else CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(p)
	return p


func _on_ground(at: Vector2) -> bool:
	var x := int(at.x)
	var y := int(at.y + foot)
	return ActWorld.solid(Rect2i(x - 1, y, 2, 1)) or v.y >= 0.0 and ActWorld.one_way(y, x - 1, x + 1)


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_t += 1
	if smokes and not rests and _t % 3 == 1 and _t < 60:           # large and small ones off its way, or it is a string of beads
		BngBlast.at(get_parent(), position + Vector2(randf_range(-5, 5), randf_range(-5, 5)) * _sheet.scale, {"kind": "trail", "size": (randf_range(7, 17) if _sheet.smooth() else [12.0, 18.0, 18.0][randi() % 3]) * _sheet.scale, "quiet": true}).z_index = 27
	if rests:
		_lies += 1
		if _lies > lies:
			BngBlast.at(get_parent(), position, {"kind": "puff", "size": 16 * _sheet.scale, "quiet": true})
			queue_free()
		return
	if _t > LOST:                                  # it fell into a hole
		queue_free()
		return
	v.y = minf(v.y + FALL * _sheet.scale, 7.0 * _sheet.scale)
	_angle += spin
	if not rolls:                                  # how far down it reaches as it lies now; what turns over the floor lifts itself
		foot = (absf(_box.x * sin(turned())) + absf(_box.y * cos(turned()))) * 0.48
		for i in 12:
			if not _on_ground(position + Vector2(0, -1)):
				break
			position.y -= 1.0
	for i in ceili(maxf(absf(v.y), 1.0)):
		var to := position + Vector2(0, v.y / ceilf(maxf(absf(v.y), 1.0)))
		if _on_ground(to):
			_bounce()
			break
		position = to
	if ActWorld.solid(Rect2i(int(position.x + v.x + signf(v.x) * foot), int(position.y), 1, 1)):
		v.x *= -0.5
	position.x += v.x
	queue_redraw()


func _bounce() -> void:
	if v.y > 1.6 * _sheet.scale:
		if SndBox.has("clank"):
			SndBox.play("clank", position, 0.2)
		BngStorm.on(get_parent()).spark(position + Vector2(0, foot), Vector2(v.x, -1.5 * _sheet.scale))
	v.y *= -0.4
	if absf(v.y) < 0.6 * _sheet.scale:
		v.y = 0.0
	if rolls:
		v.x *= 0.985
		spin = v.x / foot
	else:
		v.x *= 0.7
		spin *= -0.6 if absf(v.y) > 0.0 else 0.4
	if v.y == 0.0 and absf(v.x) < 0.2 * _sheet.scale:
		rests = true
		if not rolls:                              # it lies on its long side
			_angle = (roundf(_angle / PI) if _box.x >= _box.y else floorf(_angle / PI) + 0.5) * PI
			position.y += foot - minf(_box.x, _box.y) * 0.5


func turned() -> float:
	return roundf(_angle / TURNS) * TURNS if _sheet.scale <= 1.0 else _angle


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, turned(), Vector2(-1.0 if _flip else 1.0, 1.0))
	draw_texture_rect_region(_sheet.texture, Rect2(-_from.size * 0.5, _from.size), _from)
