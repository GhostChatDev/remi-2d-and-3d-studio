class_name PntBody
extends Node2D
## A painted figure in the picture of a game: it stands with its feet at this node, takes a pose, and draws itself.
##   var b := PntBody.new(); b.dress(PntFigure.open("res://game/art/kesra"), 240.0); add_child(b)
##   b.show_pose(numbers, "calm", 1.0)          PntSkin does this for actors; portraits, sheets and tools use it directly
##   b.light(Color("#fff0de"), Color("#8fd8ff"), Vector2(0.85, -0.5))
## Inside, the body is turned as a true body and painted anew in every picture, so a chest that turns shows its other side and an arm that comes near gets larger.

const ROOM := Rect2(-1.36, -2.20, 3.08, 2.70)    # what of the world round his feet he can fill, in body heights, y down; test_pnt_skin measures it
const ROOM_FOE := Rect2(-1.25, -1.75, 2.95, 2.20)   # with a spear or a maul
const SHARP: float = 1.5                   # px a fine figure is painted with, for each px he is shown with
const SHARP_FOE: float = 1.0               # the same for foes and on weak machines
const MOST: int = 1600                     # px of his picture at most
const PLATE_FAN: Vector2 = Vector2(68, 184)       # degrees, 0 is where he looks: the plates that fly off share this fan
const PLATE_SPEED: Vector2 = Vector2(0.066, 0.092)  # body heights in a step
const PLATE_FALL: float = 0.0085           # body heights in a step, each step more
const PLATE_SPIN: float = 0.30             # radians in a step
const RIM: float = 0.0125                  # body heights: the light along his outline
const BLINK_STEPS: int = 9
const SMALL_FACE: Vector2 = Vector2(300, 380)      # px: under the first the face is drawn with few clear lines, over the second it is only painted

## mood -> weights of the shapes of the face, and where the eyes go (up, side)
const FACES: Dictionary = {
	"calm": {}, "effort": {"effort": 1.3}, "hurt": {"effort": 1.0, "worry": 0.9, "blink": 0.2, "talk": 0.55}, "glad": {"smile": 1.0, "blink": 0.05, "talk": 0.15},
	"worried": {"worry": 1.6, "wide": 0.35}, "talking": {"talk": 0.5}, "sad": {"worry": 1.4, "blink": 0.34}, "angry": {"effort": 1.5, "wide": 0.2}, "surprised": {"wide": 1.5, "talk": 0.8}, "shout": {"effort": 0.8, "talk": 1.2}, "sleep": {"blink": 1.0},
}
## The same faces as few lines, for a face that is seen small. near, far: how far the eyes are open. Lengths in thousandths of a body height.
const LINES: Dictionary = {
	"": {"near": 1.0, "far": 1.0, "brow": 0.0, "inner": 0.0, "fat": 0.0, "ends": 1.0, "open": 0.0, "wide": 0.0, "teeth": 0.0},
	"effort": {"near": 0.66, "far": 0.66, "brow": -4.5, "inner": -4.5, "fat": 0.35, "ends": -1.5, "open": 6.0, "wide": 0.10, "teeth": 1.0},
	"hurt": {"near": 0.0, "far": 0.55, "brow": -3.0, "inner": 4.0, "fat": 0.3, "ends": -3.5, "open": 9.0, "wide": 0.15, "teeth": 1.0},
	"glad": {"near": 0.72, "far": 0.72, "brow": 2.5, "ends": 6.0, "open": 7.0, "wide": 0.18},
	"worried": {"near": 1.08, "far": 1.08, "brow": 2.0, "inner": 5.5, "ends": -2.4, "wide": -0.16},
	"talking": {"ends": 1.5, "open": 6.0, "wide": -0.05},
	"sad": {"near": 0.62, "far": 0.62, "inner": 5.0, "ends": -3.5, "wide": -0.1},
	"angry": {"near": 0.74, "far": 0.74, "brow": -5.0, "inner": -6.0, "fat": 0.4, "ends": -4.0},
	"surprised": {"near": 1.3, "far": 1.3, "brow": 6.0, "open": 11.0, "wide": -0.3},
	"shout": {"near": 0.72, "far": 0.72, "brow": -4.0, "inner": -5.0, "fat": 0.35, "ends": -1.0, "open": 15.0, "wide": 0.05},
	"sleep": {"near": 0.0, "far": 0.0},
}

## Draws the picture of the inner view. No Sprite2D on purpose: who copies sprites (FxGhosts) would copy a picture that goes on moving.
class Paper:
	extends Node2D
	var texture: Texture2D

	func _draw() -> void:
		if texture != null:
			draw_texture(texture, Vector2.ZERO)


static var weak: bool = false              # for the whole game: smaller pictures, no last pass of the brush. PntSkin.weak() sets it

var fig: PntFigure
var solve: PntSolve
var cloth: PntCloth
var tall: float = 240.0
var facing: float = 1.0
var sharp: float = 1.0                     # more for close shots: 2 = made for twice the size
var room: Rect2 = ROOM
var fine: bool = true                      # set before dress(): painted half as large again, so his edges are clean; false: foes, it saves half the memory
var cut: Rect2 = Rect2()                  # set before dress(): only this part of him, for a portrait; body heights round his feet, y down
var drawn: float = -1.0                    # how much eyes, brows and mouth are drawn over the paint, 0 to 1; -1: as his size asks for
var mood: String = "calm"
var talks: bool = false
var blinks: bool = true
var gaze: Vector2 = Vector2.ZERO           # -1 to 1: where the eyes look, ahead and up
var steps: int = 0
var plates_gone: Dictionary = {}           # bone -> steps since it flew off
var view: SubViewport
var _plate_points: Dictionary = {}
var paper: Paper
var _skeleton: Skeleton3D
var _face: MeshInstance3D
var _paint: ShaderMaterial
var _paint_face: ShaderMaterial
var _line: ShaderMaterial
var _show: ShaderMaterial
var _key: Vector3 = Vector3(0.45, 0.66, 0.78)
var _rim: Vector3 = Vector3(-0.75, 0.45, 0.1)
var _now_face: Dictionary = {}
var _now_lines: Dictionary = {}
var _camera: Camera3D
var _px: float = 0.0
var _nth: int = 0
static var _count: int = 0                 # they don't all blink at once


func dress(of: PntFigure, how_tall: float) -> void:
	fig = of
	tall = how_tall
	solve = PntSolve.new(of)
	cloth = PntCloth.new(of)
	_nth = _count
	_count += 1
	if cut.has_area():
		room = cut
	elif of.kind == "flitter":
		room = Rect2(-1.3, -1.85, 2.6, 2.3)
	elif of.kind != "person":
		room = Rect2(-1.25, -1.45, 2.5, 1.85)
	elif not of.id.has("weapon"):
		room = Rect2(-0.75, -1.35, 1.5, 1.55)
	elif of.marks.get("holds", "oar") != "oar":
		room = ROOM_FOE
	view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.disable_3d = false
	view.handle_input_locally = false
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	view.msaa_3d = Viewport.MSAA_2X
	view.positional_shadow_atlas_size = 0
	add_child(view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_FRUSTUM
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.near = 1.0
	_camera.far = 6.0
	_camera.position = Vector3(room.get_center().x, 0, 0)
	view.add_child(_camera)
	_skeleton = Skeleton3D.new()
	view.add_child(_skeleton)
	var skin := Skin.new()
	for i in of.names.size():
		_skeleton.add_bone(of.names[i].replace(":", "_"))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -of.at[i]))
	_paint = ShaderMaterial.new()
	_paint.shader = preload("pnt_skin.gdshader")
	_paint.set_shader_parameter("paint", of.paint)
	_line = ShaderMaterial.new()
	_line.shader = preload("pnt_line.gdshader")
	_line.set_shader_parameter("paint", of.paint)
	_paint.next_pass = _line
	for m: ArrayMesh in [of.face, of.body]:
		if m == null:
			continue
		var node := MeshInstance3D.new()
		node.mesh = m
		node.skin = skin
		node.material_override = _paint
		node.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
		_skeleton.add_child(node)
		node.skeleton = NodePath("..")
		if m == of.face:
			_face = node
			_paint_face = _paint.duplicate()
			_paint_face.next_pass = _line
			_paint_face.set_shader_parameter("open_face", 0.28)
			_paint_face.set_shader_parameter("rim_power", 0.10)
			node.material_override = _paint_face
			_draw_face()
	paper = Paper.new()
	paper.name = "painted"
	paper.texture = view.get_texture()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_show = ShaderMaterial.new()
	_show.shader = preload("pnt_show.gdshader")
	_show.set_shader_parameter("brush", 0.0 if weak else 1.0)
	_show.set_shader_parameter("seed", float(_nth * 31 % 97))
	paper.material = _show
	add_child(paper)
	_measure()
	light(Color("#fff1dc"), Color("#9fdcff"), Vector2(-0.8, -0.45))
	show_pose(PntPose.rest(), "calm", 1.0)


## Bytes on the graphics card for this one figure, without its paint, which all of its kind share: the picture, its depth, and both for each look at an edge.
func memory() -> int:
	return view.size.x * view.size.y * 4 * 2 * (1 + (4 if view.msaa_3d == Viewport.MSAA_4X else 2))


## What the drawn face must know of him: where his eyes and his mouth are, and their colours.
func _draw_face() -> void:
	var e: Vector3 = fig.at[fig.id.eye_l]
	var m: Array = fig.marks.mouth
	var c: Dictionary = fig.marks.get("face", {})
	_paint_face.set_shader_parameter("eye_at", e)
	_paint_face.set_shader_parameter("mouth_at", Vector3(float(c.get("wide", 0.016)), m[1], m[2]))
	for k: String in ["iris", "lips", "hair", "skin"]:
		if c.has(k):
			var to := Color(c[k])
			_paint_face.set_shader_parameter(k, Vector3(to.r, to.g, to.b))


## The size of the inner picture follows the size he is shown with.
func _measure() -> void:
	var px := clampf(tall * sharp * (SHARP_FOE * 0.6 if weak else (SHARP if fine else SHARP_FOE)), 40.0, MOST / maxf(room.size.x, room.size.y))
	if is_equal_approx(px, _px):
		return
	_px = px
	view.size = Vector2i((room.size * px).ceil())
	if paper != null:
		paper.queue_redraw()
	var real := Vector2(view.size) / px
	var k := _camera.near / PntSolve.NEAR
	_camera.position = Vector3(room.position.x + real.x * 0.5, PntSolve.EYE, PntSolve.NEAR)
	_camera.size = real.x * k
	_camera.frustum_offset = Vector2(0, (-(room.position.y + real.y * 0.5) - PntSolve.EYE) * k)
	paper.scale = Vector2.ONE * tall / px
	paper.position = room.position * tall
	var little := 1.0 - smoothstep(SMALL_FACE.x, SMALL_FACE.y, tall * sharp) if drawn < 0.0 else drawn
	if _paint_face != null:
		_paint_face.set_shader_parameter("small", little)
		_paint_face.set_shader_parameter("px", 1.0 / px)
	_show.set_shader_parameter("clear", little)
	_show.set_shader_parameter("rim_wide", clampf(px * RIM, 1.6, 9.0))
	_line.set_shader_parameter("thick", clampf(1.15 / px, 0.0036, 0.0085))


## key: colour of the light of the place. rim: colour of the light behind him. way: where the rim comes from, y down as in the picture; the warm light comes from the other side.
func light(key: Color, rim: Color, way: Vector2 = Vector2(-0.8, -0.45), shade: Color = Color(0, 0, 0, 0)) -> void:
	_rim = Vector3(way.x, -way.y, 0.05).normalized()
	_key = Vector3(-signf(way.x) * 0.5 if way.x != 0.0 else 0.4, 0.62, 0.86).normalized()
	_both("key_colour", Vector3(key.r, key.g, key.b))
	_both("rim_colour", Vector3(rim.r, rim.g, rim.b))
	_show.set_shader_parameter("rim_colour", Vector3(rim.r, rim.g, rim.b))
	_show.set_shader_parameter("key_colour", Vector3(key.r, key.g, key.b))
	var s := shade if shade.a > 0.0 else Color(0.62, 0.60, 0.86).lerp(rim, 0.18)
	_both("shade_colour", Vector3(s.r, s.g, s.b))
	_turn_light()


## The figure is mirrored when it looks left, its light is not.
func _turn_light() -> void:
	var m := Vector3(facing, 1, 1)
	_both("key_way", _key * m)
	_both("rim_way", _rim * m)
	_line.set_shader_parameter("key_way", _key * m)
	_show.set_shader_parameter("rim_way", Vector2(_rim.x * facing, -_rim.y).normalized())


func _both(word: String, to: Variant) -> void:
	_paint.set_shader_parameter(word, to)
	if _paint_face != null:
		_paint_face.set_shader_parameter(word, to)


## Out of the shade by so much, 0 to 1: for who gives light himself.
func lift(k: float) -> void:
	_both("open_face", k)


func flash(c: Color) -> void:
	_show.set_shader_parameter("flash", c)


func ash(part: float) -> void:
	_show.set_shader_parameter("ash", part)


## The room laid over him, white: as painted. Night, fire, under water.
func tone(c: Color) -> void:
	_show.set_shader_parameter("tone", c)


## One step of time for what lives by itself: breath of cloth and hair, blinking, the mouth.
func live(feet: Vector2, wind: Vector2) -> void:
	steps += 1
	cloth.step(solve, feet / tall, facing, wind)
	for b: String in plates_gone:
		plates_gone[b] += 1


## The numbers of PntPose. faces soften into each other; `quick` 1: at once.
func show_pose(p: PackedFloat32Array, face_: String, quick: float = 0.3) -> void:
	if fig.kind == "person":
		solve.pose(p)
	mood = face_
	redraw(quick)


## After solve.pose() or the like: cloth, bones, face.
func redraw(quick: float = 0.3) -> void:
	cloth.lay(solve)
	_fly_plates()
	_bones()
	_look(quick)


func turn_to(way: float) -> void:
	if way != facing:
		facing = way
		_turn_light()
	paper.scale.x = absf(paper.scale.x) * facing
	paper.position.x = room.position.x * tall * facing


func _bones() -> void:
	for i in fig.names.size():
		var k := solve.size[i]
		_skeleton.set_bone_pose(i, Transform3D(solve.turn[i].scaled(Vector3.ONE * k) if k != 1.0 else solve.turn[i], solve.spot[i]))


func _look(quick: float) -> void:
	if _face == null:
		return
	var goal: Dictionary = FACES.get(mood, {})
	var blink := 0.0
	if blinks and mood != "effort":
		var t := (steps + _nth * 67 % 151) % 211
		if t < BLINK_STEPS:
			blink = sin(PI * (t + 0.5) / BLINK_STEPS)
	# one eye shut: the painted lids close over both, and the open one is drawn on top
	var shut := smoothstep(0.15, 0.0, _now_lines.get("near", 1.0)) if float(_paint_face.get_shader_parameter("small")) > 0.9 else 0.0
	for i in fig.shapes.size():
		var s: String = fig.shapes[i]
		var to: float = goal.get(s, 0.0)
		if talks and s == "talk":
			to = maxf(to, 0.42 + 0.42 * sin(steps * 0.47) * sin(steps * 0.171 + 1.0))
		var now: float = lerpf(_now_face.get(s, 0.0), to, quick)
		_now_face[s] = now
		_face.set_blend_shape_value(i, clampf(maxf(maxf(now, blink), shut), 0.0, 1.0) if s == "blink" else clampf(now, 0.0, 1.6))
	for e: String in ["eye_l", "eye_r"]:
		var b: int = fig.id[e]
		_skeleton.set_bone_pose(b, Transform3D(solve.turn[b] * Basis(Vector3.UP, gaze.x * -0.35) * Basis(Vector3.RIGHT, -gaze.y * 0.3), solve.spot[b]))
	var usual: Dictionary = LINES[""]
	var want: Dictionary = LINES.get(mood, usual)
	for k: String in usual:
		var to: float = want.get(k, usual[k])
		if talks and k == "open":
			to = maxf(to * 0.5, 10.0 * _now_face.get("talk", 0.0) - 2.0)
		_now_lines[k] = lerpf(_now_lines.get(k, usual[k]), to, quick)
	var n := _now_lines
	var wide_open := float(fig.marks.get("face", {}).get("open", 0.9))
	var h: int = fig.id.head
	var head := Transform3D(solve.turn[h].scaled(Vector3.ONE * solve.size[h]), solve.spot[h]) * Transform3D(Basis.IDENTITY, -fig.at[h])
	_paint_face.set_shader_parameter("head_back", head.affine_inverse())
	_paint_face.set_shader_parameter("lid", Vector4(n.near * wide_open * (1.0 - blink), n.far * wide_open * (1.0 - blink), gaze.x, gaze.y))
	_paint_face.set_shader_parameter("brow", Vector3(n.brow * 0.001, n.inner * 0.001, n.fat))
	_paint_face.set_shader_parameter("mouth", Vector4(n.ends * 0.001, n.open * 0.001, n.wide, n.teeth))
	var at := PntSolve.seen(solve.carried("head", Vector3(0, fig.marks.eye[1] - 0.015, fig.marks.eye[2])))
	_show.set_shader_parameter("face", Vector3((at.x - room.position.x) / room.size.x, (at.y - room.position.y) / room.size.y, 0.075 / room.size.y))


## A plate that was knocked off goes its own way: all together a fan, away from the blow, that comes from ahead. It turns, falls on the floor with its lowest corner,
## leaps once, lies there for a moment and fades.
func _fly_plates() -> void:
	var nth := 0
	for b: String in fig.plates:
		nth += 1
		if not plates_gone.has(b):
			continue
		var i: int = fig.id[b]
		var t: float = plates_gone[b]
		var h := fposmod(nth * 0.618, 1.0)
		var way := deg_to_rad(PLATE_FAN.x + (PLATE_FAN.y - PLATE_FAN.x) * (nth - 0.5) / fig.plates.size())
		var speed := lerpf(PLATE_SPEED.x, PLATE_SPEED.y, h)
		var v := Vector3(cos(way) * speed, maxf(sin(way), 0.0) * speed + 0.028, (h - 0.5) * 0.04)
		var axis := Vector3(h - 0.5, 0.35, 1.0 - h * 0.6).normalized()
		var spin := PLATE_SPIN * (0.7 + 0.6 * h) * (-1.0 if cos(way) < 0.0 else 1.0)
		var from := solve.spot[i]
		var turned := solve.turn[i]
		var low := 0.05
		# when it meets the floor: the higher it was and the quicker it rose, the later
		var ground := (v.y + sqrt(v.y * v.y + 2.0 * PLATE_FALL * maxf(from.y - low, 0.0))) / PLATE_FALL
		var again := 2.0 * v.y * 0.32 / PLATE_FALL + 7.0
		var far := from.x + v.x * (ground + 0.35 * again)
		var free := absf((room.position.x + 0.14 if v.x < 0.0 else room.end.x - 0.14) - from.x)      # his picture ends there
		var air := minf(t, ground)
		var place := from + v * air - Vector3(0, 0.5 * PLATE_FALL * air * air, 0)
		var turn := spin * air
		if t > ground:                             # one small leap, then it lies
			var u := minf((t - ground) / again, 1.0)
			place += Vector3(v.x, 0, v.z) * 0.35 * again * u
			place.y = low + 0.07 * 4.0 * u * (1.0 - u)
			turn += spin * again * 0.4 * u
		if absf(far - from.x) > free:              # so it starts as quickly, and the air brakes it
			var gone := absf(place.x - from.x) / free
			place.x = from.x + signf(v.x) * free * gone / pow(1.0 + pow(gone, 3.0), 1.0 / 3.0)
		var now := Basis(axis, turn) * turned
		if t > ground:                             # and comes to lie flat
			var flat := Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, h * TAU)
			now = Basis(now.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), smoothstep(0.3, 1.0, (t - ground) / again)))
		solve.turn[i] = now
		solve.spot[i] = place
		var deepest := INF
		for q: Vector3 in _corners(b):
			deepest = minf(deepest, (now * q).y)
		solve.spot[i].y = maxf(place.y, PntSolve.floor_at(place.z) - deepest)
		solve.size[i] = maxf(1.0 - smoothstep(ground + again + 6.0, ground + again + 22.0, t), 0.001)


## The points of a plate, from its own middle.
func _corners(b: String) -> PackedVector3Array:
	if not _plate_points.has(b):
		var i: int = fig.id[b]
		var got := PackedVector3Array()
		var points: PackedVector3Array = fig.body.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = fig.body.surface_get_arrays(0)[Mesh.ARRAY_BONES]
		for n in points.size():
			if bones[n * 4] == i:
				got.append(points[n] - fig.at[i])
		_plate_points[b] = got
	return _plate_points[b]


func plates_off() -> void:
	for b: String in fig.plates:
		if not plates_gone.has(b):
			plates_gone[b] = 0


func plates_on() -> void:
	plates_gone.clear()


## Where a bone is in the world.
func world_of(bone: String, rest: Variant = null) -> Vector2:
	var p := solve.place(bone) if rest == null else solve.carried(bone, rest)
	return global_position + PntSolve.seen(p) * tall * Vector2(facing, 1)
