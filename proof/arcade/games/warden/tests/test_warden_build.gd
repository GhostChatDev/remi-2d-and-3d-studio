extends TestKit
## The builder: every face of a solid looks outwards (a face turned round is a hole in the picture), and pieces are joined into few meshes.


func _outwards(b: WarBuild, at: Vector3) -> int:
	var wrong: int = 0
	for key: Vector3i in b.batches:
		var c: WarBuild.Batch = b.batches[key]
		for i in range(0, c.verts.size(), 3):
			var mid: Vector3 = (c.verts[i] + c.verts[i + 1] + c.verts[i + 2]) / 3.0
			var cross: Vector3 = (c.verts[i + 2] - c.verts[i]).cross(c.verts[i + 1] - c.verts[i])
			if cross.length() > 0.00001 and cross.dot(mid - at) <= 0.0:
				wrong += 1
	return wrong


func _new() -> WarBuild:
	var solids := StaticBody3D.new()
	root.add_child(solids)
	return WarBuild.new(solids)


func run() -> void:
	var at := Vector3(3, 4, 5)
	var b := _new()
	b.box(at, Vector3(2, 1, 3), Color.GRAY, Basis(Vector3.UP, 0.4))
	check(_outwards(b, at) == 0, "a block: %d faces look inwards" % _outwards(b, at))
	b = _new()
	b.rock(at, Vector3(2, 1.5, 2), Color.GRAY)
	check(_outwards(b, at) == 0, "a boulder: %d faces look inwards" % _outwards(b, at))
	b = _new()
	b.turned(at, [[0, 1.0], [2.0, 0.6]], 8, Color.GRAY)
	check(_outwards(b, at + Vector3(0, 0.9, 0)) == 0, "a pillar: %d faces look inwards" % _outwards(b, at + Vector3(0, 0.9, 0)))
	b = _new()
	for i in 60:
		b.block(Vector3(i % 8, 0, i / 8.0), Vector3.ONE, Color.GRAY)
	check(b.pieces == 60 and b.batches.size() == 1 and b.solids.get_child_count() == 60, "60 blocks: one mesh, 60 shapes")
