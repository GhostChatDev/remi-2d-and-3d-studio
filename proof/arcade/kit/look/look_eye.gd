class_name LookEye
extends Node
## Small cameras that follow one actor and see what the player sees, the body alone, the foe alone and the effects alone.
## They use the layers of CanvasItem.visibility_layer, so the game itself is not changed and looks the same.
##   var eye := LookEye.on(actor); tree.root.add_child(eye); await eye.fit()
##   ... each step:  eye.follow(); await RenderingServer.frame_post_draw; shot = eye.shoot()
## Actor: a node in group "look", see "Motion viewer" in CONTRACT.md. Needs a screen.

const BODY: int = 1 << 16
const FOE: int = 1 << 17
const SMEAR: int = 1 << 18
const ABOVE: int = 1 << 19             # what the nodes above them draw themselves
const ALL: int = 0xffffffff
const TALL: float = 160.0              # px of the picture a body gets at most; a bigger one is seen smaller
const ACROSS: float = 5.4              # body heights that fit into the picture
const UPRIGHT: float = 3.4
const FLOOR: float = 0.70              # how far down in the picture the feet are

var actor: Node
var body: CanvasItem
var zoom: float = 1.0                  # px of the picture for a px of the world
var size: Vector2i = Vector2i(512, 512)
var origin: Vector2 = Vector2(256, 384)        # where the root of the body lies in each picture
var foes: Array[CanvasItem] = []
var _whole: SubViewport
var _body: SubViewport
var _foe: SubViewport
var _rest: SubViewport                 # everything but body and foe, or only the smear when the actor names it
var _above: SubViewport                # null when nobody above the body draws
var _smear: CanvasItem
var _plate: Image                      # the empty place before the move
var _plate_at: Vector2                 # world px of its left upper corner
var _root: Vector2


static func on(who: Node) -> LookEye:
	var e := LookEye.new()
	e.actor = who
	e.body = who.look_body() if who.has_method("look_body") else who as CanvasItem
	e._smear = who.look_smear() if who.has_method("look_smear") else null
	return e


func _ready() -> void:
	_find_foes()
	_mark(body, BODY)
	for f in foes:
		_mark(f, FOE)
	if _smear != null:
		_mark(_smear, SMEAR)
	_whole = _view(ALL, false)
	_body = _view(BODY, true)
	_foe = _view(FOE, true)
	_rest = _view(SMEAR if _smear != null else ALL & ~BODY & ~FOE & ~ABOVE, _smear != null)
	_above = _view(ABOVE, true)


## The foes: group "look_foe", and whoever the action kit knows as somebody to hit.
func _find_foes() -> void:
	for n in get_tree().get_nodes_in_group("look_foe"):
		if n is CanvasItem:
			foes.append(n)
	var boxes := LookEye.kit_class("ActBox")
	if boxes != null and foes.is_empty():
		for b: Node in boxes.get("all"):
			var who: Variant = b.get("body")
			if b.get("team") == 1 and who is CanvasItem and who != body and who != actor:
				foes.append(who)


## A class of another kit if this project has it, else null. The viewer itself needs no other kit.
static func kit_class(id: String) -> GDScript:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == id:
			return load(c.path)
	return null


## `item` and what hangs on it are drawn only for eyes with this layer (and for the game). Everybody above must let it through,
## so an eye also sees what they draw: a background in the main scene. _alone() takes that away.
func _mark(item: CanvasItem, layer: int) -> void:
	var up := item.get_parent()
	while up != null:
		if up is CanvasItem:
			(up as CanvasItem).visibility_layer |= layer | ABOVE
		up = up.get_parent()
	for n: Node in [item] + item.find_children("*", "CanvasItem", true, false):
		(n as CanvasItem).visibility_layer = layer


func _view(mask: int, clear: bool) -> SubViewport:
	var from := body.get_viewport()
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = clear
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = from.canvas_item_default_texture_filter
	v.snap_2d_transforms_to_pixel = from.snap_2d_transforms_to_pixel
	v.canvas_cull_mask = mask
	v.world_2d = body.get_world_2d()
	add_child(v)
	return v


## The place between the feet, on whole px of the picture.
func root_place() -> Vector2:
	var at: Vector2 = body.global_position if body is Node2D else actor.look_points().feet
	return (at * zoom).round() / zoom


func _eyes() -> Array[SubViewport]:
	var all: Array[SubViewport] = [_whole, _body, _foe, _rest]
	if _above != null:
		all.append(_above)
	return all


func follow() -> void:
	_root = root_place()
	for v in _eyes():
		v.canvas_transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin - _root * zoom)


## Measures the body, sets the size of the picture after it and photographs the empty place. The actor stands at rest.
## False: look_body() draws nothing.
func fit() -> bool:
	zoom = 0.25
	follow()
	await _drawn()
	if _picture(_above).is_invisible():
		_above.queue_free()
		_above = null
	var used := _alone(_body).get_used_rect()
	if not used.has_area():
		return false
	var tall := maxf((origin.y - used.position.y) / zoom, 12.0)
	zoom = minf(1.0, TALL / tall)
	size = Vector2i(Vector2(ACROSS, UPRIGHT) * tall * zoom / 2.0) * 2
	origin = Vector2(size.x / 2.0, roundf(size.y * FLOOR))
	for v in _eyes():
		v.size = size
	if _smear == null:
		var wide := size
		_rest.size = Vector2i(mini(size.x * 4, 4096), mini(size.y * 2, 4096))
		origin += Vector2((_rest.size - wide) / 2)
		follow()
		await _drawn()
		_plate = _rest.get_texture().get_image()
		_plate.convert(Image.FORMAT_RGBA8)
		_plate_at = _root - origin / zoom
		origin -= Vector2((_rest.size - wide) / 2)
		_rest.size = wide
	follow()
	await _drawn()
	return true


func _drawn() -> void:
	for i in 2:
		await RenderingServer.frame_post_draw


## The pictures of this step. Phase, freeze and points are asked from the actor.
func shoot() -> LookShot:
	var s := LookShot.new()
	var slid: Vector2 = actor.look_camera() if actor.has_method("look_camera") else Vector2.ZERO
	s.root = _root - slid
	s.whole = _picture(_whole)
	s.body = _alone(_body)
	s.foe = _alone(_foe) if not foes.is_empty() else null
	s.smear = _alone(_rest) if _smear != null else _only_new(_picture(_rest))
	for id: String in actor.look_points():
		s.points[id] = actor.look_points()[id] - slid
	s.phase = LookEye.phase_of(actor)
	s.frozen = LookEye.frozen(actor)
	s.frame = actor.look_frame() if actor.has_method("look_frame") else ""
	return s


func _picture(v: SubViewport) -> Image:
	var i := v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	return i


func _alone(v: SubViewport) -> Image:
	var i := _picture(v)
	if _above == null:
		return i
	var a := i.get_data().to_int32_array()
	var b := _picture(_above).get_data().to_int32_array()
	for k in a.size():
		if a[k] == b[k]:
			a[k] = 0
	return Image.create_from_data(i.get_width(), i.get_height(), false, Image.FORMAT_RGBA8, a.to_byte_array())


## What was not there before the move: takes the empty place away.
func _only_new(now: Image) -> Image:
	var out := now.duplicate() as Image
	var corner := Vector2i(((_root - origin / zoom - _plate_at) * zoom).round())
	var before := _plate.get_region(Rect2i(corner, size)) if Rect2i(Vector2i.ZERO, _plate.get_size()).encloses(Rect2i(corner, size)) else null
	if before == null:                 # ran out of the photographed place
		out.fill(Color.TRANSPARENT)
		return out
	var a := now.get_data()
	var b := before.get_data()
	if a == b:
		out.fill(Color.TRANSPARENT)
		return out
	for k in range(0, a.size(), 4):
		if absi(a[k] - b[k]) < 28 and absi(a[k + 1] - b[k + 1]) < 28 and absi(a[k + 2] - b[k + 2]) < 28:
			a[k + 3] = 0
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, a)


static func phase_of(who: Node) -> String:
	if who.has_method("look_phase"):
		return who.look_phase()
	var s: Dictionary = who.state() if who.has_method("state") else {}
	return "loop" if s.get("attack", "?") is String and s.get("attack", "?") == "" and s.phase != "stun" else s.get("phase", "")      # a dash and a jump are no strike


## Does the move still go on, although no strike is seen?
static func busy(who: Node) -> bool:
	return who.look_busy() if who.has_method("look_busy") else who.has_method("state") and not who.state().get("phase", "loop") in ["loop", ""]


static func frozen(who: Node) -> bool:
	if who.has_method("look_frozen"):
		return who.look_frozen()
	var clock := LookEye.kit_class("ActStep")
	return clock != null and not clock.call("running")
