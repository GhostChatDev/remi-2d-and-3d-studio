extends TestKit
## The island as rules: the ways for foes are baked by code and lead where they should, and do not lead where a power is needed.

var world: WarWorld


## The end of the way from a to b, and how far from b it stops.
func short_of(a: Vector3, b: Vector3) -> float:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(world.walk.get_navigation_map(), a, b, true)
	return INF if way.is_empty() else way[way.size() - 1].distance_to(b)


func ground(x: float, z: float) -> Vector3:
	return Vector3(x, WarIsle.ground(x, z), z)


func cave(x: float, z: float) -> Vector3:
	return Vector3(x, WarIsle.cave_floor(x, z), z)


func run() -> void:
	SndBox.add("war_thunder", null)
	world = WarWorld.new()
	root.add_child(world)
	await world.build()
	await frames(4)
	print("ways: %d polygons in %d ms; %d pieces in %d meshes" % [world.walk.navigation_mesh.get_polygon_count(), world.bake_ms, world.ruins.pieces, world.stones.size()])
	check(world.walk.navigation_mesh.get_polygon_count() > 300, "the ways are baked without a screen")
	check(world.ruins.pieces > 8 * world.stones.size(), "at least 8 pieces share a mesh")
	var start: Vector3 = ground(0, 29)
	for goal: Array in [["the ferry court", ground(4, 12)], ["the chapel", ground(-22, 4)], ["the wreck", ground(23, 9)]]:
		check(short_of(start, goal[1]) < 1.2, "from the beach to %s on foot" % goal[0])
	check(short_of(start, ground(6, -29)) > 6.0, "nobody walks over the tide to the cliff before the bridge is down")
	near(short_of(ground(6, -29), cave(-4, -58)), 0.0, 1.2, "the great gate leads down to the hall without any key")
	check(short_of(ground(6, -29), cave(-26, -69)) > 3.0, "a shut gate cuts the way to the west gallery")
	for id: String in world.doors:
		world.open_way(id, true)
	await frames(3)
	for goal: Array in [["the hall", cave(-4, -58)], ["the west gallery", cave(-26, -69)], ["the shaft", cave(0, -92)], ["the small door", cave(27, -46)]]:
		check(short_of(ground(6, -29), goal[1]) < 1.2, "from the great gate to %s" % goal[0])
	check(short_of(cave(0, -92), ground(13, -91)) > 8.0, "the Crown is only reached with the wind")
	check(short_of(ground(13, -91), ground(-7, -96)) < 1.2 and short_of(ground(13, -91), ground(0, -118)) < 1.2, "the second bridge joins the two sides of the Crown")
	var least: float = INF
	var past: PackedVector3Array = NavigationServer3D.map_get_path(world.walk.get_navigation_map(), ground(13, -91), ground(-8, -91), true)
	for i in past.size() - 1:
		for k in 21:
			var p: Vector3 = past[i].lerp(past[i + 1], k / 20.0)
			least = minf(least, Vector2(p.x - WarIsle.SHAFT.x, p.z - WarIsle.SHAFT.z).length())
	check(past.size() > 1 and least > 5.6, "the way past the shaft keeps off its rim (%.1f m from the middle)" % least)
	world.open_way("rift", false)
	await frames(3)
	check(short_of(ground(13, -91), ground(0, -118)) > 5.0, "without it the rift cuts the Crown")
	check(short_of(ground(-7, -111), ground(0, -152)) < 1.5, "from the high court up to the beacon")
	world.open_way("tide", true)
	await frames(3)
	var way: PackedVector3Array = NavigationServer3D.map_get_path(world.walk.get_navigation_map(), Vector3(10, 2.4, -14), ground(6, -29), true)
	check(way.size() > 1 and way[1].z < -14.0, "whoever stands on the bridge goes on over it")
	# rays: the ground is where the numbers say, all over the place
	await frames(2)
	var space := world.get_world_3d().direct_space_state
	# the roof of the ferry house stops nobody but the camera, which must not look through it
	var roof := PhysicsRayQueryParameters3D.create(Vector3(-7.4, 9, 12.3), Vector3(-7.4, 4.4, 12.3), WarWorld.LAYER_SIGHT)
	check(not space.intersect_ray(roof).is_empty(), "the roof of the ferry house is in the way of the camera")
	roof.collision_mask = WarWorld.LAYER
	check(space.intersect_ray(roof).is_empty(), "and of nobody else")
	var off: int = 0
	for i in 200:
		var x: float = -30.0 + fmod(i * 7.31, 60.0)
		var z: float = 30.0 - fmod(i * 11.7, 155.0)
		if WarIsle.in_hole(x, z):
			continue
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -10, z), 1))
		var steep: float = absf(WarIsle.ground(x, z - 1.5) - WarIsle.ground(x, z + 1.5))
		if hit.is_empty() or hit.position.y < WarIsle.ground(x, z) - 0.8 - steep:
			off += 1

	check(off == 0, "a ray from the sky always meets the ground (%d misses)" % off)
	check(WarIsle.place(Vector3(0, 3, 10)) == "shore" and WarIsle.place(cave(0, -60)) == "cave" and WarIsle.place(ground(0, -118)) == "crown", "every place has its name")
	check(WarIsle.lost(Vector3(0, -2, -16)) and WarIsle.lost(Vector3(20, 4, -103)) and not WarIsle.lost(cave(0, -92)) and not WarIsle.lost(cave(9, -63)), "the sea and the rift are deadly, the cave is not")
	world.free()
