class_name ArnTemple
extends ArnStage
## Marble under a film of sea at dusk: broken arches, a bell, banners, and out in the water a stone hand that holds a lantern.

const STONE := Color("#a3978f")
const OLD := Color("#6f6a72")
const SEA_Y: float = -0.55

var _bell: Node3D
var _floats: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _chance := RandomNumberGenerator.new()


func build() -> void:
	id = "temple"
	crack_height = 0.5
	title = name_of(id)
	tune = "fight_1"
	wet = true
	_chance.seed = 23
	dust = Color(0.80, 0.80, 0.86)
	var solid := material(0.15)
	var cloth := material()
	cloth.set_shader_parameter("sway", 0.09)
	var sun_way := Vector3(0.42, 0.42, -0.90)
	if night:
		rim = Color(0.62, 0.74, 1.0)
		shade = Color(0.16, 0.18, 0.36)
		make_air(Color("#18244a"), 18.0, 95.0, [Color("#5068b4"), 0.75], [Color("#283668"), 0.8], {"white": 6.0, "glow": 0.5, "bright": 1.5, "steep": 1.35, "colourful": 1.1})
		make_sky(3, Color("#22305c"), Color("#060818"), Color("#5a76c0"))
		make_sun(sun_way, Color("#b4c6ff"), 1.05)
		lamp(Vector3(-5.6, 1.6, -5.2), Color("#6fa0ff"), 1.4, 7.5)
		lamp(Vector3(5.6, 1.2, 5.2), Color("#c0507a"), 1.2, 7.5)
	else:
		rim = Color(1.0, 0.72, 0.50)
		shade = Color(0.36, 0.24, 0.42)
		make_air(Color("#c07a68"), 20.0, 120.0, [Color("#8f86c4"), 0.75], [Color("#a8685c"), 0.6], {"white": 6.0, "glow": 0.4, "bright": 1.35, "steep": 1.35, "colourful": 1.1})
		make_sky(2, Color("#e8946a"), Color("#3a4a86"), Color("#ff9a62"))
		make_sun(sun_way, Color("#ffcc98"), 2.0)
		lamp(Vector3(-5.4, 1.4, 5.0), Color("#5f7fe0"), 0.9, 8.0)
		lamp(Vector3(5.4, 2.4, -5.2), Color("#ff9a4a"), 1.6, 7.5)
	make_floor(2)
	for i in 4:
		_side(i, solid, cloth)
	var light := Color("#6f8fe0") if night else Color("#ff8f55")
	flowing(0, plane(Vector2(300, 300)), Vector3(0, SEA_Y, 0), {"light": light, "deep": Color("#071226") if night else Color("#143a4a")})
	_make_bell(sides[0], solid)
	_far(solid)
	_life(solid)


func _side(i: int, solid: Material, cloth: Material) -> void:
	var turn := Basis(Vector3.UP, -PI / 2.0 * i)
	var b := ArnBuild.new()
	b.place = Transform3D(turn, Vector3.ZERO)
	b.box(Vector3(0, -0.30, -HALF - 0.9), Vector3(HALF * 2 + 3.6, 0.58, 1.9), OLD, ArnBuild.SLAB)       # steps down to the sea
	b.box(Vector3(0, -0.55, -HALF - 2.2), Vector3(HALF * 2 + 6.0, 0.5, 1.4), OLD.darkened(0.2), ArnBuild.SLAB)
	var gap: int = [1, 3, 0, 4][i]                    # one place of every wall has fallen
	for n in 5:
		var x: float = (n - 2) * 2.14
		var high: float = 1.55 if n != gap else 0.72
		b.box(Vector3(x, high * 0.5, -HALF - 0.20), Vector3(1.70, high, 0.40), STONE, ArnBuild.SLAB)
		b.box(Vector3(x, high * 0.52, -HALF + 0.01), Vector3(1.10, high * 0.56, 0.03), STONE.darkened(0.25), ArnBuild.PLAIN)
		if n != gap:
			b.box(Vector3(x, high + 0.07, -HALF - 0.20), Vector3(1.86, 0.15, 0.56), STONE.lightened(0.12), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
			# a shell in relief
			for k in 5:
				var a: float = PI * (k + 0.5) / 5.0
				b.box(Vector3(x + cos(a) * 0.17, high * 0.46 + sin(a) * 0.17, -HALF + 0.035), Vector3(0.07, 0.36, 0.04), Color("#3f7f86"), ArnBuild.PLAIN, 0.0, Basis(Vector3.BACK, a - PI / 2.0), 0.01)
		else:
			for k in 4:
				b.box(Vector3(x - 0.7 + k * 0.45, high + 0.10 * (k % 2), -HALF - 0.25), Vector3(0.42, 0.40, 0.40), STONE.darkened(0.08 * k), ArnBuild.PLAIN, 0.0, Basis(Vector3(0.3, 1, 0.2).normalized(), k * 0.8), 0.05)
	for n in 6:                                        # pillars between, some broken
		var x: float = (n - 2.5) * 2.14
		var whole: bool = (n + i) % 3 != 1
		var top: float = 3.9 if whole else 2.0 + 0.3 * (n % 2)
		b.box(Vector3(x, 0.12, -HALF - 0.18), Vector3(0.62, 0.24, 0.62), STONE.darkened(0.1), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.03)
		b.bar(Vector3(x, 0.24, -HALF - 0.18), Vector3(x, top, -HALF - 0.18), 0.235, 0.195, 12, STONE.lightened(0.04), ArnBuild.PLAIN)
		for y: float in [0.34, top - 0.14]:
			b.bar(Vector3(x, y, -HALF - 0.18), Vector3(x, y + 0.09, -HALF - 0.18), 0.29, 0.29, 12, Color("#b98f4a"), ArnBuild.PLAIN)
		if whole:
			b.box(Vector3(x, top + 0.12, -HALF - 0.18), Vector3(0.66, 0.24, 0.66), STONE.lightened(0.1), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
	for n in 5:                                        # beams where both neighbours still stand
		if (n + i) % 3 != 1 and (n + 1 + i) % 3 != 1:
			b.box(Vector3((n - 2) * 2.14, 4.28, -HALF - 0.18), Vector3(2.5, 0.34, 0.50), STONE, ArnBuild.SLAB, 0.0, Basis.IDENTITY, 0.05)
			var hang := ArnBuild.new()
			hang.place = b.place
			var c: Color = [Color("#b5402f"), Color("#1f6f78"), Color("#c98a2e"), Color("#5b3a78")][i]
			for y in 5:
				var a := Vector3((n - 2) * 2.14 - 0.42, 4.1 - y * 0.42, -HALF - 0.16)
				var d := Vector3(0.84, 0, 0)
				var down := Vector3(0, -0.42, 0)
				hang.quad(a, a + d, a + d + down, a + down, c if y != 3 else Color("#e0c070"), ArnBuild.CLOTH)
				hang.quad(a + d, a, a + down, a + d + down, c if y != 3 else Color("#e0c070"), ArnBuild.CLOTH)
			sides[i].add_child(hang.node(cloth))
	for x: float in [-HALF - 0.25, HALF + 0.25]:        # bowls of fire in the corners
		b.bar(Vector3(x, 0, -HALF - 0.25), Vector3(x, 1.25, -HALF - 0.25), 0.16, 0.12, 8, Color("#4a4650"))
		b.bar(Vector3(x, 1.25, -HALF - 0.25), Vector3(x, 1.5, -HALF - 0.25), 0.14, 0.36, 10, Color("#8a6a34"), ArnBuild.PLAIN)
		if not night:
			b.ball(Vector3(x, 1.60, -HALF - 0.25), Vector3(0.17, 0.26, 0.17), Color("#ffa24a"), ArnBuild.PLAIN, 2.0, 7, 5, 0.3)
	sides[i].add_child(b.node(solid))


func _make_bell(side: Node3D, solid: Material) -> void:
	var b := ArnBuild.new()
	for x: float in [-1.9, 1.9]:
		b.box(Vector3(x - 1.2, 2.6, -9.6), Vector3(0.9, 6.4, 0.9), STONE.darkened(0.12), ArnBuild.SLAB, 0.0, Basis.IDENTITY, 0.05)
	b.box(Vector3(-1.2, 6.1, -9.6), Vector3(6.4, 0.7, 1.1), STONE.darkened(0.05), ArnBuild.SLAB, 0.0, Basis.IDENTITY, 0.06)
	b.box(Vector3(-1.2, 6.65, -9.6), Vector3(5.0, 0.4, 0.9), STONE.darkened(0.15), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.06)
	side.add_child(b.node(solid))
	_bell = Node3D.new()
	_bell.position = Vector3(-1.2, 5.7, -9.6)
	var h := ArnBuild.new()
	var bronze := Color("#6f8a72")
	h.bar(Vector3(0, 0, 0), Vector3(0, -0.6, 0), 0.07, 0.07, 6, Color("#3a3433"))
	h.bar(Vector3(0, -0.75, 0), Vector3(0, -0.6, 0), 0.55, 0.25, 16, bronze)
	h.bar(Vector3(0, -1.7, 0), Vector3(0, -0.75, 0), 0.74, 0.55, 16, bronze)
	h.bar(Vector3(0, -2.05, 0), Vector3(0, -1.7, 0), 0.95, 0.74, 16, bronze.lightened(0.1))
	h.bar(Vector3(0, -1.35, 0), Vector3(0, -1.25, 0), 0.68, 0.67, 16, Color("#c9a24a"))
	h.ball(Vector3(0, -2.05, 0), Vector3.ONE * 0.17, Color("#3a3433"))
	_bell.add_child(h.node(solid))
	side.add_child(_bell)


## The hand in the sea, and rocks and drowned towers far away.
func _far(solid: Material) -> void:
	var b := ArnBuild.new()
	var c := Color("#5d5468")
	var turn := Basis(Vector3.UP, 0.35)
	b.place = Transform3D(turn, Vector3(-15, SEA_Y - 1.0, -34)).scaled_local(Vector3.ONE * 1.35)
	b.bar(Vector3(0, -2, 0), Vector3(0.3, 7.5, 0), 2.0, 1.45, 10, c, ArnBuild.SLAB)
	b.box(Vector3(0.35, 9.3, 0), Vector3(4.0, 4.0, 1.7), c, ArnBuild.PLAIN, 0.0, Basis(Vector3.BACK, -0.06), 0.5)
	for f in 4:                                       # fingers bent around the ring of the lantern
		var x: float = -1.25 + f * 1.05
		var tip: float = [2.0, 2.5, 2.35, 1.8][f]
		b.bar(Vector3(x, 11.0, 0), Vector3(x * 1.05, 11.2 + tip, 0.5), 0.50, 0.44, 8, c)
		b.ball(Vector3(x * 1.05, 11.2 + tip, 0.5), Vector3.ONE * 0.47, c)
		b.bar(Vector3(x * 1.05, 11.2 + tip, 0.5), Vector3(x, 10.9 + tip, 2.0), 0.44, 0.36, 8, c)
	b.bar(Vector3(-1.6, 8.6, 0.3), Vector3(-2.9, 10.3, 1.0), 0.62, 0.46, 8, c)
	b.bar(Vector3(-2.9, 10.3, 1.0), Vector3(-2.2, 11.9, 1.8), 0.46, 0.36, 8, c)
	var glow: float = 0.0 if night else 2.0
	b.bar(Vector3(0.3, 12.7, 2.0), Vector3(0.3, 11.2, 2.0), 0.06, 0.06, 5, Color("#2d2730"))
	b.box(Vector3(0.3, 9.9, 2.0), Vector3(1.5, 2.0, 1.5), Color("#ffb65e") if not night else Color("#2a2a38"), ArnBuild.PLAIN, glow, Basis.IDENTITY, 0.2)
	for y: float in [8.8, 11.0]:
		b.box(Vector3(0.3, y, 2.0), Vector3(1.9, 0.25, 1.9), Color("#2d2730"))
	b.place = Transform3D.IDENTITY
	for n in 16:
		var a: float = TAU * n / 16.0 + 0.2
		var far: float = _chance.randf_range(34, 62)
		var at := Vector3(cos(a) * far, SEA_Y, sin(a) * far)
		if n % 3 == 0:
			b.box(at + Vector3(0, 3, 0), Vector3(3.2, 9.0, 3.2), OLD.darkened(0.25), ArnBuild.WINDOWS if not night else ArnBuild.SLAB, 0.0, Basis(Vector3(0.1, 1, 0.05).normalized(), a))
			b.bar(at + Vector3(0, 7.4, 0), at + Vector3(0.4, 10.4, 0), 2.5, 0.1, 6, Color("#7a4a44"))
		else:
			b.ball(at, Vector3(_chance.randf_range(2.5, 6), _chance.randf_range(1.5, 6.5), _chance.randf_range(2.5, 5)), OLD.darkened(0.35), ArnBuild.PLAIN, 0.0, 9, 6, 0.6)
	add_child(b.node(solid, false))


## Little lanterns on the water and birds.
func _life(solid: Material) -> void:
	for n in 14:
		var holder := Node3D.new()
		var a: float = _chance.randf() * TAU
		var far: float = _chance.randf_range(10.5, 24)
		holder.position = Vector3(cos(a) * far, SEA_Y + 0.05, sin(a) * far)
		var b := ArnBuild.new()
		b.box(Vector3(0, 0.03, 0), Vector3(0.42, 0.07, 0.42), Color("#5a3a28"))
		b.box(Vector3(0, 0.27, 0), Vector3(0.27, 0.40, 0.27), Color("#ffb65e") if not night else Color("#3a3438"), ArnBuild.PLAIN, 1.6 if not night else 0.0)
		holder.add_child(b.node(solid, false))
		add_child(holder)
		_floats.append(holder)
	for n in 7:
		var bird := Node3D.new()
		var b := ArnBuild.new()
		for s: float in [-1.0, 1.0]:
			b.quad(Vector3(0, 0, -0.12), Vector3(s * 0.7, 0.22, 0.0), Vector3(s * 1.25, 0.05, 0.12), Vector3(0, 0, 0.14), Color("#17151d"))
			b.quad(Vector3(0, 0, 0.14), Vector3(s * 1.25, 0.05, 0.12), Vector3(s * 0.7, 0.22, 0.0), Vector3(0, 0, -0.12), Color("#17151d"))
		bird.add_child(b.node(solid, false))
		add_child(bird)
		_birds.append(bird)


## The bell answers a hard blow.
func ring_bell() -> void:
	_bell.set_meta("rung", clock)


func crack(at: Vector3, hard: float, on_floor: bool = false) -> void:
	super(at, hard, on_floor)
	ring_bell()


func moving() -> void:
	var since: float = clock - float(_bell.get_meta("rung", -99.0))
	_bell.rotation.x = 0.03 * sin(clock * 0.8) + 0.35 * sin(since * 3.4) * exp(-since * 0.6)
	for i in _floats.size():
		_floats[i].position.y = SEA_Y + 0.05 + 0.05 * sin(clock * 1.1 + i * 1.7)
		_floats[i].rotation = Vector3(0.08 * sin(clock + i), i, 0.08 * sin(clock * 0.8 + i * 2.0))
	for i in _birds.size():
		var a: float = clock * 0.10 + i * 0.13 + (2.0 if i > 3 else 0.0)
		_birds[i].position = Vector3(cos(a) * (26 + i * 1.3), 9.0 + i * 0.7 + sin(clock * 0.5 + i), sin(a) * (26 + i))
		_birds[i].rotation.y = -a
		_birds[i].scale = Vector3(1, 0.4 + 1.6 * absf(sin(clock * 3.4 + i * 1.1)), 1)
