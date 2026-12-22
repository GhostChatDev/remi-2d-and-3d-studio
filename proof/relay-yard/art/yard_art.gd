class_name YardArt
extends Node3D
## Dresses the graybox: hides the test boxes and puts the real models in the same places.
## Rules and collisions never change here. Switch `Yard.dressed` off to see the graybox again.

const STYLE: String = "11-storybook-adventure"
const SEA_Y: float = -3.0                    # m
const GATE_LAMP: Vector3 = Vector3(-4.5, 2.75, 4.5)   # m
const FOX_GAP: float = 1.5                   # m the fox keeps from the player
const NIGHT: Dictionary = {"top": "#060a20", "middle": "#101c40", "horizon": "#2c3c66", "sun": "#8c9cc8"}
const WALL_LAMPS: int = 9

var yard: Yard
var mats: Dictionary
var walker: Node3D
var walker_moves: AnimationPlayer
var odrun: Node3D
var odrun_moves: AnimationPlayer
var fox: Node3D
var fox_moves: AnimationPlayer
var brushes: Node3D
var key_model: Node3D
var gate_light: OmniLight3D
var gate_glass: MeshInstance3D
var wall_lamps: Array[Node3D] = []
var boat_light: Node3D
var dust: CPUParticles3D
var sparks: CPUParticles3D
var sun: DirectionalLight3D
var world: Environment
var day: Array = []          # the evening values, to come back to
var was_on_floor: bool = true


func _init(p_yard: Yard) -> void:
	yard = p_yard


func _ready() -> void:
	mats = Style3D.materials(STYLE)
	for m: MeshInstance3D in yard.find_children("*", "MeshInstance3D", true, false):
		if not is_ancestor_of(m):
			m.mesh = null
	Style3D.light_up(self, STYLE, Vector3(-4.0, 4.6, -6.0))
	sun = find_children("*", "DirectionalLight3D", true, false)[0]
	world = (find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	day = [sun.light_energy, sun.light_color, world.ambient_light_energy, world.fog_light_color]
	_land()
	_walls()
	_props()
	_people()
	yard.game.run_started.connect(reset)
	reset()


static func land_height(x: float, z: float) -> float:
	var out := maxf(absf(x), absf(z)) - 6.3
	if out <= 0.0:
		return 0.0
	var shore := smoothstep(-7.0, -17.0, z)
	var hills := (0.9 * sin(x * 0.31 + 1.0) + 0.7 * cos(z * 0.37) + 1.3) * smoothstep(0.0, 9.0, out)
	return lerpf(hills, SEA_Y - 1.2, shore)


static func land_paint(x: float, z: float) -> Color:
	if maxf(absf(x), absf(z)) < 6.2:   # flagstones with moss in the gaps
		var row := floorf(z / 0.9)
		var gx := absf(fposmod(x + row * 0.45, 1.2) - 0.6)
		var gz := absf(fposmod(z, 0.9) - 0.45)
		var stone := Color("#8f8a86").lerp(Color("#a59a88"), 0.5 + 0.5 * sin(floorf((x + row * 0.45) / 1.2) * 7.3 + row * 3.1))
		return Color("#66774a") if gx > 0.52 or gz > 0.38 else stone
	return Color("#b39a72") if z < -10.0 else Color("#6c8548").lerp(Color("#8f9450"), 0.5 + 0.5 * sin(x * 0.6 + z * 0.5))


func _put(g: Geo, n: String, parent: Node3D = self, glow: bool = false) -> MeshInstance3D:
	return g.node(parent, mats.glow if glow else mats.main, n)


func _land() -> void:
	var g := Geo.new(false, 31)
	Props.ground(g, Vector2(-6.3, -6.3), Vector2(6.3, 6.3), 0.15, land_height, land_paint)
	_put(g, "Yard")
	g = Geo.new(false, 32)
	Props.ground(g, Vector2(-36, -30), Vector2(36, 27), 1.0, func(x: float, z: float) -> float:
		return -0.12 if maxf(absf(x), absf(z)) < 6.1 else land_height(x, z), land_paint)
	_put(g, "Land")
	g = Geo.new(false, 33)
	g.jitter = 0.02
	Props.ground(g, Vector2(-160, -190), Vector2(160, 0), 5.0, func(x: float, z: float) -> float:
		return SEA_Y + 0.12 * sin(x * 0.9) * cos(z * 0.7), func(_x: float, z: float) -> Color: return Color("#3f6a7a").lerp(Color("#c78f86"), smoothstep(-30.0, -170.0, z)))
	_put(g, "Sea")
	g = Geo.new(false, 34)
	for t: Array in [[-9.5, 1.0, 6.0], [-11.0, -3.0, 7.0], [-9.0, 6.0, 5.5], [10.0, 3.0, 6.5], [11.5, -2.0, 7.5], [9.0, 8.0, 6.0], [3.0, 10.0, 6.5], [-4.0, 10.5, 7.0],
			[-14.0, 5.0, 8.0], [14.5, 6.0, 8.0], [0.0, 14.0, 7.5], [-8.0, 13.0, 7.5], [7.5, 13.5, 8.0]]:
		Props.pine(g, Vector3(t[0], land_height(t[0], t[1]) - 0.1, t[1]), t[2], Color("#3f6350").lerp(Color("#5b7a4a"), g.rng.randf()))
	for i in 900:
		var x := g.rng.randf_range(-14.0, 14.0)
		var z := g.rng.randf_range(-9.5, 13.0)
		var out := maxf(absf(x), absf(z))
		if out > 6.5 or (out > 5.5 and i % 3 == 0):
			Props.grass(g, Vector3(x, land_height(x, z) - 0.02, z), g.rng.randf_range(0.15, 0.4), g.vary(Color("#7c9a4c")))
	# Marrow Point: a far headland with nothing lit on it.
	for i in 7:
		var h := g.rng.randf_range(4.0, 8.0)
		g.lathe(Transform3D(Basis(), Vector3(34.0 + i * 9.0, SEA_Y - 0.5, -118.0 + i * 3.0)), [Vector2(h * 1.9, 0), Vector2(h * 1.2, h * 0.6), Vector2(0, h)], 9, Color("#5d5a78"))
	_put(g, "Trees")


## A wall of stones between two points on the ground.
func _wall(g: Geo, from: Vector3, to: Vector3, height: float, thick: float, gap: Callable = Callable()) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var turn := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var rows := roundi(height / 0.25)
	for r in rows:
		var d := -0.3 if r % 2 == 0 else 0.0
		while d < length:
			var w := g.rng.randf_range(0.45, 0.75)
			var a := maxf(d, 0.0)
			var b := minf(d + w, length)
			d += w
			var at := from + dir * (a + b) * 0.5 + Vector3(0, (r + 0.5) * 0.25, 0)
			if b - a < 0.08 or (gap.is_valid() and gap.call(at)):
				continue
			var c := Props.STONE.lerp(Props.MOSS, clampf(0.45 - at.y * 0.35 + g.rng.randf() * 0.3, 0.0, 0.7))
			g.box(Transform3D(turn, at), Vector3(b - a - 0.015, 0.24, thick + g.rng.randf_range(-0.03, 0.03)), c, 0.97)


func _walls() -> void:
	var g := Geo.new(false, 35)
	var h := 6.1
	for w: Array in [[Vector3(-h, 0, -h), Vector3(h, 0, -h)], [Vector3(-h, 0, h), Vector3(h, 0, h)], [Vector3(-h, 0, -h), Vector3(-h, 0, h)], [Vector3(h, 0, -h), Vector3(h, 0, h)]]:
		_wall(g, w[0], w[1], 1.0, 0.24)
	# The keeper's hut: the L of the graybox, with one warm window.
	var window := func(p: Vector3) -> bool: return absf(p.x - 3.6) < 0.45 and absf(p.y - 1.45) < 0.38
	_wall(g, Vector3(2, 0, 5), Vector3(6, 0, 5), 2.5, 0.42, window)
	_wall(g, Vector3(5, 0, 1), Vector3(5, 0, 4.8), 2.5, 0.42)
	for i in 9:
		g.box(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(2.0 + i * 0.5, 2.58, 5.0)), Vector3(0.46, 0.08, 0.95), Color("#6b4634"))
	_put(g, "Walls")
	g = Geo.new(false, 36)
	g.box(Transform3D(Basis(), Vector3(3.6, 1.45, 5.0)), Vector3(1.1, 0.9, 0.1), Color("#ffb347"))
	_put(g, "Window", self, true)
	_light(self, Vector3(3.6, 1.5, 4.2), Color("#ffb45c"), 1.4, 4.0)
	for i in WALL_LAMPS:   # dark until the light is kept here
		var lamp := People.lantern(self, mats, false, Vector3(-5.6 + i * 1.4, 1.36, -6.1))
		_light(lamp, Vector3(0, -0.2, 0.4), Color("#ffb45c"), 1.1, 3.0)
		wall_lamps.append(lamp)


static func _light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	parent.add_child(l)
	return l


func _props() -> void:
	var wood := Color("#8a6242")
	var g := Geo.new(false, 37)
	var ramp: Node3D = yard.get_node("Ramp")
	for i in 14:   # planks, exactly inside the ramp's collision box
		g.box(ramp.transform * Transform3D(Basis(), Vector3(0, 0.0, -1.86 + i * 0.286)), Vector3(2.0, 0.2, 0.27), wood)
	for x: float in [-0.8, 0.8]:
		var top := ramp.transform * Vector3(x, -0.1, -1.7)
		g.stick(Vector3(top.x, 0, top.z), top, 0.07, 0.07, wood.darkened(0.3), 6)
	var cube := Vector3(-3.5, 0.5, 3.0)   # the 1 m reference cube is now a crate
	g.box(Transform3D(Basis(), cube), Vector3.ONE * 0.94, wood)
	for a: float in [-0.44, 0.44]:
		for b: float in [-0.44, 0.44]:
			g.box(Transform3D(Basis(), cube + Vector3(a, 0, b)), Vector3(0.12, 1.0, 0.12), wood.darkened(0.25))
			g.box(Transform3D(Basis(), cube + Vector3(0, a, b)), Vector3(1.0, 0.12, 0.12), wood.darkened(0.25))
			g.box(Transform3D(Basis(), cube + Vector3(a, b, 0)), Vector3(0.12, 0.12, 1.0), wood.darkened(0.25))
	# The gate: two posts, a beam and the relay lamp on top.
	for x: float in [-0.75, 0.75]:
		_wall(g, RunGame.EXIT_POS + Vector3(x - 0.22, 0, 0), RunGame.EXIT_POS + Vector3(x + 0.22, 0, 0), 2.25, 0.45)
	g.box(Transform3D(Basis(), RunGame.EXIT_POS + Vector3(0, 2.33, 0)), Vector3(2.2, 0.2, 0.55), wood.darkened(0.2))
	for i in 6:
		var a := TAU * i / 6.0
		g.stick(GATE_LAMP + Vector3(cos(a) * 0.28, -0.32, sin(a) * 0.28), GATE_LAMP + Vector3(cos(a) * 0.28, 0.35, sin(a) * 0.28), 0.025, 0.025, Color("#4b3a2c"), 5)
	g.lathe(Transform3D(Basis(), GATE_LAMP), [Vector2(0.36, 0.33), Vector2(0.38, 0.37), Vector2(0.12, 0.62), Vector2(0, 0.64)], 6, Color("#4b3a2c"))
	_put(g, "Props")
	g = Geo.new(false, 38)
	g.lathe(Transform3D(Basis(), GATE_LAMP), [Vector2(0, -0.3), Vector2(0.2, -0.3), Vector2(0.22, 0.25), Vector2(0, 0.32)], 8, Color("#ffe2a0"))
	gate_glass = _put(g, "GateGlass", self, true)
	gate_light = _light(self, GATE_LAMP + Vector3(0.6, 0.0, -0.6), Color("#ffc06a"), 0.0, 9.0)
	# The sweeper: a low iron body, a turning brush, one red eye. Same size as its rule: 0.6 m.
	var body: Node3D = yard.game.hazard_node
	g = Geo.new(false, 39)
	g.lathe(Transform3D(Basis(), Vector3(0, -0.12, 0)), [Vector2(0.27, 0), Vector2(0.29, 0.10), Vector2(0.27, 0.26), Vector2(0.15, 0.40), Vector2(0, 0.42)], 14, Color("#6a4a44"))
	g.stick(Vector3(0, 0.27, 0), Vector3(0, 0.40, 0), 0.05, 0.03, Color("#3a3034"), 6)
	_put(g, "Sweeper", body)
	g = Geo.new(false, 40)
	for i in 14:
		var a := TAU * i / 14.0
		g.stick(Vector3(cos(a) * 0.12, -0.14, sin(a) * 0.12), Vector3(cos(a) * 0.31, -0.29, sin(a) * 0.31), 0.03, 0.045, Color("#c9a45c"), 5)
	brushes = _put(g, "Brush", body)
	g = Geo.new(false, 41)
	g.ball(Transform3D(Basis(), Vector3(0, 0.08, 0.25)), Vector3(0.09, 0.07, 0.05), Color("#ff3b2f"), 8)
	_put(g, "Eye", body, true)
	_light(body, Vector3(0, 0.1, 0.5), Color("#ff4a3a"), 0.9, 2.0)
	# The lamp key: a brass key whose bow is a tiny lamp.
	key_model = Node3D.new()
	yard.game.pickup_node.add_child(key_model)
	g = Geo.new(false, 42)
	var brass := Color("#d9a441")
	g.stick(Vector3(0, -0.28, 0), Vector3(0, 0.08, 0), 0.03, 0.03, brass, 6)
	g.box(Transform3D(Basis(), Vector3(0.07, -0.24, 0)), Vector3(0.12, 0.05, 0.04), brass)
	g.box(Transform3D(Basis(), Vector3(0.06, -0.15, 0)), Vector3(0.09, 0.05, 0.04), brass)
	_put(g, "Brass", key_model)
	g = Geo.new(false, 43)
	g.ball(Transform3D(Basis(), Vector3(0, 0.19, 0)), Vector3(0.12, 0.14, 0.12), Color("#ffe9b0"), 10)
	_put(g, "Light", key_model, true)
	_light(key_model, Vector3(0, 0.3, 0), Color("#ffc870"), 1.6, 3.5)
	# The boat, far out.
	g = Geo.new(false, 44)
	g.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 2.6)), Vector3.ZERO), [Vector2(0.4, -0.3), Vector2(1.0, 0.5), Vector2(0.9, 0.55), Vector2(0, 0.5)], 8, Color("#5a3a34"))
	g.tri(Vector3(0, 0.7, -1.6), Vector3(0, 0.7, 1.4), Vector3(0, 4.6, 0.6), Vector3.RIGHT, Color("#e8d8bc"))
	g.tri(Vector3(0, 0.7, -1.6), Vector3(0, 0.7, 1.4), Vector3(0, 4.6, 0.6), Vector3.LEFT, Color("#e8d8bc"))
	var boat := _put(g, "Boat")
	boat.position = Vector3(9.0, SEA_Y, -62.0)
	boat.rotation.y = 1.1
	g = Geo.new(false, 45)
	g.ball(Transform3D(Basis(), Vector3(0, 5.0, 0.6)), Vector3.ONE * 0.45, Color("#fff0c4"), 8)
	boat_light = _put(g, "BoatLight", boat, true)


func _people() -> void:
	walker = People.build(People.WALKER, mats, false)
	walker.position.y = -YardPlayer.HEIGHT * 0.5
	yard.player.add_child(walker)
	walker_moves = Moves.add_to(walker, Moves.PEOPLE)
	_light(walker.get_node("Hips/ArmR/Lantern"), Vector3(0, -0.24, 0), Color("#ffb45c"), 1.3, 4.0)
	odrun = People.build(People.ODRUN, mats, false)
	odrun.position = YardStory.ODRUN_POS
	add_child(odrun)
	odrun_moves = Moves.add_to(odrun, Moves.PEOPLE)
	fox = People.fox(mats, false)
	add_child(fox)
	fox_moves = Moves.add_to(fox, Moves.FOX)
	dust = _puff(Color("#cdbb9a"), 12, 0.5, Vector3(0, 0.6, 0))
	sparks = _puff(Color("#ffd98a"), 40, 1.1, Vector3(0, 2.2, 0))


## Particles that also run on phones and the web (made on the processor, not the graphics card).
func _puff(color: Color, amount: int, life: float, push: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = life
	p.direction = push.normalized()
	p.spread = 75.0
	p.initial_velocity_min = push.length() * 0.5
	p.initial_velocity_max = push.length() * 1.5
	p.gravity = Vector3(0, -1.5, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.09
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	mesh.material = m
	p.mesh = mesh
	add_child(p)
	return p


func burst(at: Vector3) -> void:
	sparks.global_position = at
	sparks.restart()


## Everything dark again, the fox beside the start.
func reset() -> void:
	set_night(0.0)
	set_gate(0.0)
	light_wall(0)
	boat_light.visible = false
	fox.position = Vector3(-1.1, 0.0, 0.7)


## 0 = evening, 1 = night: the sun, the sky and the fog go down together, the lamps stay.
func set_night(amount: float) -> void:
	sun.light_energy = lerpf(day[0], 0.12, amount)
	sun.light_color = (day[1] as Color).lerp(Color("#8fa8ff"), amount)
	var sky: ShaderMaterial = world.sky.sky_material
	for part: String in NIGHT:
		sky.set_shader_parameter(part, Color(Style3D.STYLES[STYLE].sky[part]).lerp(Color(NIGHT[part]), amount))
	sky.set_shader_parameter("stars", amount)
	sky.set_shader_parameter("clouds", 0.8 * (1.0 - amount))
	world.ambient_light_energy = lerpf(day[2], 0.42, amount)
	world.fog_light_color = (day[3] as Color).lerp(Color("#141a33"), amount)


func set_gate(amount: float) -> void:
	gate_light.light_energy = 3.0 * amount
	gate_glass.scale = Vector3.ONE * maxf(amount, 0.001)


func light_wall(count: int) -> void:
	for i in wall_lamps.size():
		(wall_lamps[i].get_node("Glass") as Node3D).visible = i < count
		(wall_lamps[i].get_child(-1) as Light3D).visible = i < count


func _physics_process(delta: float) -> void:
	var p := yard.player
	var speed := p.flat_speed()
	if speed > 0.3:
		walker.rotation.y = lerp_angle(walker.rotation.y, atan2(-p.velocity.x, -p.velocity.z), 1.0 - exp(-14.0 * delta))
	if not p.is_on_floor():
		_play(walker_moves, "jump")
	elif speed > 0.3:
		_play(walker_moves, "walk", Moves.walk_scale(speed))
	else:
		_play(walker_moves, "idle")
	if p.is_on_floor() and not was_on_floor:
		dust.global_position = p.global_position - Vector3(0, YardPlayer.HEIGHT * 0.5 - 0.05, 0)
		dust.restart()
	was_on_floor = p.is_on_floor()
	var to_player := p.global_position - odrun.global_position
	if Vector2(to_player.x, to_player.z).length() < 4.0:
		odrun.rotation.y = lerp_angle(odrun.rotation.y, atan2(-to_player.x, -to_player.z), 1.0 - exp(-4.0 * delta))
	_play(odrun_moves, "talk" if yard.game.talking and yard.story.box.shown < 1.0 else "idle")
	_move_fox(delta)
	if yard.game.state == RunGame.State.PLAYING and not yard.game.talking:
		brushes.rotation.y += delta * 9.0
	key_model.rotation.y += delta * 1.6
	key_model.position.y = 0.06 * sin(key_model.rotation.y * 1.5)


## The fox only follows. It has no collision, so it can never block the player.
func _move_fox(delta: float) -> void:
	var to := yard.player.global_position - fox.global_position
	to.y = 0.0
	var gap := to.length()
	if gap > FOX_GAP:
		var speed := minf((gap - FOX_GAP) * 3.5, 6.0)
		fox.position += to / gap * speed * delta
		fox.rotation.y = lerp_angle(fox.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-10.0 * delta))
		_play(fox_moves, "walk" if speed > 0.4 else "idle", clampf(speed / 2.2, 0.5, 2.0))
	else:
		_play(fox_moves, "idle")


static func _play(moves: AnimationPlayer, id: String, speed: float = 1.0) -> void:
	moves.speed_scale = speed
	if moves.current_animation != id:
		moves.play(id)
