extends SceneTree
func _initialize(): _go.call_deferred()
func _tris(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count(): var a := m.surface_get_arrays(i); n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return n
func _go():
	GameData.LAND = GameData.ISLES.village.land; GameData.THINGS = GameData.ISLES.village.things
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	for i in 20: await physics_frame
	var by := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if n.is_queued_for_deletion(): continue
		var t := 0; var k := ""
		if n is MultiMeshInstance3D: t = _tris(n.multimesh.mesh) * n.multimesh.instance_count; k = "many %d x %d" % [n.multimesh.instance_count, _tris(n.multimesh.mesh)]
		elif n is MeshInstance3D and n.mesh != null: t = _tris(n.mesh); k = "%s/%s" % [n.get_parent().get_parent().name if n.has_meta("pieces") else n.get_parent().name, n.name]
		by[k] = by.get(k, 0) + t
	var rows := by.keys(); rows.sort_custom(func(a, b): return by[a] > by[b])
	for r in rows.slice(0, 12): print("TRI ", by[r], " ", r)
	quit()
