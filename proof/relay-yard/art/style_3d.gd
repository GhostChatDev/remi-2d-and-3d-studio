class_name Style3D
extends RefCounted
## The twelve 3D styles. A style is only numbers: surface, light, sky, fog, lines and screen
## effects. The models never change. Copy one entry into your game and lock it.

const DUSK: Dictionary = {"top": "#2f2a5a", "middle": "#a5517a", "horizon": "#ffb072", "sun": "#ffd9a0", "clouds": 0.5}

const STYLES: Dictionary = {
	"01-low-poly-flat": {"facet": true, "sky": DUSK, "surface": {"saturation": 1.1, "value": 1.2}, "sun": ["#ffc08a", 1.9], "ambient": ["#8c7fc4", 0.95], "fog": ["#d98a78", 0.012]},
	"02-cel-cartoon": {"surface": {"bands": 3.0, "saturation": 1.35, "value": 1.15}, "sky": {"top": "#2b6fc4", "middle": "#79c3ea", "horizon": "#fff0c9", "sun": "#fffbe8", "clouds": 0.9},
		"sun": ["#fff1d0", 1.9], "ambient": ["#8aa6e8", 0.65], "fog": ["#bfe2ee", 0.008], "edges": ["#231a33", 2.4, 0.03]},
	"03-clay-stop-motion": {"surface": {"bump": 1.6, "grain": 0.05, "grain_size": 9.0, "gloss": 0.12, "rough": 0.65, "saturation": 1.1, "value": 1.2},
		"sky": {"top": "#d9a9a0", "middle": "#edc7ad", "horizon": "#f8e2c4", "sun": "#fff3df"}, "sun": ["#ffe2bd", 1.5], "ambient": ["#c9b3c4", 0.7], "fog": ["#eccdb4", 0.012], "screen": {"tilt": 9.0, "vignette": 0.3}},
	"04-early-3d-console": {"facet": true, "surface": {"snap": 160.0, "grain": 0.35, "grain_size": 4.0, "saturation": 0.8}, "sky": {"top": "#1c2438", "middle": "#46506a", "horizon": "#7c7f86", "sun": "#a9a58f"},
		"sun": ["#d8c8a4", 1.1], "ambient": ["#6d7a96", 0.75], "fog": ["#6a6f7c", 0.045], "screen": {"pixel": 4.5, "levels": 20.0, "dither": 1.0}},
	"05-toy-diorama": {"surface": {"gloss": 0.6, "rough": 0.25, "saturation": 1.45, "value": 1.2}, "sky": {"top": "#5fb4e8", "middle": "#9fd6ee", "horizon": "#f4f0dc", "sun": "#ffffff"},
		"sun": ["#fff6e6", 1.6], "ambient": ["#a8c0dc", 0.75], "fog": ["#cfe6ea", 0.006], "screen": {"tilt": 26.0, "saturation": 1.1}},
	"06-painted": {"surface": {"grain": 0.28, "grain_size": 2.5, "rim": 0.6, "saturation": 1.2}, "sky": {"top": "#33466e", "middle": "#b9788a", "horizon": "#ffcf8e", "sun": "#ffeab8", "clouds": 1.0},
		"sun": ["#ffc283", 1.8], "ambient": ["#6f7fb5", 0.7], "fog": ["#dba48a", 0.014], "screen": {"paint": 11.0, "contrast": 1.08, "paper": 0.12}},
	"07-ink-wash": {"surface": {"bands": 3.0, "saturation": 0.0, "value": 1.05, "grain": 0.3, "grain_size": 1.5}, "sky": {"top": "#d8d4c8", "middle": "#e8e4d8", "horizon": "#f4f0e4", "sun": "#c8402c", "sun_size": 0.075},
		"sun": ["#ffffff", 1.5], "ambient": ["#ffffff", 0.55], "fog": ["#efeadd", 0.03], "edges": ["#15130f", 3.0, 0.025], "screen": {"paint": 6.0, "saturation": 1.0, "paper": 0.28, "contrast": 1.35}},
	"08-neon-night": {"surface": {"rim_glow": 1.5, "rim_color": "#ff3fa4", "tint": "#2a3cff", "tint_amount": 0.55, "value": 0.35, "gloss": 0.5, "rough": 0.3},
		"sky": {"top": "#05030f", "middle": "#1a0a3c", "horizon": "#7a1f7a", "sun": "#ff5fae", "sun_size": 0.13, "stars": 1.0}, "sun": ["#4fd8ff", 0.7], "ambient": ["#3a2a8a", 0.5], "fog": ["#3d1261", 0.02], "edges": ["#35e6ff", 1.6, 0.03], "glow": 1.1},
	"09-pixel-3d": {"facet": true, "surface": {"bands": 4.0, "saturation": 1.3, "value": 1.1}, "sky": DUSK, "sun": ["#ffc58a", 1.8], "ambient": ["#7f78c8", 0.7], "fog": ["#c97f7d", 0.010],
		"edges": ["#241a35", 5.0, 0.06], "screen": {"pixel": 6.0, "levels": 9.0, "dither": 0.35}},
	"10-papercraft": {"facet": true, "surface": {"grain": 0.10, "grain_size": 24.0, "saturation": 0.85, "value": 1.35}, "sky": {"top": "#7fa9b5", "middle": "#b9d3cc", "horizon": "#f3e6cb", "sun": "#fff7e0"},
		"sun": ["#fff2dc", 1.6], "ambient": ["#b9b4c8", 0.75], "fog": ["#e6dcc6", 0.012], "edges": ["#fffaf0", 1.6, 0.03], "screen": {"paper": 0.22}},
	"11-storybook-adventure": {"surface": {"grain": 0.22, "grain_size": 5.0, "rim": 0.5, "bump": 0.5, "gloss": 0.15, "saturation": 1.25, "value": 1.1}, "sky": {"top": "#28407c", "middle": "#d58a86", "horizon": "#ffd48c", "sun": "#fff0c4", "clouds": 0.8},
		"sun": ["#ffbe78", 1.9], "ambient": ["#5f74b8", 0.8], "fog": ["#e8ab80", 0.013], "glow": 0.5, "screen": {"contrast": 1.06, "vignette": 0.35}},
	"12-silhouette-fog": {"surface": {"saturation": 0.0, "value": 0.05, "rough": 1.0}, "sky": {"top": "#2c4a54", "middle": "#7fa39c", "horizon": "#e3dcb4", "sun": "#fdf6d0", "sun_size": 0.09},
		"sun": ["#e8e0b8", 0.4], "ambient": ["#4a6a70", 0.25], "fog": ["#b9c6a8", 0.024], "glow": 0.6, "screen": {"vignette": 0.45, "paper": 0.06}},
}


static func _material(settings: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://art/surface.gdshader")
	for k: String in settings:
		m.set_shader_parameter(k, Color(settings[k]) if settings[k] is String else settings[k])
	return m


## The two materials every model needs: "main" for surfaces, "glow" for lamps and windows.
static func materials(id: String) -> Dictionary:
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.disable_fog = true
	return {"main": _material(STYLES[id].get("surface", {})), "glow": glow}


## The player's setting: turns screen effects, lines and glow on or off. The game stays readable without.
static func set_effects(parent: Node, on: bool) -> void:
	for c in parent.get_children():
		if c.is_in_group("style_effects"):
			c.set("visible", on)
		elif c is WorldEnvironment and c.has_meta("glow"):
			c.environment.glow_enabled = on


## Adds sun, sky, fog, lines and screen effects to a scene.
static func light_up(parent: Node3D, id: String, sun_dir: Vector3) -> void:
	var s: Dictionary = STYLES[id]
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(s.sun[0])
	sun.light_energy = s.sun[1]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_opacity = 0.85
	sun.look_at_from_position(sun_dir, Vector3.ZERO)
	parent.add_child(sun)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://art/dusk_sky.gdshader")
	sky_mat.set_shader_parameter("sun_dir", Vector3(-0.06, 0.17, -1.0))
	for k: String in s.sky:
		sky_mat.set_shader_parameter(k, Color(s.sky[k]) if s.sky[k] is String else s.sky[k])
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(s.ambient[0])
	env.ambient_light_energy = s.ambient[1]
	env.fog_enabled = true
	env.fog_light_color = Color(s.fog[0])
	env.fog_density = s.fog[1]
	env.fog_sky_affect = 0.0
	if s.has("glow"):
		env.glow_enabled = true
		env.glow_intensity = s.glow
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 0.85
	var world := WorldEnvironment.new()
	world.environment = env
	if s.has("glow"):
		world.set_meta("glow", true)
	parent.add_child(world)
	if s.has("edges"):
		var quad := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		quad.mesh = q
		quad.extra_cull_margin = 16384.0
		var e := ShaderMaterial.new()
		e.shader = load("res://art/edges.gdshader")
		e.render_priority = 100
		e.set_shader_parameter("line_color", Color(s.edges[0]))
		e.set_shader_parameter("width", s.edges[1])
		e.set_shader_parameter("limit", s.edges[2])
		quad.material_override = e
		quad.add_to_group("style_effects")
		parent.add_child(quad)
	if s.has("screen"):
		var layer := CanvasLayer.new()
		layer.layer = -1   # under the HUD: text stays sharp
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var p := ShaderMaterial.new()
		p.shader = load("res://art/screen.gdshader")
		for k: String in s.screen:
			p.set_shader_parameter(k, s.screen[k])
		rect.material = p
		layer.add_child(rect)
		layer.add_to_group("style_effects")
		parent.add_child(layer)
