class_name GameToon
extends RefCounted
## Dresses models in the look of this game: flat tones, one thin line, white touches. The colour is that of the model's own material.
##   GameToon.dress(node)            everything below it; paint: other colours by the name of the material

const TOON: Shader = preload("res://game/toon.gdshader")
const LINE: Shader = preload("res://game/line.gdshader")
const EYES: Array[String] = ["white", "iris_dark", "iris", "iris_light", "pupil", "glint", "lash", "brow", "mouth"]
const SKIN: Array[String] = ["skin", "face"]

static var _made: Dictionary = {}      # one material for all that look the same


static func dress(node: Node, line: bool = true, paint: Dictionary = {}) -> void:
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		for i in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(i)
			var what: String = was.resource_name if was != null else ""
			var colour: Color = (was as BaseMaterial3D).albedo_color if was is BaseMaterial3D else Color.WHITE
			m.set_surface_override_material(i, of(paint.get(what, colour), what, line))
			if what in EYES:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func of(colour: Color, what: String = "", line: bool = true) -> Material:
	var key := "%s %s %s" % [colour.to_html(), what if what in EYES or what in SKIN or "glow" in what else "", line]
	if _made.has(key):
		return _made[key]
	var out: Material
	if what in EYES or "glow" in what:
		var flat := StandardMaterial3D.new()
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flat.albedo_color = colour
		out = flat
	else:
		var toon := ShaderMaterial.new()
		toon.shader = TOON
		toon.set_shader_parameter("base", _plain(colour))
		toon.set_shader_parameter("shade", _plain(darker(colour)))
		toon.set_shader_parameter("lift", _plain(colour.lerp(Color.WHITE, 0.45)))
		toon.set_shader_parameter("white", 0.0 if what in SKIN or not line else 1.0)
		toon.set_shader_parameter("round_face", 0.85 if what == "face" else 0.0)
		if line:
			var hull := ShaderMaterial.new()
			hull.shader = LINE
			toon.next_pass = hull
		out = toon
	_made[key] = out
	return out


## Shade is not only darker: it goes a little to blue and is richer.
static func darker(c: Color) -> Color:
	var away := wrapf(0.72 - c.h, -0.5, 0.5)
	return Color.from_hsv(fposmod(c.h + clampf(away, -0.03, 0.03), 1.0), minf(c.s * 1.1, 1.0), c.v * 0.68)


static func _plain(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)
