class_name WarWorld
extends Node3D
## The whole island as one scene without a loading screen between places: ground, cave, ruins, sea, plants, lights, ways for the foes.
## build() is a coroutine: it gives the loading screen a picture between its parts.

signal progress(share: float, what: String)

const LAYER: int = 1                 ## physics layer of everything that never moves
const LAYER_HERO: int = 2
const LAYER_FOE: int = 4
const LAYER_THING: int = 8           ## stones, crates, gates: things that can move
const LAYER_LIMB: int = 16           ## the bodies of the fallen touch only the ground
const LAYER_SIGHT: int = 32          ## what only stops the camera
const RIM: float = 5.9               ## metres around the middle of the shaft that nobody walks on
const FAR: Dictionary = {"low": 62.0, "medium": 90.0, "high": 130.0}
const GRASS_FAR: Dictionary = {"low": 26.0, "medium": 42.0, "high": 60.0}

var solids := StaticBody3D.new()
var mood := WarMood.new()
var walk: NavigationRegion3D
var stones: Array[MeshInstance3D] = []
var grass: Array[MultiMeshInstance3D] = []
var lamps: Array[OmniLight3D] = []
var ruins: WarBuild
var bake_ms: int = 0
var doors: Dictionary[String, Array] = {}     ## links and decks that are only ways while they are open


func build() -> void:
	solids.collision_layer = LAYER
	solids.collision_mask = 0
	solids.add_to_group("war_walk")
	add_child(solids)
	add_child(mood)
	progress.emit(0.05, "sea")
	await get_tree().process_frame
	var land := Node3D.new()
	add_child(land)
	WarLand.build(land, solids, Rect2(-52.5, -193.5, 105, 241.5), WarIsle.ground, WarLand.paint_isle, func(x: float, z: float) -> bool: return WarIsle.in_hole(x, z) or WarIsle.ground(x, z) < -4.9, false, 150.0)
	progress.emit(0.3, "cave")
	await get_tree().process_frame
	var hide := func(x: float, z: float) -> bool: return WarIsle.cave_floor(x, z) > WarIsle.cave_roof(x, z) + 1.6
	WarLand.build(land, solids, Rect2(-39, -105, 75, 64.5), WarIsle.cave_floor, WarLand.paint_cave, hide, false, 90.0)
	WarLand.build(land, solids, Rect2(-39, -105, 75, 64.5), WarIsle.cave_roof, WarLand.paint_roof, func(x: float, z: float) -> bool: return hide.call(x, z) or Vector2(x, z + 94.0).length() < 5.3, true, 90.0)
	for n: Node in land.get_children():
		stones.append(n)
	progress.emit(0.5, "ruins")
	await get_tree().process_frame
	ruins = WarBuild.new(solids)
	WarRuins.new(ruins).build_all()
	stones.append_array(ruins.finish(self, 130.0))
	progress.emit(0.7, "grass")
	await get_tree().process_frame
	_grass()
	_water()
	_lamps()
	progress.emit(0.8, "ways")
	await get_tree().process_frame
	await get_tree().physics_frame
	_ways()
	for i in 30:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(walk.get_navigation_map()) > 0:
			break


func _grass() -> void:
	var ask := func(x: float, z: float) -> Array:
		var y: float = WarIsle.ground(x, z)
		if y < 1.5 or (y > 6.5 and y < 21.5) or WarIsle.in_hole(x, z):
			return [y, 0.0, Color.WHITE]
		var steep: float = absf(WarIsle.ground(x + 0.7, z) - y) + absf(WarIsle.ground(x, z + 0.7) - y)
		var n: float = WarIsle.noise(x * 1.7 + 30.0, z * 1.7)
		var thick: float = clampf(0.75 - n * 2.4, 0.0, 1.0) * smoothstep(1.0, 0.45, steep) * smoothstep(1.2, 2.6, WarLand.on_path(x, z) + n)
		if Vector2(x, z + 160.0).length() < 18.0 or Vector2(x, z + 118.0).length() < 5.6:
			thick = 0.0
		return [y - 0.04, thick, Color(0.50, 0.58, 0.28) if y < 14.0 else Color(0.42, 0.46, 0.33)]
	grass = WarLand.grass(self, Rect2(-42, -140, 84, 172), ask, 900, 60.0, 5)
	var glow := func(x: float, z: float) -> Array:
		var c: Vector3 = WarIsle.cave(x, z)
		return [WarIsle.cave_floor(x, z) - 0.03, smoothstep(-3.6, -1.4, c.x) * 0.8 if c.x < 0.3 else 0.0, Color(0.20, 0.62, 0.62)]
	grass.append_array(WarLand.grass(self, Rect2(-38, -102, 72, 60), glow, 420, 40.0, 6))


func _water() -> void:
	for lake: bool in [false, true]:
		var b := WarBuild.Batch.new()
		var half: float = 6.6 if lake else 165.0
		var mid := Vector2(9, -63) if lake else Vector2(0, -20)
		var cells: int = 10 if lake else 66
		var wide: float = half * 2.0 / cells
		var level: float = -3.35 if lake else -0.1
		for j in cells:
			for i in cells:
				var x: float = mid.x - half + i * wide
				var z: float = mid.y - half + j * wide
				if not lake and z < WarIsle.CLIFF - 6.0 and z > -108.0 and absf(x) < 37.0:
					continue            # the cave lies under the level of the sea
				for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var p := Vector3(x + o.x * wide, level, z + o.y * wide)
					var under: float = level - (WarIsle.cave_floor(p.x, p.z) if lake else WarIsle.ground(p.x, p.z))
					b.verts.append(p)
					b.normals.append(Vector3.UP)
					b.uv.append(Vector2.ZERO)
					b.colors.append(Color(clampf(1.0 - under / (1.2 if lake else 3.2), 0.0, 1.0), 0, 0))
		var node: MeshInstance3D = WarBuild.mesh_node(b, self, 0.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://games/warden/shaders/war_water.gdshader")
		if lake:
			for k: Array in [["deep", Color(0.02, 0.16, 0.22)], ["shallow", Color(0.10, 0.62, 0.62)], ["foam", Color(0.55, 1.0, 0.9)], ["glow", 0.55], ["wild", 0.0]]:
				m.set_shader_parameter(k[0], k[1])
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Few lamps with a wide reach: a mesh takes at most 8 of them in this renderer.
func _lamps() -> void:
	for l: Array in [
		[Vector3(9, -0.6, -63), Color("4ff0dc"), 13.0, 2.2], [Vector3(-5, 0.6, -56), Color("ffb45a"), 9.0, 1.6], [Vector3(3, 1.0, -73), Color("b77cff"), 9.0, 1.7],
		[Vector3(-16, 1.6, -64.5), Color("4ff0dc"), 8.0, 1.6], [Vector3(-27, 3.0, -71), Color("c79aff"), 15.0, 4.2], [Vector3(2, -0.6, -84), Color("4ff0dc"), 8.0, 1.6],
		[Vector3(0, 3.0, -94), Color("a8ccff"), 12.0, 2.6], [Vector3(14, -0.4, -80), Color("b77cff"), 9.0, 1.6], [Vector3(26, 1.8, -62), Color("4ff0dc"), 10.0, 1.6],
		[Vector3(6, 5.0, -45), Color("ffb45a"), 9.0, 1.4], [Vector3(19, 0.4, -73), Color("ffd27a"), 6.0, 1.6], [Vector3(27, 4.6, -42), Color("ffb45a"), 7.0, 1.2]] + WarRuins.bowls().map(func(at: Vector3) -> Array: return [at + Vector3(0, 1.2, 0), Color("ff9a44"), 15.0, 2.2]):
		lamp(l[0], l[1], l[2], l[3])


func lamp(at: Vector3, color: Color, reach: float, power: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = color
	o.omni_range = reach
	o.light_energy = power * 2.6
	o.omni_attenuation = 1.2
	o.distance_fade_enabled = true
	o.distance_fade_begin = 38.0
	o.distance_fade_length = 10.0
	add_child(o)
	lamps.append(o)
	return o


## The ground foes can walk on, worked out from the collision shapes. Needs no screen, so tests use the same ways as the game.
func _ways() -> void:
	var from: int = Time.get_ticks_msec()
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	mesh.geometry_source_group_name = "war_walk"
	mesh.geometry_collision_mask = LAYER
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.5
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.5
	mesh.agent_max_slope = 42.0
	mesh.region_min_size = 12.0
	walk = NavigationRegion3D.new()
	walk.navigation_mesh = mesh
	add_child(walk)
	# joined at once instead of on another thread: a foe that asks in the first steps would get an empty way
	NavigationServer3D.map_set_use_async_iterations(walk.get_navigation_map(), false)
	NavigationServer3D.region_set_use_async_iterations(walk.get_rid(), false)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, self)
	for g: Array in WarSpots.GATES:
		_doorway(source, g)
	# no way over the low stones around the shaft: one step too far there is a fall into the deep
	var rim := PackedVector3Array()
	for i in 16:
		rim.append(Vector3(WarIsle.SHAFT.x + cos(TAU * i / 16.0) * RIM, 22.0, WarIsle.SHAFT.z + sin(TAU * i / 16.0) * RIM))
	source.add_projected_obstruction(rim, 22.0, 3.0, true)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	walk.navigation_mesh = mesh
	for b: Array in WarSpots.BRIDGES:
		var at: Vector3 = b[1]
		_deck(b[0], at + Vector3(0, 0.1, 0), float(b[3]) * 0.5 - 0.5, float(b[2]))
	bake_ms = Time.get_ticks_msec() - from


## A gate cuts the way in two; a link joins it again while the gate is open. Baking again for each gate would cost 200 ms every time.
func _doorway(source: NavigationMeshSourceGeometryData3D, g: Array) -> void:
	var at: Vector3 = WarSpots.place(g[1])
	var turn := Basis(Vector3.UP, deg_to_rad(g[4]))
	var side: Vector3 = turn.x * (float(g[2]) * 0.5 + 0.8)
	var deep: Vector3 = turn.z * 0.35
	source.add_projected_obstruction(PackedVector3Array([at - side - deep, at + side - deep, at + side + deep, at - side + deep]), at.y - 1.5, 4.5, true)
	_way_over(g[0], at - turn.z * 1.1 + Vector3(0, 0.2, 0), at + turn.z * 1.1 + Vector3(0, 0.2, 0))


## The deck of a bridge is a piece of ground of its own with a short link at each end. One long link would do for a path, but whoever
## stands in the middle of it is off the map and is sent back to its start.
func _deck(id: String, at: Vector3, half: float, long: float) -> void:
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([at + Vector3(-half, 0, 0.6), at + Vector3(half, 0, 0.6), at + Vector3(half, 0, long - 0.6), at + Vector3(-half, 0, long - 0.6)])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	var r := NavigationRegion3D.new()
	r.navigation_mesh = mesh
	r.enabled = false
	add_child(r)
	NavigationServer3D.region_set_use_async_iterations(r.get_rid(), false)
	doors[id] = [r]
	_way_over(id, at + Vector3(0, 0, -1.6), at + Vector3(0, 0, 0.7))
	_way_over(id, at + Vector3(0, 0, long - 0.7), at + Vector3(0, 0, long + 1.6))


func _way_over(id: String, from: Vector3, to: Vector3) -> void:
	var l := NavigationLink3D.new()
	l.start_position = from
	l.end_position = to
	l.enabled = false
	add_child(l)
	doors[id] = doors.get(id, []) + [l]


## A gate or a bridge is open now, or shut again.
func open_way(id: String, on: bool) -> void:
	for way: Node3D in doors[id]:
		if way.get("enabled") != on:
			way.set("enabled", on)


## How far things are drawn. The mist hides the edge.
func set_reach(level: String) -> void:
	for m: MeshInstance3D in stones:
		m.visibility_range_end = FAR[level]
	for g: MultiMeshInstance3D in grass:
		g.visibility_range_end = GRASS_FAR[level]
		g.multimesh.visible_instance_count = -1 if level == "high" else int(g.multimesh.instance_count * (0.7 if level == "medium" else 0.4))
