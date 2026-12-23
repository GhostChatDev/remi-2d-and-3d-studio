class_name LgtThing
extends RefCounted
## StandardMaterial3D (or ORMMaterial3D) -> our shader with the same picture, so that models of the shelf stand in the one sum of light.
##   var m := LgtThing.from(material)     null when it has to stay as it is: unlit, added light, or a way of the engine we do not know
## LgtPlace.wear() does it for whole scenes.

const SHADER: Shader = preload("lgt_thing.gdshader")
const WAYS: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.333, 0.333, 0.333, 0)]

static var _made: Dictionary = {}    ## ways -> Shader
static var _ours: Dictionary = {}    ## id of a shader -> bool


## Does this shader count its light with lgt_sum?
static func is_ours(shader: Shader) -> bool:
	var id := shader.get_instance_id()
	if not _ours.has(id):
		_ours[id] = "lgt_sum.gdshaderinc" in shader.code
	return _ours[id]


static func from(m: BaseMaterial3D) -> ShaderMaterial:
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.uv1_triplanar or m.no_depth_test:
		return null
	var ways: Array[String] = []
	match m.cull_mode:
		BaseMaterial3D.CULL_DISABLED: ways.append("render_mode cull_disabled;")
		BaseMaterial3D.CULL_FRONT: ways.append("render_mode cull_front;")
	match m.transparency:
		BaseMaterial3D.TRANSPARENCY_DISABLED: pass
		BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH: ways.append("#define LGT_CUT")
		_: ways.append("#define LGT_GLASS")
	var key := "\n".join(ways)
	if not _made.has(key):
		var s := SHADER
		if key != "":
			s = Shader.new()
			s.code = SHADER.code.replace("//WAYS", key)
		_made[key] = s
	var out := ShaderMaterial.new()
	out.resource_name = m.resource_name
	out.shader = _made[key]
	out.render_priority = m.render_priority
	out.next_pass = m.next_pass
	out.set_shader_parameter("colour", m.albedo_color)
	out.set_shader_parameter("picture", m.albedo_texture)
	out.set_shader_parameter("vertex_paint", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	out.set_shader_parameter("uv_scale", m.uv1_scale)
	out.set_shader_parameter("uv_offset", m.uv1_offset)
	out.set_shader_parameter("cut", m.alpha_scissor_threshold)
	if m.normal_enabled and m.normal_texture != null:
		out.set_shader_parameter("normals", m.normal_texture)
		out.set_shader_parameter("bumpy", m.normal_scale)
	out.set_shader_parameter("lgt_matt", 0.08 * m.metallic_specular)
	var one: bool = m is ORMMaterial3D
	out.set_shader_parameter("rough", 1.0 if one else m.roughness)
	out.set_shader_parameter("metal", 1.0 if one else m.metallic)
	out.set_shader_parameter("rough_picture", m.orm_texture if one else m.roughness_texture)
	out.set_shader_parameter("metal_picture", m.orm_texture if one else m.metallic_texture)
	out.set_shader_parameter("rough_way", WAYS[1 if one else m.roughness_texture_channel])
	out.set_shader_parameter("metal_way", WAYS[2 if one else m.metallic_texture_channel])
	if one or (m.ao_enabled and m.ao_texture != null and not m.ao_on_uv2):
		out.set_shader_parameter("open_picture", m.orm_texture if one else m.ao_texture)
		out.set_shader_parameter("open_way", WAYS[0 if one else m.ao_texture_channel])
	if m.emission_enabled:
		out.set_shader_parameter("glow_picture", m.emission_texture)
		out.set_shader_parameter("glow", Color.WHITE if m.emission_texture != null and m.emission == Color.BLACK else m.emission)
		out.set_shader_parameter("glow_power", m.emission_energy_multiplier)
	return out
