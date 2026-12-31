class_name GameFinish
extends RefCounted
## The look "finished" (GameData.LOOK), beside the drawn one of toon.gd: a model as in an animated film.
## A piece with pictures keeps its own material as it is in the GLB: colour, normal, roughness, metal, shade (AO), alpha. The simple bodies of this start have
## no pictures, only a colour for each piece: they get what the piece is made of from its name (KINDS), and become three meshes, so a phone draws them quickly.
##   GameFinish.on()                 is it chosen
##   GameFinish.dress(node, paint)   everything below it
##   GameFinish.light(sun, sky, by)  key, rim, fill, what metal mirrors, tone mapping

const BODY: int = 4                    # layer 3, beside layer 1: rim and fill shine on whoever moves, not on the land
const MOST: int = 32                   # pieces in one table
const PLAIN: Vector2 = Vector2(0.9, 0.0)     # rough, metal: what our tools write when nobody said anything
## Words in the name of a piece -> rough, metal. The first that fits.
const KINDS: Array[Array] = [
	["steel", 0.26, 1.0], ["iron", 0.42, 1.0], ["gold", 0.28, 1.0], ["brass", 0.34, 1.0], ["metal", 0.34, 1.0], ["glass", 0.06, 0.0],
	["belt", 0.46, 0.0], ["boots", 0.44, 0.0], ["leather", 0.48, 0.0], ["strap", 0.48, 0.0], ["glove", 0.5, 0.0], ["wrap", 0.62, 0.0],
	["hair", 0.40, 0.0], ["wood", 0.62, 0.0], ["stone", 0.85, 0.0], ["skin", 0.50, 0.0], ["face", 0.50, 0.0]]
const FLAT: Array[String] = ["glint", "glow"]              # shines by itself: the window in an eye, a lamp
const SKIN_SHADE := Color(0.16, 0.03, 0.015)               # light that has gone through skin

## How strong each light is. true: the renderer of web and phone (gl_compatibility). It turns the sun, which has a shadow, and all other light into what the
## screen shows each for itself and adds them after that: 0.25 and 0.25 look like 1.1 together. So its numbers are smaller; the picture is the same.
const STRONG: Dictionary = {
	true: {"key": 0.46, "rim": 1.5, "fill": 0.05, "round": 0.26, "even": 0.12, "seen": 1.55},
	false: {"key": 0.95, "rim": 1.1, "fill": 0.14, "round": 0.30, "even": 0.15, "seen": 1.25}}

static var _made: Dictionary = {}
static var _joined: Dictionary = {}


static func on() -> bool:
	return GameData.LOOK == "finished"


static func dress(node: Node, paint: Dictionary = {}) -> void:
	var groups := {}
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		if m.is_queued_for_deletion() or m.mesh == null:
			continue
		if m.has_meta("pieces"):
			m.material_override = _table(m.get_meta("pieces"), m.get_meta("kind"), paint)
			continue
		m.layers |= BODY
		if _has_pictures(m.mesh):
			_keep(m, paint)
		else:
			(groups.get_or_add([m.get_parent(), m.skeleton, m.skin], []) as Array).append(m)
	for key: Array in groups:
		_join(groups[key], paint)


static func _has_pictures(mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		var was := mesh.surface_get_material(i)
		if was is ShaderMaterial:
			return true
		if was is BaseMaterial3D:
			for slot in BaseMaterial3D.TEXTURE_MAX:
				if (was as BaseMaterial3D).get_texture(slot) != null:
					return true
	return false


## Its own material, untouched. Only skin lets some light through, and other colours are laid over its picture if somebody asks for them.
static func _keep(m: MeshInstance3D, paint: Dictionary) -> void:
	for i in m.mesh.get_surface_count():
		var was := m.mesh.surface_get_material(i) as BaseMaterial3D
		if was == null or not (paint.has(was.resource_name) or _is_skin(was.resource_name)):
			m.set_surface_override_material(i, null)
			continue
		var own := was.duplicate() as BaseMaterial3D
		if paint.has(was.resource_name):
			own.albedo_color = paint[was.resource_name]
		if _is_skin(was.resource_name):
			_warm(own)
		m.set_surface_override_material(i, own)


static func _is_skin(what: String) -> bool:
	return "skin" in what or what == "face"


## The shaded side of skin goes warm and red, not grey: light bends round it, and some comes through.
static func _warm(m: BaseMaterial3D) -> void:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.backlight_enabled = true
	m.backlight = SKIN_SHADE


## What a piece without pictures is made of: rough, metal.
static func made_of(what: String, own: Vector2 = PLAIN) -> Vector2:
	if not own.is_equal_approx(PLAIN):
		return own                       # the model says it itself
	if what in GameToon.EYES:
		return Vector2(0.12 if what in ["white", "iris", "iris_dark", "iris_light", "pupil"] else 0.7, 0.0)
	for kind in KINDS:
		if kind[0] in what:
			return Vector2(kind[1], kind[2])
	return Vector2(0.82, 0.0)            # cloth


static func _kind(what: String) -> String:
	return "flat" if FLAT.any(func(f: String) -> bool: return f in what) else "skin" if _is_skin(what) else "rest"


## All plain pieces on the same bones become one mesh for each kind; every corner points into a table of colours.
static func _join(all: Array, paint: Dictionary) -> void:
	var first: MeshInstance3D = all[0]
	var key := "+".join(all.map(func(m: MeshInstance3D) -> String: return str(m.mesh.get_instance_id())))
	if not _joined.has(key):
		var parts := {}
		for m: MeshInstance3D in all:
			for i in m.mesh.get_surface_count():
				var was := m.mesh.surface_get_material(i) as BaseMaterial3D
				var what := was.resource_name if was != null else ""
				var kind := _kind(what)
				if not parts.has(kind):
					parts[kind] = {"pieces": [], "at": PackedVector3Array(), "up": PackedVector3Array(), "uv": PackedVector2Array(), "bones": PackedInt32Array(), "pulls": PackedFloat32Array(), "order": PackedInt32Array()}
				var p: Dictionary = parts[kind]
				var a := m.mesh.surface_get_arrays(i)
				var from: int = p.at.size()
				var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var up: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				if m.skin == null:                   # what no bone carries keeps its place
					at = m.transform * at
					up = Transform3D(m.transform.basis.inverse().transposed(), Vector3.ZERO) * up
				p.at.append_array(at)
				p.up.append_array(up)
				var mark := PackedVector2Array()
				mark.resize(at.size())
				mark.fill(Vector2((p.pieces.size() + 0.5) / MOST, 0.5))
				p.uv.append_array(mark)
				if a[Mesh.ARRAY_BONES] != null:
					p.bones.append_array(a[Mesh.ARRAY_BONES])
					p.pulls.append_array(a[Mesh.ARRAY_WEIGHTS])
				var ends: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(at.size()))
				for k in ends.size():
					ends[k] += from
				p.order.append_array(ends)
				p.pieces.append([what, was.albedo_color if was != null else Color.WHITE, made_of(what, Vector2(was.roughness, was.metallic) if was != null else PLAIN)])
		var box: AABB = all.reduce(func(b: AABB, m: MeshInstance3D) -> AABB: return b.merge(m.transform * m.mesh.get_aabb() if m.skin == null else m.mesh.get_aabb()), first.transform * first.mesh.get_aabb() if first.skin == null else first.mesh.get_aabb())
		for kind: String in parts:
			var p: Dictionary = parts[kind]
			assert(p.pieces.size() <= MOST, "the table has room for %d pieces" % MOST)
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			out[Mesh.ARRAY_VERTEX] = p.at
			out[Mesh.ARRAY_NORMAL] = p.up
			out[Mesh.ARRAY_TEX_UV] = p.uv
			out[Mesh.ARRAY_INDEX] = p.order
			if p.bones.size() > 0:
				out[Mesh.ARRAY_BONES] = p.bones
				out[Mesh.ARRAY_WEIGHTS] = p.pulls
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if p.bones.size() == p.at.size() * 8 else 0)
			one.custom_aabb = box
			p.mesh = one
		_joined[key] = parts
	for kind: String in _joined[key]:
		var p: Dictionary = _joined[key][kind]
		var shown := MeshInstance3D.new()
		shown.name = "body_" + kind
		shown.mesh = p.mesh
		shown.skin = first.skin
		shown.layers = first.layers
		shown.set_meta("pieces", p.pieces)
		shown.set_meta("kind", kind)
		shown.material_override = _table(p.pieces, kind, paint)
		first.get_parent().add_child(shown)
		shown.skeleton = first.skeleton
	for m: MeshInstance3D in all:
		m.mesh = null
		m.queue_free()


static func _table(pieces: Array, kind: String, paint: Dictionary) -> Material:
	var key := "%s %s" % [kind, pieces.map(func(p: Array) -> String: return "%s %s %s" % [p[0], (paint.get(p[0], p[1]) as Color).to_html(), p[2]])]
	if _made.has(key):
		return _made[key]
	var tones := Image.create_empty(MOST, 1, false, Image.FORMAT_RGBA8)
	var stuff := Image.create_empty(MOST, 1, false, Image.FORMAT_RGBA8)      # as in a GLB: green rough, blue metal
	for i in pieces.size():
		tones.set_pixel(i, 0, paint.get(pieces[i][0], pieces[i][1]))
		stuff.set_pixel(i, 0, Color(1.0, pieces[i][2].x, pieces[i][2].y))
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_texture = ImageTexture.create_from_image(tones)
	if kind == "flat":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 1.0
		m.metallic = 1.0
		m.roughness_texture = ImageTexture.create_from_image(stuff)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = m.roughness_texture
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if kind == "skin":
		_warm(m)
	_made[key] = m
	return m


## One colour, for land (ground), coins and small things: what GameToon.of gives in the drawn look.
static func of(colour: Color, what: String = "", ground: bool = false) -> Material:
	if ground:                           # calmer than whoever stands on it
		colour = Color.from_hsv(colour.h, colour.s * 0.90, colour.v * 0.74)
	var key := "of %s %s" % [colour.to_html(), what]
	if not _made.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		if _kind(what) == "flat":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			var is_ := made_of(what)
			m.roughness = is_.x
			m.metallic = is_.y
		_made[key] = m
	return _made[key]


## The light of a film studio round the sun that is there. sky: a line of GameData.SKIES; by: takes the two lights that go with the camera.
static func light(sun: DirectionalLight3D, sky: Dictionary, by: Node3D) -> Environment:
	var night: bool = (sky.top as Color).get_luminance() < 0.15
	var how: Dictionary = STRONG[RenderingServer.get_current_rendering_method() == "gl_compatibility"]
	sun.light_energy = how.key
	sun.light_angular_distance = 1.5
	sun.shadow_blur = 2.0
	sun.shadow_opacity = 0.86
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	for old in by.find_children("studio_*", "DirectionalLight3D", false, false):
		old.free()
	by.add_child(_lamp("studio_rim", Color("#a9cdff"), how.rim, Vector3(-24, 128, 0)))
	by.add_child(_lamp("studio_fill", Color("#ffdcc4"), how.fill, Vector3(-12, 38, 0)))
	var e := Environment.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/studio_sky.gdshader")
	for part: String in ["top", "low", "water", "sun"]:
		paint.set_shader_parameter(part, sky[part])
	paint.set_shader_parameter("to_key", Basis.from_euler(Vector3(deg_to_rad(sky.down), deg_to_rad(sky.round), 0)).z)
	paint.set_shader_parameter("seen", how.seen)
	paint.set_shader_parameter("room", 0.45 if night else 1.0)
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = paint
	e.sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_sky_contribution = how.round       # what metal mirrors stays as bright as it is, only the soft light from all round gets less
	e.ambient_light_color = Color("#8f8a9c")
	e.ambient_light_energy = how.even
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	return e


static func _lamp(name_: String, colour: Color, strong: float, turned: Vector3) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = name_
	l.light_color = colour
	l.light_energy = strong
	l.light_cull_mask = BODY
	l.rotation_degrees = turned
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	return l
