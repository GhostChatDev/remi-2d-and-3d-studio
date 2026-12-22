class_name Gallery
extends Node3D
## The handbook's shared scene in 3D: a wanderer with a lantern, a fox and a ruined tower at dusk.
## Same models every time; only the Style3D entry changes.

const TOWER: Vector3 = Vector3(5.2, 0.0, -13.0)

var style: String = "01-low-poly-flat"
var mats: Dictionary
var triangles: int = 0


static func path_x(z: float) -> float:
	return lerpf(-1.0, TOWER.x, smoothstep(2.0, -11.0, z)) + 1.1 * sin(z * 0.45) * smoothstep(-11.0, -3.0, z)


static func height(x: float, z: float) -> float:
	var far := smoothstep(-6.0, -40.0, z)
	var bumps := 0.22 * sin(x * 0.55 + 1.0) * cos(z * 0.5) + 0.10 * sin(x * 1.7) * sin(z * 1.3)
	var hill := 1.5 * exp(-Vector2(x - TOWER.x, z - TOWER.z).length_squared() / 60.0)
	var walk := smoothstep(0.6, 2.4, absf(x - path_x(z)))
	return bumps * walk + hill + far * (1.5 + 2.2 * sin(x * 0.13 + 2.0) + 1.4 * sin(x * 0.27)) - 0.05 * (1.0 - walk)


static func paint(x: float, z: float) -> Color:
	var d := absf(x - path_x(z)) + 0.25 * sin(x * 3.0 + z * 4.0)
	var grass := Color("#5f7f45").lerp(Color("#87934d"), 0.5 + 0.5 * sin(x * 0.7 + z * 0.4))
	return Color("#b08d66") if d < 0.75 else grass


func _ready() -> void:
	mats = Style3D.materials(style)
	var facet: bool = Style3D.STYLES[style].get("facet", false)
	var g := Geo.new(facet, 21)
	Props.ground(g, Vector2(-45, -60), Vector2(45, 8), 0.5, height, paint)
	_done(g, "Ground")
	g = Geo.new(facet, 22)
	var glow := Geo.new(facet, 23)
	Props.tower(g, glow, 2.3, 6.8)
	_done(g, "Tower", TOWER + Vector3(0, height(TOWER.x, TOWER.z) - 0.15, 0))
	glow.node(self, mats.glow, "TowerGlow", TOWER + Vector3(0, height(TOWER.x, TOWER.z) - 0.15, 0))
	g = Geo.new(facet, 24)
	for t: Array in [[-6.2, -3.5, 6.5], [-8.2, -6.5, 8.0], [-5.4, -9.5, 7.0], [-10.5, -3.0, 7.5], [-3.6, -15.0, 6.5], [9.6, -8.0, 7.5], [11.8, -11.0, 9.0],
			[8.2, -3.6, 5.6], [-9.0, -14.0, 9.0], [-13.0, -10.0, 9.0], [13.5, -6.0, 8.0], [0.6, -19.0, 6.0], [10.4, -17.0, 9.0], [-6.5, -20.0, 8.0], [14.5, -15.0, 9.5], [-15.0, -18.0, 9.5]]:
		Props.pine(g, Vector3(t[0], height(t[0], t[1]) - 0.1, t[1]), t[2], Color("#3f6350").lerp(Color("#5b7a4a"), g.rng.randf()))
	for i in 26:
		var x := g.rng.randf_range(-9.0, 10.0)
		var z := g.rng.randf_range(-12.0, 3.5)
		if absf(x - path_x(z)) > 1.2:
			Props.rock(g, Vector3(x, height(x, z), z), g.rng.randf_range(0.1, 0.38), Props.STONE)
	_done(g, "Trees")
	g = Geo.new(facet, 25)
	for i in 1500:
		var x := g.rng.randf_range(-9.0, 10.0)
		var z := g.rng.randf_range(-13.0, 4.5)
		if absf(x - path_x(z)) > 0.95:
			Props.grass(g, Vector3(x, height(x, z) - 0.02, z), g.rng.randf_range(0.14, 0.36), g.vary(Color("#7c9a4c").lerp(Color("#b7a552"), g.rng.randf() * 0.7)))
	_done(g, "Grass")
	g = Geo.new(facet, 26)
	for layer in 3:   # far ridges
		for i in 16:
			var x := -110.0 + i * 15.0 + g.rng.randf_range(-5, 5)
			var h := g.rng.randf_range(9.0, 19.0) + layer * 7.0
			var peak := func(p: Vector3) -> Vector3: return p * (1.0 + 0.16 * sin(p.x * 0.7 + p.z * 0.9 + x))
			g.lathe(Transform3D(Basis(), Vector3(x, -3.0, -70.0 - layer * 28.0)), [Vector2(h * 1.5, 0), Vector2(h * 0.8, h * 0.5), Vector2(h * 0.25, h * 0.88), Vector2(0, h)], 9, Color("#6d6a86"), peak)
	_done(g, "Ridges")
	var walker := People.build(People.WALKER, mats, facet)
	walker.position = Vector3(-1.75, height(-1.75, 0.6) + 0.02, 0.6)
	walker.rotation.y = -PI * 0.5 - 0.55 + PI * 0.05
	add_child(walker)
	_pose(walker, {"Hips/ArmR": [0.75, -0.2], "Hips/ArmL": [-0.35, -0.12], "Hips/LegL": [0.42, 0.0], "Hips/LegR": [-0.38, 0.0], "Hips/Head": [0.0, 0.0]})
	var lamp: Node3D = walker.get_node("Hips/ArmR/Lantern")
	lamp.rotation.x = -0.75
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb45c")
	light.light_energy = 2.2
	light.omni_range = 5.5
	light.position = Vector3(0, -0.24, 0)
	lamp.add_child(light)
	var fox := People.fox(mats, facet)
	fox.position = Vector3(0.35, height(0.35, 1.0) + 0.0, 1.0)
	fox.rotation.y = -PI * 0.5 - 0.5
	add_child(fox)
	_pose(fox, {"Hips/LegL": [0.35, 0], "Hips/LegR": [-0.3, 0], "Hips/BackL": [-0.35, 0], "Hips/BackR": [0.3, 0]})
	(fox.get_node("Hips/Head") as Node3D).rotation = Vector3(0.12, 0.9, 0)
	Style3D.light_up(self, style, Vector3(-7.0, 6.0, -3.5) if style != "05-toy-diorama" else Vector3(-5.0, 8.0, 5.0))
	var fill := OmniLight3D.new()   # a soft light by the camera, so faces are never lost
	fill.light_color = Color("#cfd8ff")
	fill.light_energy = 0.0 if style == "12-silhouette-fog" else 0.9
	fill.light_specular = 0.0
	fill.omni_range = 9.0
	fill.position = Vector3(1.0, 3.0, 5.5)
	add_child(fill)
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.7, 1.35, 6.9), Vector3(0.75, 2.25, -4.0))
	camera.current = true


func _done(g: Geo, n: String, pos: Vector3 = Vector3.ZERO) -> void:
	triangles += g.triangles()
	g.node(self, mats.main, n, pos)


func _pose(who: Node3D, pose: Dictionary) -> void:
	for p: String in pose:
		(who.get_node(p) as Node3D).rotation = Vector3(pose[p][0], 0, pose[p][1])
