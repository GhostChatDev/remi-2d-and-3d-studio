class_name NdPlace
extends RefCounted
## The things both modes are built of: evening sky, sea, masts with wires, and materials. All made by code.

const DUSK := Color("#ff9a5c")
const NIGHT := Color("#101a3a")
const COPPER := Color("#ffb36b")
const MINT := Color("#5ff2c8")
const SLATE := Color("#27324a")

const SKY: String = """
shader_type sky;
uniform vec3 low : source_color; uniform vec3 mid : source_color; uniform vec3 high : source_color; uniform vec3 top : source_color;
uniform vec3 below : source_color; uniform vec3 sun_way; uniform vec3 sun_color : source_color; uniform vec3 cloud_dark : source_color; uniform vec3 cloud_lit : source_color;
uniform float sun_size; uniform float cloudy; uniform float stars; uniform float aurora; uniform float storm; uniform float flash;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
	float h = EYEDIR.y;
	vec3 sun = normalize(sun_way);
	float near_sun = max(dot(EYEDIR, sun), 0.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.16, h));
	c = mix(c, high, smoothstep(0.10, 0.52, h));
	c = mix(c, top, smoothstep(0.4, 1.0, h));
	c += sun_color * pow(near_sun, 10.0) * 0.38;
	vec2 at = EYEDIR.xz / max(h + 0.12, 0.05);
	float cloud = noise(at * vec2(0.7, 2.6)) * 0.6 + noise(at * vec2(1.7, 6.0)) * 0.4;
	cloud = smoothstep(cloudy, cloudy + 0.28, cloud) * smoothstep(0.02, 0.12, h) * (1.0 - smoothstep(0.35, 0.7, h));
	c = mix(c, mix(cloud_dark, cloud_lit, pow(near_sun, 4.0)), cloud * 0.75);
	c = mix(c, mix(vec3(1.0), sun_color, 0.5), smoothstep(sun_size, sun_size + 0.0008, near_sun) * step(0.0, h));
	vec2 star = EYEDIR.xz / (h + 0.4) * 60.0;
	c += stars * vec3(0.8, 0.9, 1.0) * step(0.9945, hash(floor(star))) * smoothstep(0.3, 0.7, h) * (1.0 - smoothstep(0.1, 0.3, length(fract(star) - 0.5)));
	if (aurora > 0.0) {              // curtains of light that wander
		float turn = atan(EYEDIR.x, -EYEDIR.z);   // only whole numbers of waves round the sky, or there is a seam
		float fold = 0.5 * sin(turn * 5.0 + TIME * 0.13) + 0.25 * sin(turn * 11.0 - TIME * 0.21);
		float foot = 0.16 + 0.07 * sin(turn * 5.0 + fold * 1.7) + 0.03 * sin(turn * 18.0 + fold * 6.0);
		float curtain = smoothstep(foot, foot + 0.03, h) * exp(-(h - foot) * 6.5) * (0.55 + 0.45 * sin(turn * 42.0 + fold * 14.0 + TIME * 0.6)) * (0.6 + 0.4 * sin(turn * 2.0 + 1.0));
		c += aurora * curtain * mix(vec3(0.15, 1.0, 0.55), vec3(0.55, 0.25, 0.95), smoothstep(foot, foot + 0.32, h));
	}
	vec3 under = mix(mix(low, below, 0.6), below, smoothstep(0.0, -0.25, h));
	c = h < 0.0 ? under : c;
	float heavy = noise(at * vec2(0.5, 0.9) + TIME * 0.02);
	c = mix(c, mix(vec3(0.085, 0.105, 0.155), vec3(0.27, 0.31, 0.39), heavy) + vec3(0.10, 0.10, 0.09) * exp(-abs(h) * 14.0), storm * 0.93);
	COLOR = c + flash * vec3(0.55, 0.62, 0.80) * (0.4 + 0.6 * heavy);
}
"""
const SEA: String = """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 near_color : source_color; uniform vec3 far_color : source_color; uniform vec3 glint : source_color; uniform vec3 sun_way; uniform float shine; uniform float storm; uniform float reach;
varying vec3 world;
float wave(vec2 p, float t) { return sin(p.x * 1.1 + t) * sin(p.y * 1.7 - t * 0.7) + 0.6 * sin(p.x * 2.7 - p.y * 1.9 + t * 1.4) + 0.4 * sin(p.y * 5.1 + p.x * 0.8 + t * 1.9); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to.xz);
	vec3 way = normalize(to);
	float w = wave(world.xz * 0.9, TIME * 0.9);
	vec3 c = mix(mix(near_color, vec3(0.045, 0.085, 0.125), storm), mix(far_color, vec3(0.17, 0.20, 0.25), storm), smoothstep(8.0, reach, far));
	vec2 sun = normalize(sun_way.xz);
	float path = pow(max(dot(normalize(way.xz), sun), 0.0), 26.0);
	c += vec3(0.05, 0.09, 0.12) * smoothstep(0.7, 1.7, w) * (1.0 - smoothstep(20.0, 80.0, far));
	c += glint * path * shine * (1.0 - storm) * (0.16 + 0.75 * smoothstep(0.75, 1.5, w));
	ALBEDO = c;
}
"""


static func surface(color: Color, rough: float = 0.7, metal: float = 0.0, shine := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if shine != Color.BLACK:
		m.emission_enabled = true
		m.emission = shine
		m.emission_energy_multiplier = 1.4
	return m


static func box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return put(parent, b, at, mat, shadow)


static func rod(parent: Node3D, from: Vector3, to: Vector3, thick: float, mat: Material, top: float = -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = thick
	c.top_radius = thick if top < 0.0 else top
	c.height = from.distance_to(to)
	c.radial_segments = 8
	c.rings = 1
	var m := put(parent, c, (from + to) / 2.0, mat)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(side, up, side.cross(up))
	return m


static func put(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = mat
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## What the air looks like at an hour. Everything not named is as in DUSK_MOOD.
const DUSK_MOOD: Dictionary = {"low": Color(0.93, 0.47, 0.27), "mid": Color(0.50, 0.24, 0.40), "high": Color(0.075, 0.10, 0.27), "top": Color(0.030, 0.045, 0.14), "below": Color(0.05, 0.08, 0.18),
	"sun_way": Vector3(-0.55, 0.075, -1.0), "sun_color": Color(1.0, 0.48, 0.18), "sun_size": 0.9972, "cloud_dark": Color(0.24, 0.13, 0.30), "cloud_lit": Color(1.0, 0.56, 0.34), "cloudy": 0.50, "stars": 1.0, "aurora": 0.0,
	"near": Color(0.035, 0.085, 0.16), "far": Color(0.52, 0.25, 0.27), "glint": Color(1.0, 0.55, 0.25), "shine": 1.0, "reach": 150.0,
	"ambient": Color("#7f8fd0"), "ambient_energy": 0.55, "light": Color("#ffd0a0"), "light_energy": 1.25, "light_turn": Vector3(-38, 212, 0), "cool": Color("#7fb4ff"), "cool_energy": 0.55, "fog": Color("#a05a58"), "fog_density": 0.0016, "white": 1.6}


## Sky, sun, cool light from the other side, and the sea. Gives {"env", "sky", "sun", "cool", "sea"} for weather that changes.
static func evening(parent: Node3D, sea_y: float = -5.0, other: Dictionary = {}) -> Dictionary:
	var mood := DUSK_MOOD.merged(other, true)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = Shader.new()
	sky.shader.code = SKY
	for word: String in ["low", "mid", "high", "top", "below", "sun_way", "sun_color", "sun_size", "cloud_dark", "cloud_lit", "cloudy", "stars", "aurora"]:
		sky.set_shader_parameter(word, mood[word])
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.ambient
	env.ambient_light_energy = mood.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = mood.white
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = mood.fog
	env.fog_density = mood.fog_density
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = mood.light_turn
	sun.light_color = mood.light
	sun.light_energy = mood.light_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	parent.add_child(sun)
	var cool := DirectionalLight3D.new()
	cool.rotation_degrees = Vector3(-30, 20, 0)
	cool.light_color = mood.cool
	cool.light_energy = mood.cool_energy
	parent.add_child(cool)
	var water := ShaderMaterial.new()
	water.shader = Shader.new()
	water.shader.code = other.get("ground", SEA)
	for word: String in ["glint", "sun_way", "shine", "reach"]:
		water.set_shader_parameter(word, mood[word])
	water.set_shader_parameter("near_color", mood.near)
	water.set_shader_parameter("far_color", mood.far)
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	put(parent, plane, Vector3(0, sea_y, 0), water, false)
	return {"env": env, "sky": sky, "sun": sun, "cool": cool, "sea": water}


## A lattice mast with arms and lamps. Returns the points where wires hang.
static func mast(parent: Node3D, at: Vector3, high: float, turn: float, lamp := COPPER) -> Array[Vector3]:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = turn
	parent.add_child(root)
	var iron := surface(Color("#1b2133"), 0.6, 0.4)
	var w: float = high * 0.075
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			rod(root, Vector3(sx * w, 0, sz * w), Vector3(sx * w * 0.2, high, sz * w * 0.2), 0.045 * high / 9.0, iron)
	for i in 6:
		var a: float = i / 6.0
		var b: float = (i + 1) / 6.0
		var wa: float = w * (1.0 - a * 0.8)
		var wb: float = w * (1.0 - b * 0.8)
		for s: float in [-1.0, 1.0]:
			rod(root, Vector3(-wa, a * high, s * wa), Vector3(wb, b * high, s * wb), 0.022 * high / 9.0, iron)
			rod(root, Vector3(s * wa, a * high, wa), Vector3(s * wb, b * high, -wb), 0.022 * high / 9.0, iron)
	var out: Array[Vector3] = []
	for level in 2:
		var y: float = high * (0.80 + 0.14 * level)
		var arm: float = high * (0.17 - 0.05 * level)
		rod(root, Vector3(-arm, y, 0), Vector3(arm, y, 0), 0.035 * high / 9.0, iron)
		for s: float in [-1.0, 1.0]:
			var glass := SphereMesh.new()
			glass.radius = 0.09 * high / 9.0
			glass.height = glass.radius * 2.4
			put(root, glass, Vector3(s * arm, y - 0.16 * high / 9.0, 0), surface(MINT, 0.2, 0.0, MINT * 0.6), false)
			out.append(root.transform * Vector3(s * arm, y - 0.25 * high / 9.0, 0))
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.12 * high / 9.0
	lamp_mesh.height = lamp_mesh.radius * 2.0
	put(root, lamp_mesh, Vector3(0, high, 0), surface(lamp, 0.3, 0.0, lamp * 1.6), false)
	return out


## Wires that hang between points, as one mesh of thin ribbons.
static func wires(parent: Node3D, pairs: Array, sag: float, thick: float = 0.018) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pair: Array in pairs:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var last := a
		for i in range(1, 17):
			var u: float = i / 16.0
			var p := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
			for side: Vector3 in [Vector3.UP * thick, (b - a).cross(Vector3.UP).normalized() * thick]:
				for v: Vector3 in [last - side, last + side, p + side, last - side, p + side, p - side]:
					st.add_vertex(v)
			last = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#120f1e")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	put(parent, st.commit(), Vector3.ZERO, m, false)


## Low islands far away with small lights in the windows.
static func islands(parent: Node3D, sea_y: float, color := Color("#3a2440"), lights: bool = true) -> StandardMaterial3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var rock := StandardMaterial3D.new()
	rock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rock.albedo_color = color
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("#ffd58a")
	for i in 26:
		var turn: float = i * TAU / 26.0 + rng.randf() * 0.2
		var far: float = rng.randf_range(90, 170)
		var hill := SphereMesh.new()
		hill.radius = rng.randf_range(8, 22)
		hill.height = hill.radius * rng.randf_range(0.5, 1.1)
		hill.radial_segments = 14
		hill.rings = 5
		var at := Vector3(sin(turn) * far, sea_y - 0.5, cos(turn) * far)
		put(parent, hill, at, rock, false)
		if lights and i % 2 == 0:
			for k in 4:
				box(parent, Vector3(0.5, 0.5, 0.5), at.normalized() * (far - hill.radius) + Vector3(rng.randf_range(-6, 6), 1.2 + rng.randf() * 2.0, rng.randf_range(-6, 6)), light, false)
	return rock
