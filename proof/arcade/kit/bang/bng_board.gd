class_name BngBoard
extends MeshInstance3D
## A painted blast in a 3D world: a flat picture that always turns to the camera, with a real light, loose bits and a burnt mark on the floor.
##   BngBoard.at(world, Vector3(2, 0, 0), {"kind": "fuel", "size": 1.6})          size in metres, from its middle to its edge
## Words: kind, size, number, flip, quiet as in BngBlast; floor: how high the floor is (left out: at the place, for what goes off on the floor; bits of
## others fall and go). It does not hurt anybody: ask your own fighters. The sound and the shake come along.

const MARKS: int = 12
const STAYS: int = 900                 # steps a mark lies there

static var _marks: Array[Mark] = []
static var _dice := RandomNumberGenerator.new()                    # only for the picture

var kind: String
var sheet: BngSheet
var number: int = 0
var step: int = 0
var lamp: OmniLight3D
var bits: MultiMeshInstance3D
var _paint: ShaderMaterial


static func at(world: Node3D, place: Vector3, words: Dictionary = {}) -> BngBoard:
	var b := BngBoard.new()
	b.kind = words.get("kind", "small")
	b.sheet = BngSheet.find(b.kind, "painted", BngSheet.PAINTED)
	if b.sheet == null:
		push_error("BngBoard: no painted sheet of '%s', only of %s" % [b.kind, ", ".join(BngKinds.ALL.keys())])
		return b
	var of: Dictionary = BngKinds.ALL[b.kind]
	var size: float = words.get("size", 1.0)
	b.number = int(words.get("number", randi())) % b.sheet.throws
	var quad := QuadMesh.new()
	quad.size = Vector2(-2.0 if words.get("flip", randf() < 0.5) else 2.0, 2.0) * size
	quad.center_offset = Vector3(0, (b.sheet.middle.y / b.sheet.size - 1.0) * size, 0)
	b.mesh = quad
	b._paint = BngBlast.paint(b.sheet, "bng_board.gdshader")
	b._paint.render_priority = 1
	b._paint.set_shader_parameter("foot", b.sheet.middle.y / b.sheet.side + 0.03 if of.has("floor") else 2.0)
	b._paint.set_shader_parameter("near", size * 0.6)
	b.material_override = b._paint
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = place
	world.add_child(b)
	if not words.get("quiet", b.sheet.loop):
		BngBlast.sound(b.kind, Vector2.ZERO)
		ActJuice.shake(of.get("shake", 0.0) * 0.6)
		if of.get("light", 0) > 0 and (of.light < 100 or BngBlast.may_flash()) and not ActJuice.calm:
			b.lamp = OmniLight3D.new()
			b.lamp.light_color = Color(BngKinds.RAMPS.fire[2])
			b.lamp.omni_range = size * 5.0
			b.lamp.position.y = size * 0.6
			b.add_child(b.lamp)
		b._throw_bits(size, words.get("floor", place.y if of.has("floor") else -INF))
		if of.has("scorch"):
			Mark.lay(world, Vector3(place.x, words.get("floor", place.y), place.z), size * of.scorch * 1.3)
	b._show()
	return b


## The same bits as in the flat world (BngStorm.BURSTS), thrown to all sides. The screen card works out where each one is.
func _throw_bits(size: float, floor_: float) -> void:
	var rows: Array = BngStorm.BURSTS.get(kind, [])
	var many := 0
	for w: Array in rows:
		many += ceili(w[1] * (0.5 if ActJuice.calm else 1.0))
	if many == 0:
		return
	var k := size / float(BngKinds.ALL[kind].size)         # metres for a px of the flat world
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = many
	var i := 0
	for w: Array in rows:
		var n := ceili(w[1] * (0.5 if ActJuice.calm else 1.0))
		for j in n:
			var a := deg_to_rad(lerpf(w[4], w[5], (j + _dice.randf()) / n))
			var way := Vector3(cos(a), -sin(a), 0.0).rotated(Vector3.UP, _dice.randf_range(0.0, PI))
			var speed := way * _dice.randf_range(w[2], w[3]) * k
			mm.set_instance_transform(i, Transform3D(Basis(speed, Vector3.ZERO, Vector3.ZERO), way * size * (0.12 if w[6] == "" else 0.7)))
			mm.set_instance_color(i, Color(w[6]) if w[6] != "" else Color(1, 1, 1, 0))
			mm.set_instance_custom_data(i, Color(BngStorm.NAMES.find(w[0]), _dice.randf(), _dice.randf_range(-0.03, 0.03), _dice.randf_range(0.6, 1.0)))
			i += 1
	bits = MultiMeshInstance3D.new()
	bits.multimesh = mm
	bits.custom_aabb = AABB(Vector3(-5, -5, -5) * size, Vector3(10, 10, 10) * size)
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/bang/bng_board_bits.gdshader")
	m.render_priority = 2
	m.set_shader_parameter("sheet", load("res://kit/bang/sheets/bits_painted.webp"))
	m.set_shader_parameter("rows", float(BngStorm.NAMES.size()))
	m.set_shader_parameter("turns", float(BngBits.TURNS))
	m.set_shader_parameter("fall", BngStorm.FALL * k)
	m.set_shader_parameter("ground", maxf(floor_, -1e6))
	m.set_shader_parameter("side", k * 9.0)
	m.set_shader_parameter("ball", size)
	m.set_shader_parameter("life", float(sheet.length()))
	m.set_shader_parameter("embers", _paint.get_shader_parameter("fire"))
	bits.material_override = m
	add_child(bits)


func _physics_process(_delta: float) -> void:
	if sheet == null:
		return queue_free()
	if not ActStep.running():
		return
	step += 1
	if sheet.frame_at(step).x < 0.0:
		return queue_free()
	_show()


func _show() -> void:
	_paint.set_shader_parameter("at", BngBlast.numbers(sheet, BngBlast.seen(sheet, step), number))
	if bits != null:
		(bits.material_override as ShaderMaterial).set_shader_parameter("now", float(step))
	if lamp != null:                               # the fire goes on glowing after the flash
		lamp.light_energy = BngBlast.LIT[step] * 6.0 if step < 6 else 2.0 * maxf(1.0 - step / 50.0, 0.0)


## Soot that lies on a flat floor, with embers in it that go out. The oldest goes when there are too many.
class Mark extends MeshInstance3D:
	var _t: int = 0
	var _ink := ShaderMaterial.new()

	static func lay(world: Node3D, place: Vector3, half: float) -> void:
		var m := Mark.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.0, 2.0) * half
		m.mesh = plane
		m._ink.shader = load("res://kit/bang/bng_board_mark.gdshader")
		m._ink.set_shader_parameter("grain", BngCloud.grain())
		m._ink.set_shader_parameter("other", BngBoard._dice.randf())
		m.material_override = m._ink
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = place + Vector3(0, 0.01 + 0.002 * (BngBoard._marks.size() % 5), 0)
		m.rotation.y = BngBoard._dice.randf() * TAU
		world.add_child(m)
		BngBoard._marks.append(m)
		if BngBoard._marks.size() > MARKS:
			BngBoard._marks.pop_front().queue_free()

	func _exit_tree() -> void:
		BngBoard._marks.erase(self)

	func _physics_process(_delta: float) -> void:
		if ActStep.running():
			_t += 1
			_ink.set_shader_parameter("now", float(_t))
			if _t > STAYS:
				queue_free()
