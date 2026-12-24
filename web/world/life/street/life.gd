extends Node3D
## Brings the street corner of ../../look to life: hands the tools of this folder the lanes, ways and places of that street.
## day.gd and night.gd beside it use it. A street of your own needs a file like this one: read it as the long example.
const Plan := preload("plan.gd")
const LEAST: Dictionary = {"day": Vector3(0.27, 0.29, 0.36), "night": Vector3(0.32, 0.29, 0.31)}      # nobody gets less light than this

var world: Node3D                      ## the still street
var signals: CitySignals
var traffic: CityTraffic
var walkers: CityWalkers
var drift: CityDrift
var birds: CityBirds
var train: CityRide
var hero: CityWalk
var budget: CityBudget
var setting: String = OS.get_environment("SETTING")

var _lights: PackedColorArray = []     ## soft light every two metres
var _night: bool
var _soft_due: float = 0.0
var _simple_hero: bool = false
var _hero_soft := Color(0.4, 0.4, 0.4)


## First: before the street puts down its still cars and lamps.
func begin(street: Node3D) -> void:
	world = street
	_night = world.time == "night"
	world.add_child(self)
	if not CityBudget.SETTINGS.has(setting):
		setting = CityBudget.guess()
	_read_light()
	for one: String in ["signals", "train"]:
		var o: Node3D = world.still.find_child(one, true, false)
		if o == null:
			push_error("made/street.glb is older than the living street: build it again (look/make/all.sh street)")
		elif one == "signals":
			o.queue_free()
		else:
			train = CityRide.new()
			add_child(train)
			o.reparent(train, false)                         # it keeps the place it was built at, the ride moves it
	if train != null:
		train.from = Vector3(-92, 0, 0)
		train.to = Vector3(92, 0, 0)
		train.speed = 13.0
		train.rest = Vector2(12, 30)
		train.back = true

	# what is behind the eye need not be drawn: the long pieces are cut at the crossing, and small things far off throw no shadow
	var corner := func(m: Vector3) -> int: return (1 if m.x > 0.0 else 0) + (2 if m.z > -3.0 else 0)
	var side := func(m: Vector3) -> int: return (0 if m.z < -3.0 else 1) if absf(m.z + 3.0) > absf(m.x) * 0.75 else (2 if m.x < 0.0 else 3)
	for row: Array in [["things", corner], ["props", corner], ["trees", corner], ["ends", side], ["far", side], ["ground", corner], ["things_ends", side], ["trees_ends", side]]:
		var o: Node3D = world.still.find_child(row[0], true, false)
		if o != null:
			_cut(o, row[1], row[0] in ["props", "things_ends", "trees_ends", "ends"])
	_join(["right_far", "left_far", "behind", "roofs"])
	if setting != "high" and _night:                         # the wet road mirrors the houses near the crossing, the lamps and the cars: enough
		for o: Node in world.still.find_children("*", "GeometryInstance3D", true, false):
			if not String(o.name).ends_with("_corner") and o.name != "left_row" and (setting == "light" or o.name != "right_row"):
				(o as GeometryInstance3D).layers = 2
	if setting == "light":
		for n: String in ["right_corner", "things_0_0"]:
			var o: Node3D = world.still.find_child(n, true, false)
			if o != null:
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if setting != "high":
		for n: String in ["left_row", "right_row"]:          # plain boxes (the piece shade) throw the shadow of the houses; here only that of the small ledges is missing
			var o: Node3D = world.still.find_child(n, true, false)
			if o != null:
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	signals = CitySignals.new()
	Plan.lights(signals)
	Plan.lamps(signals, world.facts)
	signals.bright = 8.0 if _night else 2.2
	signals.halos = 0.5 if _night else 0.0
	add_child(signals)

	traffic = CityTraffic.new()
	Plan.lanes(traffic)
	for k: String in ["sedan", "wagon", "van", "cab"]:
		traffic.add_kind(k, "res://made/car_%s.glb" % k, {"sedan": 4.0, "wagon": 2.0, "van": 1.2, "cab": 1.6}[k], 15 if k == "cab" else -1)
	for c: Array in world.facts["cars"]:
		if not c[6]:
			traffic.park(c[4], Vector3(c[0], c[1], c[2]), c[3], traffic.paint_like(Color(String(c[5]))))
	world.facts["cars"] = []
	world.facts["signals"] = []
	traffic.signals = signals
	traffic.soft_light = light_at
	traffic.night = 1.0 if _night else 0.0
	traffic.wet = traffic.night
	traffic.layers = 12
	traffic.ground_layers = 4
	if _night:                                               # what the wet road mirrors is small and blurred: plain bodies do
		traffic.layers = 4
		traffic.mirror_layers = 8
		traffic.mirror_reach = {"light": 15.0, "middle": 30.0, "high": 45.0}[setting]
	traffic.busy = float(CityBudget.SETTINGS[setting]["cars"]) / CityBudget.SETTINGS["high"]["cars"]
	traffic.fill(CityBudget.SETTINGS["high"]["cars"], 3)
	add_child(traffic)

	walkers = CityWalkers.new()
	walkers.without = ["hero"] if setting != "light" else ["hero", "teo", "emil"]      # fewer different people, fewer calls
	Plan.ways(walkers, world.facts)
	walkers.signals = signals
	walkers.cars = traffic
	walkers.soft_light = light_at
	walkers.tone = _tone()
	walkers.layers = 4 if _night else 12
	walkers.far_layers = 4 if _night else 6
	walkers.mirror_layers = 8 if _night and setting != "light" else 0
	walkers.ground_layers = 4
	walkers.dark = 0.6 if _night else 0.34
	if _night:
		walkers.shadow_reach = 0.0
	add_child(walkers)
	Plan.standing(walkers)
	walkers.busy = float(CityBudget.SETTINGS[setting]["people"]) / CityBudget.SETTINGS["high"]["people"]
	walkers.fill(CityBudget.SETTINGS["high"]["people"] - walkers.walkers.size(), 5)
	traffic.people = walkers.on_road

	drift = CityDrift.new()
	drift.wind = Vector3(-0.7, 0, 0.3)
	var l: Vector3 = world.LOOK[world.time].get("steam", Vector3(0.75, 0.78, 0.82))
	drift.steam_light = Color(l.x, l.y, l.z)
	drift.add_leaves(AABB(Vector3(7.0, 0.15, -17), Vector3(8, 4.2, 7)), 16)
	drift.add_leaves(AABB(Vector3(-13, 0.15, -30), Vector3(5, 4.2, 18)), 12)
	add_child(drift)

	birds = CityBirds.new()
	if not _night:
		birds.add_ring(Vector3(2, 27, -46), 13.0, 9)
		birds.add_ring(Vector3(-34, 30, -40), 11.0, 5)
	birds.add_ground(Vector3(10.6, 0.15, -9.7), 0.7, 0 if _night else 5)
	birds.add_ground(Vector3(-15.2, 0.15, -9.8), 0.8, 0 if _night else 4)
	birds.add_ground(Vector3(-11.8, 0.15, 6.0), 0.5, 0)
	birds.busy_places = func() -> PackedVector3Array: return walkers.nearby(Vector3(0, 0, -3), 22.0)
	birds.light = Color(0.55, 0.55, 0.6)
	add_child(birds)


## Last: the hero, the walls and the budget.
func finish() -> void:
	_walls()
	hero = CityWalk.new()
	hero.bound = AABB(Vector3(-46, -5, -50), Vector3(92, 30, 94))
	hero.position = Vector3(-8.3, 0.2, 10.0)
	hero.look_turn = -0.32
	hero.crowd = walkers
	hero.dark = 0.6 if _night else 0.36
	world.add_child(hero)
	if ResourceLoader.exists("res://people/person.gd"):
		_simple_hero = setting == "light" and CityLight.has("hero")
		if _simple_hero:                                     # without the pictures of the fine body: 11 MB less
			var moves: Dictionary = CityLight.book()["hero"]["moves"]
			var body := CityLight.body("hero", "middle")
			for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				var low := String(m.name).to_lower() == "low"      # the low body throws the shadow for the middle one
				m.visible = m.visible or low
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if low else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hero.dress(body, {"walk": moves["walk"]["speed"], "run": moves["run"]["speed"]})
		else:
			hero.dress(load("res://people/person.gd").make("hero"))
		load("res://folk.gd").lit(hero.figure, Vector3(0.4, 0.4, 0.4), true)
		if _simple_hero and _night:
			_mirror_hero()
	hero.figure.rotation.y = hero.look_turn
	hero._shade.layers = 4
	if _night:
		hero.camera.cull_mask &= ~8                          # the bodies for the mirror are not for the eye
	traffic.player = hero
	walkers.watch_out_for = hero
	birds.shy_of = [hero]


## After the mirror and the lamps are there.
func start() -> void:
	budget = CityBudget.new()
	budget.traffic = traffic
	budget.walkers = walkers
	budget.sun = world.sun
	budget.mirror = world.get_node_or_null("mirror")
	budget.view = get_viewport()
	budget.small = [drift, birds]
	budget.watching = OS.get_environment("SETTING") == ""
	budget.changed.connect(func(n: Dictionary) -> void:
		if _night:
			walkers.shadow_reach = 0.0
		_hero_size(n["bodies"]))
	add_child(budget)
	budget.use(setting)
	for i in 900:                                            # half a minute has passed already: everybody is on the way
		run(1.0 / 30.0)


## Everything that thinks, without drawing: for passing time and for measuring.
func run(dt: float) -> void:
	signals.run(dt)
	traffic.run(dt)
	walkers.run(dt)
	if train != null:
		train.run(dt)


## Several shapes far off become one: fewer calls.
func _join(names: Array) -> void:
	var by := {}
	var first: Node3D = null
	for n: String in names:
		var o: MeshInstance3D = world.still.find_child(n, true, false)
		if o == null:
			continue
		first = o if first == null else first
		for i in o.mesh.get_surface_count():
			var m := o.get_active_material(i)
			if not by.has(m):
				by[m] = []
			by[m].append(o.mesh.surface_get_arrays(i))
		o.queue_free()
	for m: Material in by:
		var out: Array = by[m][0].duplicate()
		for a: Array in by[m].slice(1):
			var shift: int = out[Mesh.ARRAY_VERTEX].size()
			for k in Mesh.ARRAY_MAX:
				if out[k] == null or a[k] == null:
					continue
				var row: Variant = a[k].duplicate()
				if k == Mesh.ARRAY_INDEX:
					for i in row.size():
						row[i] += shift
				var both: Variant = out[k].duplicate()
				both.append_array(row)
				out[k] = both
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		var n := MeshInstance3D.new()
		n.name = "joined_%d" % by.keys().find(m)
		n.mesh = mesh
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		first.get_parent().add_child(n)


## One shape becomes several, by where its triangles are.
func _cut(o: MeshInstance3D, which: Callable, no_shadow: bool) -> void:
	for i in o.mesh.get_surface_count():
		var a := o.mesh.surface_get_arrays(i)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var parts := {}
		for k in range(0, t.size(), 3):
			var w: int = which.call((p[t[k]] + p[t[k + 1]] + p[t[k + 2]]) / 3.0)
			if not parts.has(w):
				parts[w] = PackedInt32Array()
			parts[w].append(t[k])
			parts[w].append(t[k + 1])
			parts[w].append(t[k + 2])
		for w: int in parts:
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			var new_of := {}
			var from := PackedInt32Array()
			var list := PackedInt32Array()
			for v: int in parts[w]:
				if not new_of.has(v):
					new_of[v] = from.size()
					from.append(v)
				list.append(new_of[v])
			for k in Mesh.ARRAY_INDEX:
				if a[k] != null and a[k].size() > 0:
					var wide: int = a[k].size() / p.size()
					var row: Variant = a[k].duplicate()
					row.resize(from.size() * wide)
					for v in from.size():
						for q in wide:
							row[v * wide + q] = a[k][from[v] * wide + q]
					out[k] = row
			out[Mesh.ARRAY_INDEX] = list
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			var n := MeshInstance3D.new()
			n.name = "%s_%d_%d" % [o.name, i, w]
			n.mesh = m
			n.material_override = o.get_active_material(i)
			n.layers = o.layers
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if no_shadow else o.cast_shadow
			o.get_parent().add_child(n)
	o.queue_free()


func _hero_size(bodies: String) -> void:
	if _simple_hero or hero.figure == null or not hero.figure.has_method("reach") or not ResourceLoader.exists("res://people/light/city_light.gd"):
		return
	CityLight.machine = bodies
	CityLight.dress(hero.figure)
	load("res://folk.gd").lit(hero.figure, Vector3(0.4, 0.4, 0.4), true)
	if _night:
		_mirror_hero()
	_soft_due = 0.0


## In the wet road he has his far body.
func _mirror_hero() -> void:
	var bones: Skeleton3D = hero.figure.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in hero.figure.find_children("*", "MeshInstance3D", true, false):
		m.layers = 4
	var old := bones.get_node_or_null("Mirror")
	if old != null:
		old.free()
	var q := CityLight.parts("hero")
	var m := MeshInstance3D.new()
	m.name = "Mirror"
	m.mesh = q["far"]
	m.skin = q["skin"]
	m.material_override = CityLight.paint("hero", "far")
	m.layers = 8
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bones.add_child(m)
	m.skeleton = NodePath("..")


## The soft light from all sides at a place, as make/light.py found it.
func light_at(at: Vector3) -> Color:
	var f: Dictionary = world.facts["light_field"]
	var x := clampf((at.x - float(f["x"])) / float(f["step"]), 0.0, float(f["wide"]) - 1.001)
	var z := clampf((at.z - float(f["z"])) / float(f["step"]), 0.0, float(f["deep"]) - 1.001)
	var i := int(x)
	var k := int(z)
	var w := int(f["wide"])
	var a := _lights[k * w + i].lerp(_lights[k * w + i + 1], x - i)
	var b := _lights[(k + 1) * w + i].lerp(_lights[(k + 1) * w + i + 1], x - i)
	return a.lerp(b, z - k)


func _read_light() -> void:
	var f: Dictionary = world.facts.get("light_field", {})
	var dots: Array = f.get("dots", [])
	var least: Vector3 = LEAST.get(world.time, Vector3(0.3, 0.3, 0.33))
	var p: Texture2D = world.picture("baked_" + world.time)
	var image: Image = p.get_image() if p != null else null
	if image != null and image.is_compressed():
		image.decompress()
	var wide := int(world.facts["light_size"])
	var gain := 4.0 * float(world.LOOK[world.time].get("gain", 1.0))
	for d: float in dots:
		var c := Color(least.x, least.y, least.z)
		if d >= 0.0 and image != null:
			c = image.get_pixel(int(d) % wide, int(d) / wide)
			c = Color(clampf(c.r * c.r * gain, least.x, 1.3), clampf(c.g * c.g * gain, least.y, 1.15), clampf(c.b * c.b * gain, least.z, 1.35))
		_lights.append(c)


func _tone() -> Color:
	var s := Color(0, 0, 0)
	for c in _lights:
		s += c
	var m := (s.r + s.g + s.b) / 3.0
	return Color(s.r / m, s.g / m, s.b / m)


## What the hero and his camera bump into: the ground, the kerbs, the houses, posts and trees. The cars bring their own.
func _walls() -> void:
	var body := StaticBody3D.new()
	world.add_child(body)
	_box(body, Vector3(-120, -1, -120), Vector3(120, 0, 120))
	const R: float = 2.8                                      # the kerb is round at the corners
	for q: Array in [[6.5, 1.0, -9.0, -1.0], [-7.0, -1.0, -9.0, -1.0], [6.5, 1.0, 3.0, 1.0], [-7.0, -1.0, 3.0, 1.0]]:
		var x: float = q[0]
		var a: float = q[1]
		var z: float = q[2]
		var b: float = q[3]
		_box(body, Vector3(x + a * R, -0.5, z), Vector3(x + a * 82.0, 0.15, z + b * 50.0))
		_box(body, Vector3(x, -0.5, z + b * R), Vector3(x + a * 82.0, 0.15, z + b * 50.0))
		_pole(body, Vector3(x + a * R, -0.5, z + b * R), R, 0.65)
	for s: Array in world.facts["solid"]:
		_box(body, Vector3(s[0], -0.5, s[2]), Vector3(s[1], s[4], s[3]))
	for p: Array in world.facts["posts"]:
		_pole(body, Vector3(p[0], 0, p[1]), p[2], p[3])


func _box(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = (b - a).abs()
	c.position = (a + b) / 2.0
	body.add_child(c)


func _pole(body: StaticBody3D, foot: Vector3, thick: float, high: float) -> void:
	var c := CollisionShape3D.new()
	c.shape = CylinderShape3D.new()
	(c.shape as CylinderShape3D).radius = thick
	(c.shape as CylinderShape3D).height = high
	c.position = foot + Vector3.UP * high / 2.0
	body.add_child(c)


func _process(dt: float) -> void:
	_soft_due -= dt
	if hero != null and hero.figure != null and _soft_due <= 0.0:
		_soft_due = 0.1
		_hero_soft = _hero_soft.lerp(light_at(hero.global_position), 0.4)
		for o: MeshInstance3D in hero.figure.find_children("*", "MeshInstance3D", true, false):
			o.set_instance_shader_parameter("street_soft", Vector3(_hero_soft.r, _hero_soft.g, _hero_soft.b))
