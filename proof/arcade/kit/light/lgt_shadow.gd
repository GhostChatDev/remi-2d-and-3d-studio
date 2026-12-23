class_name LgtShadow
extends RefCounted
## Shadows of the sun that look right on this renderer:  LgtShadow.set_level("phone")     "phone", "middle", "high"
## Only two things work here, and both hold for the whole game: how many looks a pixel takes at the shadow picture, and how big that picture is.
## shadow_blur, light_angular_distance and light_size of a light do nothing. A smaller picture gives a softer edge, not only a cheaper one.
## Without this a phone draws hard steps: its default is one look.

const LEVELS: Dictionary = {
	"phone": {"looks": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "size": 1024},      # 5 looks
	"middle": {"looks": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "size": 2048},         # 13 looks
	"high": {"looks": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "size": 4096},
}
static var level: String = ""


## `size` other than 0: another size of the shadow picture than that of the level.
static func set_level(which: String, size: int = 0) -> void:
	if not LEVELS.has(which):
		push_error("LgtShadow: \"%s\" is no level. Take one of %s." % [which, ", ".join(LEVELS.keys())])
		return
	level = which
	RenderingServer.directional_soft_shadow_filter_set_quality(LEVELS[which].looks)
	RenderingServer.directional_shadow_atlas_set_size(size if size > 0 else LEVELS[which].size, true)
