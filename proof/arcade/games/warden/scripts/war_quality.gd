class_name WarQuality
extends RefCounted
## Three levels for weak and strong machines, and the small picture. Every number of a level stands here.

const LEVELS: Dictionary = {
	"low": {"scale": 0.60, "shadow": 1024, "shadow_far": 30.0, "msaa": Viewport.MSAA_DISABLED, "glow": false},
	"medium": {"scale": 0.85, "shadow": 2048, "shadow_far": 48.0, "msaa": Viewport.MSAA_DISABLED, "glow": true},
	"high": {"scale": 1.0, "shadow": 4096, "shadow_far": 70.0, "msaa": Viewport.MSAA_4X, "glow": true},
}
const GRAIN_LINES: float = 216.0     ## lines of the small picture, whatever the window


static func apply(g: WarGame) -> void:
	var o: Dictionary = g.save.options
	var q: Dictionary = LEVELS[o.quality]
	var view: Viewport = g.get_viewport()
	view.msaa_3d = q.msaa
	if o.grain:
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
		view.scaling_3d_scale = clampf(GRAIN_LINES / maxf(DisplayServer.window_get_size().y, 360.0), 0.05, 1.0)
		view.msaa_3d = Viewport.MSAA_DISABLED
	else:
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		view.scaling_3d_scale = q.scale
	RenderingServer.directional_shadow_atlas_set_size(q.shadow, true)
	g.world.mood.sun.directional_shadow_max_distance = q.shadow_far
	g.world.mood.env.glow_enabled = q.glow
	g.world.set_reach(o.quality)
	g.world.mood.calm = o.calm
	g.camera.calm = o.calm
	g.camera.sense = o.sense
	g.camera.flip_y = o.flip_y
	SndBox.set_volume("Music", o.music)
	SndBox.set_volume("Sfx", o.sfx)
