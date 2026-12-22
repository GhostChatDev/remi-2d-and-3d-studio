class_name NdScene
extends Node3D
## The places at the ends of the wires: a roof over the sea at dusk, a platform in the fields in the morning.
## The floor to fight on is as big everywhere.
##   var s := NdScene.make(2)      s.step(t) once per step

const NAMES: Array[String] = ["THE ROOF", "THE FIELDS"]
const EDGES: Array[Color] = [Color("#5ff2c8"), Color("#ff8a4c")]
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
const MORNING: Dictionary = {"low": Color("#ffdca0"), "mid": Color("#a6d2e2"), "high": Color("#5a9fd4"), "top": Color("#2f6cb4"), "below": Color("#a9c08a"),
	"sun_way": Vector3(0.75, 0.34, -1.0), "sun_color": Color("#fff0c0"), "sun_size": 0.9985, "cloud_dark": Color("#dfe6ee"), "cloud_lit": Color("#ffffff"), "cloudy": 0.44, "stars": 0.0,
	"near": Color("#5f9148"), "far": Color("#b9cfae"), "glint": Color("#d9b24c"), "reach": 190.0, "ground": FIELDS,
	"ambient": Color("#a8bce0"), "ambient_energy": 0.50, "light": Color("#ffe6bc"), "light_energy": 1.25, "light_turn": Vector3(-46, 150, 0), "cool": Color("#9fc4ff"), "cool_energy": 0.35, "fog": Color("#d6e2d8"), "fog_density": 0.0022, "white": 1.8}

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
