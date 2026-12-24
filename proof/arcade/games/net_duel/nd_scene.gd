class_name NdScene
extends Node3D
## The four places at the ends of the wires: a roof over the sea at dusk, a platform in the fields in the morning, a glass hall
## on the floor of the sea, and the last station in the ice at night. The floor to fight on is as big everywhere.
##   var s := NdScene.make(2)      s.step(t) once per step

const NAMES: Array[String] = ["THE ROOF", "THE FIELDS", "UNDER THE SEA", "THE LAST STATION"]
const EDGES: Array[Color] = [Color("#5ff2c8"), Color("#ff8a4c"), Color("#ffd27a"), Color("#ff5a6e")]
const FIELDS: String = """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 near_color : source_color; uniform vec3 far_color : source_color; uniform vec3 glint : source_color; uniform vec3 sun_way; uniform float shine; uniform float reach;
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = length((world - CAMERA_POSITION_WORLD).xz);
	vec2 p = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * world.xz / vec2(26.0, 17.0);
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 id = floor(p);
	vec2 in_field = fract(p);
	float kind = hash(id);
	vec3 c = mix(near_color, glint, step(0.45, kind) * 0.85);
	c = mix(c, vec3(0.30, 0.17, 0.09), step(0.82, kind) * 0.8);
	float rows = sin((step(0.5, hash(id + 7.0)) > 0.5 ? in_field.x * 26.0 : in_field.y * 17.0) * 7.0);
	c *= 1.0 + 0.16 * rows * (1.0 - smoothstep(12.0, 60.0, far));
	c *= 1.0 + shine * 0.10 * sin(world.x * 0.22 + world.z * 0.13 - TIME * 1.1);   // wind goes over the corn
	float hedge = min(min(in_field.x, 1.0 - in_field.x) * 26.0, min(in_field.y, 1.0 - in_field.y) * 17.0);
	c = mix(vec3(0.05, 0.13, 0.07), c, smoothstep(0.35, 0.7, hedge));
	ALBEDO = mix(c, far_color, smoothstep(20.0, reach, far));
}
"""
const SAND: String = """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 near_color : source_color; uniform vec3 far_color : source_color; uniform vec3 glint : source_color; uniform vec3 sun_way; uniform float shine; uniform float reach;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float net(vec2 p, float t) { p += 0.6 * vec2(sin(p.y * 1.3 + t), sin(p.x * 1.1 - t * 0.8)); return pow(1.0 - abs(sin(p.x) * sin(p.y)), 10.0); }
void fragment() {
	float far = length((world - CAMERA_POSITION_WORLD).xz);
	vec3 c = near_color * (0.9 + 0.1 * sin(world.x * 2.0 + sin(world.z * 0.7) * 2.0));
	c += glint * shine * (net(world.xz * 0.9, TIME * 0.7) + 0.6 * net(world.zx * 1.4 + 2.0, TIME * 0.9)) * (1.0 - smoothstep(4.0, 30.0, far));
	ALBEDO = mix(c, far_color, smoothstep(6.0, reach, far));
}
"""
const MORNING: Dictionary = {"low": Color("#ffdca0"), "mid": Color("#a6d2e2"), "high": Color("#5a9fd4"), "top": Color("#2f6cb4"), "below": Color("#a9c08a"),
	"sun_way": Vector3(0.75, 0.34, -1.0), "sun_color": Color("#fff0c0"), "sun_size": 0.9985, "cloud_dark": Color("#dfe6ee"), "cloud_lit": Color("#ffffff"), "cloudy": 0.44, "stars": 0.0,
	"near": Color("#5f9148"), "far": Color("#b9cfae"), "glint": Color("#d9b24c"), "reach": 190.0, "ground": FIELDS,
	"ambient": Color("#a8bce0"), "ambient_energy": 0.50, "light": Color("#ffe6bc"), "light_energy": 1.25, "light_turn": Vector3(-46, 150, 0), "cool": Color("#9fc4ff"), "cool_energy": 0.35, "fog": Color("#d6e2d8"), "fog_density": 0.0022, "white": 1.8}
const DEEP: Dictionary = {"low": Color("#0f4a5c"), "mid": Color("#146a7c"), "high": Color("#1f93a0"), "top": Color("#7fe0d8"), "below": Color("#0a2c3c"),
	"sun_way": Vector3(0.1, 1.0, -0.25), "sun_color": Color("#bff6e6"), "sun_size": 1.1, "cloud_dark": Color("#146a7c"), "cloud_lit": Color("#a0f0e0"), "cloudy": 0.55, "stars": 0.0,
	"near": Color("#2f6f70"), "far": Color("#0f4454"), "glint": Color("#4fb0a4"), "shine": 0.55, "reach": 46.0, "ground": SAND,
	"ambient": Color("#5fb8c4"), "ambient_energy": 0.55, "light": Color("#d8fff2"), "light_energy": 1.1, "light_turn": Vector3(-66, 200, 0), "cool": Color("#ffc890"), "cool_energy": 0.45, "fog": Color("#0f4c5e"), "fog_density": 0.017, "white": 1.6}
const POLAR: Dictionary = {"low": Color("#34507e"), "mid": Color("#22376a"), "high": Color("#121f48"), "top": Color("#080e28"), "below": Color("#131f3e"),
	"sun_way": Vector3(0.6, 0.42, -1.0), "sun_color": Color("#cfe0ff"), "sun_size": 0.9992, "cloud_dark": Color("#2a3c66"), "cloud_lit": Color("#5a74a8"), "cloudy": 0.72, "aurora": 0.85,
	"near": Color("#0d1c38"), "far": Color("#2c4470"), "glint": Color("#a8c8ff"), "shine": 0.7,
	"ambient": Color("#6f8cd8"), "ambient_energy": 0.62, "light": Color("#d4e2ff"), "light_energy": 1.0, "light_turn": Vector3(-40, 160, 0), "cool": Color("#9fdcf0"), "cool_energy": 0.35, "fog": Color("#2c4474"), "fog_density": 0.004, "white": 1.5}

var place: int = 0
var rim: Array[Node3D] = []          # things at the edge of the floor: not shown while they would stand before the picture
var _swims: Array = []               # [node, middle, radius, speed, start]
var _turns: Array = []               # [node, speed]
var _blinks: Array[StandardMaterial3D] = []


static func make(which: int) -> NdScene:
	var s := NdScene.new()
	s.place = posmod(which, NAMES.size())
	match s.place:
		0: s._roof()
		1: s._fields()
		2: s._deep()
		3: s._ice()
	return s


## Fish swim, sails turn, lamps blink.
func step(t: int) -> void:
	for f: Array in _swims:
		var a: float = f[4] + t * f[3]
		var at: Vector3 = f[1] + Vector3(sin(a) * f[2], sin(a * 2.3) * 0.5, cos(a) * f[2])
		f[0].position = at
		f[0].rotation = Vector3(0, a + (PI / 2.0 if f[3] > 0.0 else -PI / 2.0), 0.0)
		f[0].scale.x = 1.0 + 0.12 * sin(t * 0.35 + f[4] * 9.0)
	for w: Array in _turns:
		w[0].rotation.z = t * w[1]
	for i in _blinks.size():
		_blinks[i].emission_energy_multiplier = 2.4 if (t + i * 37) % 90 < 26 else 0.25


## Who stands between the eye and the fighters steps aside.
func clear_view(eye: Vector3, look: Vector3) -> void:
	var out := Vector3(eye.x - look.x, 0, eye.z - look.z).normalized()
	for n in rim:
		n.visible = (n.position - look).dot(out) < 1.0


## The floor of 7 x 7 slabs, its base, and rings around the middle.
func _floor(a: Color, b: Color, base: Color, trim: Material, deep: float = 9.0) -> void:
	var one := NdPlace.surface(a, 0.75)
	var two := NdPlace.surface(b, 0.8)
	NdPlace.box(self, Vector3(14.4, 1.0, 14.4), Vector3(0, -0.52, 0), NdPlace.surface(base, 0.9))
	NdPlace.box(self, Vector3(12.6, deep, 12.6), Vector3(0, -1.0 - deep / 2.0, 0), NdPlace.surface(base.darkened(0.25), 0.95))
	for x in 7:
		for z in 7:
			NdPlace.box(self, Vector3(1.94, 0.06, 1.94), Vector3(x * 2 - 6, -0.03, z * 2 - 6), one if (x + z) % 2 == 0 else two)
	for r: float in [1.0, 2.6]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.035
		ring.outer_radius = r + 0.035
		ring.rings = 48
		ring.ring_segments = 4
		NdPlace.put(self, ring, Vector3(0, 0.0, 0), trim, false).scale.y = 0.15
	for i in 4:
		var s := NdPlace.box(self, Vector3(1.6, 0.012, 0.07), Vector3.ZERO, trim, false)
		s.position = Vector3(1.8, 0.0, 0).rotated(Vector3.UP, i * PI / 2.0)
		s.rotation.y = i * PI / 2.0


## Masts at the corners and on, from mast to mast, to the horizon.
func _masts(ground: float, lamp_a: Color, lamp_b: Color, ways: int = 4, far: int = 3) -> void:
	var tops: Array = []
	for i in 4:
		var a: float = i * PI / 2.0 + PI / 4.0
		tops.append(NdPlace.mast(self, Vector3(sin(a) * 9.4, -0.4, cos(a) * 9.4), 8.5, a, lamp_a if i % 2 == 0 else lamp_b))
	var pairs: Array = []
	for i in 4:
		for k in 4:
			pairs.append([tops[i][k], tops[(i + 1) % 4][k ^ 1]])
		if i >= ways:
			continue
		var a: float = i * PI / 2.0 + PI / 4.0
		var last: Array[Vector3] = tops[i]
		for n in far:
			var next := NdPlace.mast(self, Vector3(sin(a) * (34 + n * 30), ground, cos(a) * (34 + n * 30)), 12.0, a)
			for k in 4:
				pairs.append([last[k], next[k]])
			last = next
	NdPlace.wires(self, pairs, 0.9, 0.022)


## A low house at each side of the rim, with lit windows.
func _huts(wall: Color, roof: Material, lights: Array[Color], snow: bool = false) -> void:
	for i in 4:
		var a: float = i * PI / 2.0
		var hut := Node3D.new()
		hut.position = Vector3(sin(a) * 6.75, 0, cos(a) * 6.75) + Vector3(cos(a), 0, -sin(a)) * (3.4 if i % 2 == 0 else -3.0)
		hut.rotation.y = a
		add_child(hut)
		rim.append(hut)
		NdPlace.box(hut, Vector3(1.7, 0.75, 0.8), Vector3(0, 0.375, 0), NdPlace.surface(wall, 0.6))
		NdPlace.box(hut, Vector3(1.8, 0.16 if snow else 0.07, 0.9), Vector3(0, 0.80, 0), roof)
		for k in 4:
			var c := lights[(k + i) % lights.size()]
			NdPlace.box(hut, Vector3(0.10, 0.10, 0.02), Vector3(-0.6 + k * 0.4, 0.5, -0.41), NdPlace.surface(c, 0.4, 0.0, c), false)


func _roof() -> void:
	NdPlace.evening(self)
	NdPlace.islands(self, -5.0)
	var trim := NdPlace.surface(Color("#6b4a3c"), 0.45, 0.5)
	_floor(Color("#3a4560"), Color("#2c3650"), Color("#222a40"), trim)
	_masts(-5.0, NdPlace.COPPER, NdPlace.MINT)
	_huts(Color("#46506c"), trim, NdStage.TINTS)


func _ball(size: Vector3, at: Vector3, mat: Material, shadow: bool = false, sides: int = 12) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	b.radial_segments = sides
	b.rings = maxi(4, sides / 2)
	var m := NdPlace.put(self, b, at, mat, shadow)
	m.scale = size
	return m


func _fields() -> void:
	const LOW: float = -3.0
	NdPlace.evening(self, LOW, MORNING)
	var wood := NdPlace.surface(Color("#8a5f3c"), 0.8)
	var white := NdPlace.surface(Color("#ece4d2"), 0.8)
	var red := NdPlace.surface(Color("#a8432f"), 0.75)
	_floor(Color("#94764f"), Color("#7f6340"), Color("#6e5a44"), NdPlace.surface(Color("#7a3f2a"), 0.6), 4.0)
	_masts(LOW, Color("#ff7a4c"), Color("#ffe08a"), 2, 4)
	_huts(Color("#c9563c"), white, [Color("#fff2c0")])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 22:                     # soft hills at the edge of the land
		var a: float = i * TAU / 22.0
		var hill := StandardMaterial3D.new()
		hill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hill.albedo_color = Color("#8fb08a").lerp(Color("#a9c4c0"), rng.randf())
		_ball(Vector3(rng.randf_range(60, 110), rng.randf_range(10, 24), 40), Vector3(sin(a) * 175, LOW - 1, cos(a) * 175), hill, false, 20).rotation.y = a
	var leaf: Array[StandardMaterial3D] = [NdPlace.surface(Color("#3f7a3c"), 0.95), NdPlace.surface(Color("#5a8f3e"), 0.95), NdPlace.surface(Color("#c08a34"), 0.95)]
	for i in 46:                     # trees
		var a: float = rng.randf() * TAU
		var far: float = rng.randf_range(24, 90)
		var at := Vector3(sin(a) * far, LOW, cos(a) * far)
		var tall: float = rng.randf_range(2.2, 4.4)
		NdPlace.rod(self, at, at + Vector3(0, tall * 0.5, 0), 0.16, wood)
		var m := leaf[rng.randi() % 3]
		_ball(Vector3(tall * 0.75, tall, tall * 0.75), at + Vector3(0, tall * 0.8, 0), m)
		_ball(Vector3(tall * 0.6, tall * 0.6, tall * 0.6), at + Vector3(tall * 0.3, tall * 0.6, 0.2), m)
	for i in 4:                      # windmills whose sails turn, one on each side
		var a: float = i * PI / 2.0 + 0.35
		var at := Vector3(sin(a) * (26 + i * 5), LOW, cos(a) * (26 + i * 5))
		NdPlace.rod(self, at, at + Vector3(0, 8.0, 0), 1.7, white, 1.0)
		NdPlace.rod(self, at + Vector3(0, 8.0, 0), at + Vector3(0, 9.6, 0), 1.25, red, 0.1)
		var hub := Node3D.new()
		hub.rotation.y = a
		hub.position = at + Vector3(0, 7.6, 0) - Vector3(sin(a), 0, cos(a)) * 1.5
		add_child(hub)
		var sails := Node3D.new()
		hub.add_child(sails)
		for k in 4:
			var arm := Node3D.new()
			arm.rotation.z = k * PI / 2.0
			sails.add_child(arm)
			NdPlace.box(arm, Vector3(0.12, 5.0, 0.1), Vector3(0, 2.5, 0), wood)
			NdPlace.box(arm, Vector3(0.95, 3.8, 0.04), Vector3(0.45, 3.0, 0), white)
		_turns.append([sails, 0.008 + 0.002 * i])
	for i in 14:                     # rolled hay
		var a: float = rng.randf() * TAU
		var hay := NdPlace.rod(self, Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), 0.75, NdPlace.surface(Color("#d8b050"), 1.0))
		hay.position = Vector3(sin(a), 0, cos(a)) * rng.randf_range(14, 34) + Vector3(0, LOW + 0.7, 0)
	for c: Array in [[Vector3(-6.4, 0.3, -6.3), 0.6], [Vector3(-5.6, 0.25, -6.6), 0.5], [Vector3(6.5, 0.35, -5.9), 0.7], [Vector3(6.3, 0.3, 6.4), 0.6]]:
		var crate := NdPlace.box(self, Vector3.ONE * c[1], c[0], wood)
		crate.rotation.y = c[0].x
		rim.append(crate)


func _deep() -> void:
	const LOW: float = -2.6
	NdPlace.evening(self, LOW, DEEP)
	var brass := NdPlace.surface(Color("#a87838"), 0.35, 0.6)
	var iron := NdPlace.surface(Color("#1d3a44"), 0.5, 0.4)
	_floor(Color("#3f4f58"), Color("#2f3f49"), Color("#183840"), brass, 3.0)
	var glow := Color("#ffcf7a")
	for i in 12:                     # the ribs of the glass hall
		var a: float = i * PI / 12.0
		var last := Vector3.ZERO
		for k in 25:
			var u: float = k / 24.0 * PI
			var p := Vector3(cos(a) * cos(u) * 10.6, sin(u) * 7.4 - 0.6, sin(a) * cos(u) * 10.6)
			if k > 0:
				NdPlace.rod(self, last, p, 0.075 if i % 3 == 0 else 0.04, brass if i % 3 == 0 else iron).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			last = p
	for ring: Array in [[10.55, 0.0], [9.3, 2.9], [6.4, 5.2]]:
		var t := TorusMesh.new()
		t.inner_radius = ring[0] - 0.07
		t.outer_radius = ring[0] + 0.07
		t.rings = 48
		t.ring_segments = 6
		NdPlace.put(self, t, Vector3(0, ring[1], 0), brass, false)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.6, 1.0, 0.95, 0.055)
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_FRONT
	_ball(Vector3(21.4, 15.0, 21.4), Vector3(0, -0.6, 0), glass, false, 32)
	for i in 8:                      # lamps at the feet of the ribs
		var a: float = i * TAU / 8.0 + PI / 8.0
		var at := Vector3(sin(a) * 8.6, -0.3, cos(a) * 8.6)
		rim.append(NdPlace.rod(self, at, at + Vector3(0, 1.5, 0), 0.06, brass))
		rim.append(_ball(Vector3.ONE * 0.36, at + Vector3(0, 1.62, 0), NdPlace.surface(glow, 0.3, 0.0, glow * 1.3)))
	_huts(Color("#28505a"), brass, [glow, Color("#8ff6e0")])
	for i in 3:                      # the cables themselves, thick as trees, out into the dark
		var a: float = [0.5, 2.7, 4.4][i]
		var last := Vector3(sin(a) * 10, LOW + 0.3, cos(a) * 10)
		for k in 9:
			var next := Vector3(sin(a + 0.06 * sin(k)) * (15 + k * 6), LOW + 0.25 + 0.3 * sin(k * 2.0), cos(a + 0.06 * sin(k)) * (15 + k * 6))
			NdPlace.rod(self, last, next, 0.42, iron)
			last = next
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var rock := NdPlace.surface(Color("#1c4a50"), 1.0)
	var weeds: Array[StandardMaterial3D] = [NdPlace.surface(Color("#2f8a68"), 0.9), NdPlace.surface(Color("#c8554e"), 0.9), NdPlace.surface(Color("#d99a4a"), 0.9)]
	for i in 60:
		var a: float = rng.randf() * TAU
		var far: float = rng.randf_range(12.5, 34)
		var at := Vector3(sin(a) * far, LOW, cos(a) * far)
		if i % 3 == 0:
			_ball(Vector3(rng.randf_range(1.5, 4), rng.randf_range(1, 5), rng.randf_range(1.5, 4)), at, rock, false, 7)
		else:
			var m := weeds[rng.randi() % 3]
			for k in 4:              # a bush of coral or weed
				var lean := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(1.0, 3.4), rng.randf_range(-0.7, 0.7))
				NdPlace.rod(self, at, at + lean, 0.13, m, 0.03)
	for i in 5:                      # light falls through the water
		var beam := StandardMaterial3D.new()
		beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.disable_fog = true
		beam.albedo_color = Color(0.4, 0.9, 0.85, 0.055)
		var a: float = i * TAU / 5.0 + 0.3
		var foot := Vector3(sin(a) * 19, LOW, cos(a) * 19)
		NdPlace.rod(self, foot, foot + Vector3(5, 24, 2), 3.2, beam, 1.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 34:                     # fish, small ones in shoals and a few big ones
		var shoal: int = i / 7
		var big: bool = i >= 28
		var fish := _fish([Color("#ff9a5c"), Color("#ffe08a"), Color("#8ff6e0"), Color("#ff7a8a"), Color("#3a7a88")][4 if big else shoal % 4], 1.9 if big else rng.randf_range(0.28, 0.46))
		var way: float = -1.0 if shoal % 2 == 0 else 1.0
		_swims.append([fish, Vector3(0, (3.0 + i % 3 * 1.6) if big else 1.4 + shoal * 0.8 + rng.randf() * 0.9, 0), 25.0 + i % 4 * 2 if big else 13.0 + shoal * 1.3 + rng.randf() * 1.6, way * (0.0016 if big else 0.0035 + shoal * 0.0005), i * 1.05 if big else shoal * 1.5 + (i % 7) * 0.07 + rng.randf() * 0.03])
	_drift(Color(0.75, 1.0, 0.95, 0.35), 70, Vector3(0, 0.35, 0), 0.035)


func _fish(color: Color, long: float) -> Node3D:
	var fish := Node3D.new()
	add_child(fish)
	var skin := NdPlace.surface(color, 0.4)
	var b := SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	b.radial_segments = 10
	b.rings = 5
	NdPlace.put(fish, b, Vector3.ZERO, skin, false).scale = Vector3(long * 0.24, long * 0.42, long)
	var tail := PrismMesh.new()
	tail.size = Vector3(long * 0.55, long * 0.4, long * 0.05)
	var t := NdPlace.put(fish, tail, Vector3(0, 0, long * 0.55), skin, false)
	t.rotation = Vector3(-PI / 2.0, 0, PI / 2.0)
	return fish


## Snow or bubbles around the floor.
func _drift(color: Color, count: int, way: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	dot.material = m
	p.mesh = dot
	p.amount = count
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 4, 11)
	p.position = Vector3(0, 4, 0) - way * 1.5
	p.gravity = Vector3.ZERO
	p.direction = way.normalized()
	p.spread = 14.0
	p.initial_velocity_min = way.length() * 0.7
	p.initial_velocity_max = way.length() * 1.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _ice() -> void:
	NdPlace.evening(self, -5.0, POLAR)
	var snow := NdPlace.surface(Color("#dfeaff"), 0.9)
	var red := Color("#ff4a5c")
	_floor(Color("#5d7199"), Color("#4c5f88"), Color("#46587f"), NdPlace.surface(Color("#2c3a5e"), 0.5, 0.3))
	_masts(-5.0, red, red, 1, 4)
	_huts(Color("#3a4668"), snow, [Color("#ffb060")], true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var ice := NdPlace.surface(Color("#a9c6ee"), 0.35)
	var blue := NdPlace.surface(Color("#6f98d8"), 0.3)
	for i in 34:                     # mountains of ice in the water
		var a: float = i * TAU / 34.0 + rng.randf() * 0.12
		var far: float = rng.randf_range(20, 120)
		var tall: float = rng.randf_range(2.5, 5.0) + far * 0.12
		var berg := PrismMesh.new()
		berg.left_to_right = rng.randf_range(0.2, 0.8)
		berg.size = Vector3(tall * rng.randf_range(0.9, 1.6), tall, tall * 0.8)
		var m := NdPlace.put(self, berg, Vector3(sin(a) * far, -5.2 + tall / 2.0, cos(a) * far), ice if i % 3 else blue, false)
		m.rotation.y = rng.randf() * TAU
		var side := NdPlace.put(self, berg, m.position + Vector3(tall * 0.6, -tall * 0.2, 0), blue if i % 3 else ice, false)
		side.scale = Vector3.ONE * 0.6
		side.rotation.y = rng.randf() * TAU
	for i in 26:                     # snow has blown against the rim
		var a: float = rng.randf() * TAU
		var side: float = maxf(absf(sin(a)), absf(cos(a)))
		rim.append(_ball(Vector3(rng.randf_range(0.9, 2.2), rng.randf_range(0.25, 0.6), rng.randf_range(0.7, 1.2)), Vector3(sin(a), 0, cos(a)) / side * 6.95, snow, false, 10))
	var dish := Node3D.new()         # the ear of the station, turned to the sky
	dish.position = Vector3(-9.6, -0.6, -17)
	add_child(dish)
	var iron := NdPlace.surface(Color("#2a3450"), 0.5, 0.4)
	NdPlace.rod(dish, Vector3(0, -4.4, 0), Vector3(0, 3.2, 0), 0.9, iron, 0.5)
	var bowl := Node3D.new()
	bowl.position.y = 4.4
	bowl.rotation = Vector3(0.75, 0.55, 0)
	dish.add_child(bowl)
	var last_r: float = 0.0
	for k in 7:                      # rings that get wider: a bowl
		var c := CylinderMesh.new()
		c.bottom_radius = maxf(last_r, 0.1)
		last_r = 0.72 * (k + 1)
		c.top_radius = last_r
		c.height = 0.05 + 0.10 * k
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 28
		var skin := NdPlace.surface(Color("#c4d2ee"), 0.5)
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		NdPlace.put(bowl, c, Vector3(0, 0.05 * k * k + 0.025 * k, 0), skin, false)
	NdPlace.rod(bowl, Vector3.ZERO, Vector3(0, 3.6, 0), 0.07, iron)
	for lamp: Vector3 in [bowl.transform * Vector3(0, 3.7, 0) + dish.position, Vector3(6.7, 1.5, -6.7), Vector3(-6.7, 1.5, 6.7), Vector3(6.7, 1.5, 6.7), Vector3(-6.7, 1.5, -6.7)]:
		var m := NdPlace.surface(red, 0.3, 0.0, red)
		_blinks.append(m)
		var ball := _ball(Vector3.ONE * 0.26, lamp, m)
		if lamp.y < 2.0:
			rim.append(ball)
			rim.append(NdPlace.rod(self, Vector3(lamp.x, 0, lamp.z), lamp, 0.05, iron))
	_drift(Color(1, 1, 1, 0.75), 260, Vector3(0.9, -1.3, 0.2), 0.045)
