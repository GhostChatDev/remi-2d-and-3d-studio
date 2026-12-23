class_name BngBlast
extends Node2D
## A blast, from anywhere, in one line. It brings its flash, fire, smoke, dust, the mark on the floor, light, shake, wind, loose bits and its sound id.
##   BngBlast.at(world, Vector2(410, 180), {"kind": "fuel"})                 ground, air, fuel, metal, water, small (also puff, trail, burn, plume)
##   BngBlast.chain(world, Rect2(380, 120, 90, 60), 7, 40)                    seven small ones over 40 steps, then the big one
##   BngBlast.at(world, place, {"kind": "ground", "team": ActBox.HERO, "damage": 4, "reach": 40})           it also hurts and breaks weak walls
## Words, all optional: kind; size px from its middle to its edge (pixels: the nearest size there is a sheet of); look "pixel" or "painted" (left out: painted where the camera is smooth);
## number 0..3 which throw; flip; quiet: only the picture; freeze: steps the world stops; back: behind the actors.
## At the start of a level: BngBlast.warm(["small", "fuel"]), or the first one of a kind makes the game stumble.
## The place is where it goes off: for ground, fuel and water that is on the floor. It waits while a hit holds the time (ActStep).
## In 3D: BngBoard. Loops (burn, plume) go on until stop().

const FLASHES: int = 3                 # big ones within a second, at most
const LIT: Array[float] = [1.0, 1.0, 0.8, 0.6, 0.45, 0.34, 0.26, 0.2, 0.15, 0.12, 0.09, 0.06, 0.04, 0.02]        # its light, step by step

static var ramps: Dictionary = {}      # colours of the game for painted blasts, as in BngKinds.RAMPS: {"fire": [eight, hot to cold], ...}
static var _flashed: Array[int] = []   # when the last big ones were
static var _last: Dictionary = {}      # kind -> the throw shown last
static var _blows: int = 0
static var _told: Dictionary = {}      # sizes that nobody baked, told once
static var _dice := RandomNumberGenerator.new()                    # only for the picture

var kind: String
var sheet: BngSheet
var number: int = 0
var flip: bool = false
var step: int = 0
var big: float = 1.0                   # times the size it was baked for
var bright: bool = false               # its light is allowed
var _ends: int = -1
var _drift: float = 0.0
var _lean: float = 0.0                 # px to the side for each px up, of what goes on and on
var _was: float = 0.0                  # its x a step before


static func at(world: Node, place: Vector2, words: Dictionary = {}) -> BngBlast:
	var b := BngBlast.new()
	b.kind = words.get("kind", "small")
	if not BngKinds.ALL.has(b.kind):
		push_error("BngBlast: there is no kind '%s', only %s" % [b.kind, ", ".join(BngKinds.ALL.keys())])
		b.kind = "small"
	var of: Dictionary = BngKinds.ALL[b.kind]
	var size: float = words.get("size", of.size)
	var look: String = words.get("look", _look())
	b.sheet = BngSheet.find(b.kind, look, int(size))
	if b.sheet == null:
		push_error("BngBlast: no sheet of '%s' as '%s'. next: kit/bang/tools/bake.gd" % [b.kind, look])
		return b
	if look == "pixel":                            # it is as large as it was baked, and all that comes with it too
		_fits(b.kind, size, b.sheet.size)
		size = b.sheet.size
	b.big = size / b.sheet.size
	b.number = int(words.get("number", int(_last.get(b.kind, _dice.randi())) + 1 + _dice.randi() % maxi(b.sheet.throws - 1, 1))) % b.sheet.throws
	_last[b.kind] = b.number
	b.flip = words.get("flip", _dice.randf() < 0.5)
	b.position = place if look == "painted" else place.round()
	b.z_index = -1 if words.get("back", false) else 30
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if look == "painted" else CanvasItem.TEXTURE_FILTER_NEAREST
	if look == "painted":
		b.material = paint(b.sheet, "bng_paint.gdshader")
	world.add_child(b)
	b._was = b.global_position.x
	if not words.get("quiet", b.sheet.loop):
		b._go_off(of, size, words)
	b._show()
	return b


## Loads the pictures of these kinds at a moment that can wait, such as the start of a level. Otherwise the first blast of a kind does it, and
## the game stands still for up to 90 ms.   BngBlast.warm(["small", "fuel"])
static func warm(kinds: Array, look: String = _look()) -> void:
	for id: String in kinds:
		BngSheet.find(id, look, BngKinds.ALL[id].size)


## Tells once when a picture of pixels in this size is missing.
static func _fits(of_kind: String, wanted: float, there: float) -> void:
	var id := "%s %d" % [of_kind, wanted]
	if maxf(wanted / there, there / wanted) > 1.3 and not _told.has(id):
		_told[id] = true
		push_warning("BngBlast: %s was asked with %d px, its nearest picture has %d and is not stretched. next: godot --headless -s kit/bang/tools/bake.gd -- kind=%s size=%d look=pixel out=art/bang, and BngSheet.also(\"res://art/bang\")" % [of_kind, wanted, there, of_kind, wanted])


static func _look() -> String:
	return "painted" if is_instance_valid(ActWorld.camera) and ActWorld.camera.smooth else "pixel"


## The material that paints a painted sheet, in 2D or in 3D.
static func paint(s: BngSheet, shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/bang/" + shader)
	var names: Array = BngKinds.ALL[s.kind].ramps
	for i in 3:
		m.set_shader_parameter(["fire", "smoke", "earth"][i], PackedColorArray((ramps.get(["fire", "smoke", "earth"][i], BngKinds.RAMPS[names[i]]) as Array).slice(0, [8, 5, 5][i])))
	m.set_shader_parameter("sheet", s.texture)
	m.set_shader_parameter("grain", BngCloud.grain())
	m.set_shader_parameter("cells", Vector2(s.beside(), s.throws * s.rows()))
	m.set_shader_parameter("rows", float(s.rows()))
	m.set_shader_parameter("side", float(s.side))
	m.set_shader_parameter("clear", BngKinds.ALL[s.kind].get("clear", 0.0))
	return m


## The four numbers for the shader: picture, throw, next picture, how far on the way to it.
static func numbers(s: BngSheet, step_: int, which: int) -> Vector4:
	var f := s.frame_at(step_)
	var next := int(f.x) + 1
	next = next % s.steps.size() if s.loop else mini(next, s.steps.size() - 1)
	return Vector4(f.x, which, next, f.y if f.x > 1.0 or s.loop else 0.0)          # the flash does not melt into the fire


## Small ones all over a rectangle, faster and faster, then a big one in its middle and, when it is wide or high, more beside and above it. `words`: of the big
## ones. `count` 0: as many small ones as the rectangle needs.
static func chain(world: Node, r: Rect2, count: int = 0, steps: int = 40, words: Dictionary = {}) -> Node:
	var c := Chain.new()
	var size: float = words.get("size", 64)
	if count == 0:
		count = clampi(5 + int(r.get_area() / (size * size)), 6, 18)
	c.world = world
	var last := Vector2.INF
	for i in count:
		var spot := last
		for turn in 4:                             # not where the last one was
			var other := r.position + r.size * Vector2(_dice.randf(), _dice.randf())
			if spot == last or other.distance_to(last) > spot.distance_to(last):
				spot = other
		last = spot
		c.later.append({"in": int(steps * (1.0 - pow(1.0 - float(i) / count, 1.6))), "at": spot, "words": {"kind": "small", "size": size * 0.4}})
	var low := r.end.y if words.get("kind", "fuel") in ["fuel", "ground", "water"] else r.get_center().y
	var big := clampi(roundi(r.size.x / (size * 1.5)), 1, 5)
	for i in big:                                  # the middle one first, then left and right of it, a little smaller to the ends
		var way := (i + 1) / 2 * (1 if i % 2 else -1)
		c.later.append({"in": steps + i * 4, "at": Vector2(r.get_center().x + way * r.size.x / big, low), "words": {"kind": "fuel"}.merged(words, true).merged({"size": size * (1.0 - 0.12 * absf(way))}, true)})
	if low == r.end.y and r.size.y > size * 1.6:       # a high one burns above too, between those below
		for i in maxi(big - 1, 1):
			c.later.append({"in": steps + 3 + i * 6, "at": Vector2(r.position.x + r.size.x * (i + _dice.randf_range(0.8, 1.2)) / maxi(big, 2), r.position.y + r.size.y * _dice.randf_range(0.2, 0.5)), "words": {"kind": "air", "size": size * _dice.randf_range(0.9, 1.1)}.merged({"look": words.get("look", _look())})})
		c.later.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["in"] < b["in"])
	world.add_child(c)
	return c


class Chain extends Node:
	var world: Node
	var later: Array[Dictionary] = []
	var _t: int = -1

	func _physics_process(_delta: float) -> void:
		if not ActStep.running():
			return
		_t += 1
		for l in later:
			if l["in"] == _t:
				BngBlast.at(world, l.at, l.words)
		if _t >= later[-1]["in"]:
			queue_free()


## A loop goes out: no picture after so many steps.
func stop(steps: int = 20) -> void:
	_ends = step + steps


func _go_off(of: Dictionary, size: float, words: Dictionary) -> void:
	var k := size / float(of.size)
	sound(kind, global_position)
	ActJuice.shake(of.get("shake", 0.0))
	ActStep.freeze(words.get("freeze", 0))
	FxWind.blow(global_position.x, of.get("wind", 0.0))
	var reach: float = of.get("light", 0) * k
	bright = reach > 0.0 and not ActJuice.calm
	if bright and of.light >= 100:
		bright = may_flash()
		if bright:
			ActJuice.flash(0.22, Color(BngKinds.RAMPS.fire[1]))
	if bright:
		add_child(Glow.make(reach, sheet.look == "painted"))
	if of.has("scorch"):
		BngMark.on_floor(get_parent(), position, of.scorch * size)
	BngStorm.on(get_parent()).burst(kind, position, size)
	if words.has("damage"):
		hurt(words.get("team", ActBox.HERO), global_position, words.get("reach", size * 0.7), words.damage)


## May another big flash come? Three in a second are the most that eyes should get. It counts this one.
static func may_flash() -> bool:
	var now := Engine.get_physics_frames()
	_flashed = _flashed.filter(func(then: int) -> bool: return now - then < 60 and then <= now)
	if ActJuice.calm or _flashed.size() >= FLASHES:
		return false
	_flashed.append(now)
	return true


## The sound blast_fuel and so on. Where the game has none of that name it is counted under it, and heard as "blast".
static func sound(of_kind: String, place: Vector2) -> void:
	var id := "blast_" + of_kind
	if SndBox.has(id):
		SndBox.play(id, place)
	else:
		SndBox.counts[id] = SndBox.count(id) + 1
		SndBox.play("blast", place, 0.2)


## A round light that is added to what is behind the blast. In a picture of pixels it has woven steps.
class Glow extends Sprite2D:
	static var _round: GradientTexture2D

	static func make(reach: float, soft: bool) -> Glow:
		if _round == null:
			_round = GradientTexture2D.new()
			_round.gradient = Gradient.new()
			_round.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
			_round.gradient.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.2, 0.2, 0.2), Color.BLACK])
			_round.fill = GradientTexture2D.FILL_RADIAL
			_round.fill_from = Vector2(0.5, 0.5)
			_round.fill_to = Vector2(1.0, 0.5)
			_round.width = 128
			_round.height = 128
		var g := Glow.new()
		g.texture = _round
		g.scale = Vector2.ONE * reach / 64.0
		g.show_behind_parent = true
		if soft:
			g.material = CanvasItemMaterial.new()
			g.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		else:
			g.material = ShaderMaterial.new()
			g.material.shader = load("res://kit/bang/bng_glow.gdshader")
			g.material.set_shader_parameter("size", reach * 2.0)
		return g

	func shine(strength: float) -> void:
		visible = strength > 0.0
		if material is ShaderMaterial:
			material.set_shader_parameter("strength", strength)
		else:
			modulate = Color(0.55, 0.32, 0.17) * strength


## Hurts everyone of the other teams within `reach` px, once, and breaks weak walls. Its hit has a number of its own, "blow": two blasts are two blows.
static func hurt(team: int, place: Vector2, reach: float, damage: int) -> void:
	var r := Rect2i(Vector2i((place - Vector2(reach, reach)).round()), Vector2i.ONE * roundi(reach * 2.0))
	ActWorld.strike_walls(r, damage)
	_blows += 1
	for side: int in [-1, 1]:                      # away from it, to both sides
		var half := Rect2i(r.position + Vector2i(0 if side < 0 else r.size.x / 2, 0), Vector2i(r.size.x / 2, r.size.y))
		ActBox.strike(team, half, {"name": "blast", "damage": damage, "dir": side, "knock": side * 2.4, "launch": 4.4, "stun": 14, "weight": ActWeight.HEAVY, "freeze": 0, "kind": "blast", "blow": _blows, "pierces_guard": true, "quiet": true}, _struck(team, half, r))


## Who stands in the middle belongs to one half only.
static func _struck(team: int, half: Rect2i, all: Rect2i) -> Dictionary:
	var done := {}
	for b in ActBox.all:
		if b.team != team and (b.rect().get_center().x < all.get_center().x) != (half.position.x == all.position.x):
			done[b.get_instance_id()] = true
	return done


func _physics_process(_delta: float) -> void:
	if sheet == null:
		return queue_free()
	if not ActStep.running():
		return
	step += 1
	var wind := FxWind.at(global_position.x)
	if sheet.loop:                                 # its foot stays where it burns, its top goes with the wind and stays behind when it is carried
		var rise := sheet.size * big * 1.7 / sheet.length()
		_lean = lerpf(_lean, clampf((wind - global_position.x + _was) / rise * 0.5, -0.6, 0.6), 0.06)
		_was = global_position.x
	else:
		_drift += wind * 0.25 * minf(step / 60.0, 1.0)
	if step == _ends or sheet.frame_at(step).x < 0.0:
		return queue_free()
	_show()


func _show() -> void:
	if sheet == null:
		return
	if material is ShaderMaterial:
		material.set_shader_parameter("at", numbers(sheet, seen(sheet, step), number))
	for glow in get_children():
		if glow is Glow:
			glow.shine(LIT[step] if step < LIT.size() else 0.0)
	queue_redraw()


## With calm it begins after the flash.
static func seen(s: BngSheet, step_: int) -> int:
	return step_ + (s.steps[0] + s.steps[1] if ActJuice.calm and not s.loop else 0)


## How its picture is laid on the world, from its place.
func stands() -> Transform2D:
	var side := -1.0 if global_transform.x.x < 0.0 else 1.0
	return Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), Vector2(-_lean * side, 1.0), Vector2(_drift if material is ShaderMaterial else roundf(_drift), 0.0))


func _draw() -> void:
	if sheet == null or sheet.frame_at(seen(sheet, step)).x < 0.0:
		return
	var to := Rect2(-sheet.middle * big, Vector2(sheet.side, sheet.side) * big)
	draw_set_transform_matrix(stands())
	if material is ShaderMaterial:
		draw_texture_rect(sheet.texture, to, false)
	else:
		draw_texture_rect_region(sheet.texture, to, sheet.region(int(sheet.frame_at(seen(sheet, step)).x), number))
