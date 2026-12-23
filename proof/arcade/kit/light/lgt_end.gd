class_name LgtEnd
extends RefCounted
## The end of a 3D picture: the curve that brings light onto a screen, a halo round what is hot, contrast. Light above white is kept until here.
##   place.end({"curve": "agx", "white": 6.0, "glow": 0.4, "back": ["d9c4a8", "7a94c0"]})       LgtPlace adds sky light and haze and puts it in the scene
##   var env := LgtEnd.make({"glow": 0.0})                                                        an Environment for a scene of your own
## "curve": "agx" (red stays red in strong sun), "filmic", "aces", "linear".  "white": how bright a thing must be to be white.  "bright": exposure.
## "glow": strength; "glow_from": what is brighter than this screen value shines (1.0).  "contrast", "colourful": 1 = as it is.
## "back": [low, high] or one colour: the sky as a soft run of colours; "sun": how strong the sun is drawn in it.
## Glow is never switched off here, only set to 0: without it this renderer cuts everything above white before the curve. And the back is never a
## plain colour of the Environment: under glow it comes out four times too bright.

const CURVES: Dictionary = {"linear": Environment.TONE_MAPPER_LINEAR, "filmic": Environment.TONE_MAPPER_FILMIC, "aces": Environment.TONE_MAPPER_ACES, "agx": Environment.TONE_MAPPER_AGX}
const SKY: Shader = preload("lgt_sky.gdshader")


static func make(s: Dictionary) -> Environment:
	var e := Environment.new()
	e.tonemap_mode = CURVES[s.get("curve", "agx")]
	e.tonemap_white = s.get("white", 6.0)
	e.tonemap_agx_white = s.get("white", 6.0)
	e.tonemap_agx_contrast = s.get("steep", 1.25)
	e.tonemap_exposure = s.get("bright", 1.0)
	e.glow_enabled = true
	e.glow_intensity = s.get("glow", 0.0)
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = s.get("glow_from", 1.0)
	e.glow_hdr_scale = 1.0
	var contrast: float = s.get("contrast", 1.0)
	var colourful: float = s.get("colourful", 1.0)
	e.adjustment_enabled = contrast != 1.0 or colourful != 1.0
	e.adjustment_contrast = contrast
	e.adjustment_saturation = colourful
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if s.has("back"):
		back(e, s.back, s.get("sun", 0.0))
	return e


static func back(e: Environment, colours: Variant, sun: float = 0.0) -> void:
	var a: Array = colours if colours is Array else [colours, colours]
	var m: ShaderMaterial = e.sky.sky_material if e.sky != null and e.sky.sky_material is ShaderMaterial else ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("low", Color(a[0]))
	m.set_shader_parameter("high", Color(a[1]))
	m.set_shader_parameter("sun", sun)
	if e.sky == null:
		e.sky = Sky.new()
		e.sky.radiance_size = Sky.RADIANCE_SIZE_32
		e.sky.sky_material = m
	e.background_mode = Environment.BG_SKY
