extends TestKit
## Runs inside a small game with the kit `rig` (test_people.gd makes it). The folder with the people is the word after "--".

const POSES: Array = [["guard_idle", 0.0], ["idle", 0.0], ["walk_f", 0.4], ["hook", 0.6], ["high_kick", 0.6], ["low_kick", 0.6], ["uppercut", 0.6], ["hit_high", 0.5], ["crouch", 0.5], ["knee", 0.5], ["jump", 0.5], ["win", 0.7]]

var _shapes: Dictionary = {}


func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var names: Array = Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".glb"))
	check(names.size() >= 12, "%d people" % names.size())
	var all: int = 0
	for file in DirAccess.get_files_at(folder):
		all += FileAccess.get_file_as_bytes(folder.path_join(file)).size() if not file.ends_with(".import") else 0
	check(all < 7 * 1024 * 1024, "together %.2f MB" % (all / 1048576.0))
	for file: String in names:
		_one(folder.path_join(file))
	_black()


func _one(path: String) -> void:
	var who := path.get_file().get_basename()
	var size: int = 0
	for end: String in [".glb", "_skin.webp", "_depth.webp"]:
		size += FileAccess.get_file_as_bytes(path.get_basename() + end).size()
	var body := RigBody3.build(RigFlesh.look(path))
	root.add_child(body)
	var flesh := RigFlesh.wear(body, path)
	var tris: Array[int] = [0, 0]
	var bones: int = 0
	for part: Dictionary in RigFlesh._open(path).parts:
		var mesh: Mesh = part.mesh
		for i in mesh.get_surface_count():
			tris[1 if String(part.name).ends_with("_light") else 0] += (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			bones = maxi(bones, mesh.surface_get_arrays(i)[Mesh.ARRAY_BONES].size() / mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size())
	check(tris[0] <= 24000 and tris[1] <= 12000 and bones == 4 and size < 700 * 1024, "%s: %d triangles, %d for phones, %d bones a point, %d KB" % [who, tris[0], tris[1], bones, size / 1024])
	var shapes: Array = RigFlesh.SHAPES.filter(func(s: String) -> bool: return flesh.meshes.face.find_blend_shape_by_name(s) >= 0)
	check(shapes.size() == 10 and (flesh.info.cloth as Array).size() > 0, "%s has all ten faces and is dressed" % who)
	_places(body, flesh, who)
	_cover(body, flesh, who)
	body.snap("guard_idle", "loop", 0.0)
	_shapes[who] = _shape(body, flesh)
	body.free()


func _snap(body: RigBody3, clip: String, t: float) -> void:
	var c := RigClips.find(clip)
	body.snap(clip, "loop" if c.kind == "loop" else "stun" if c.kind == "stun" else "active", t)
	RigFlesh.of(body)._process(0.0)


## Places of all points of one surface as the bones carry them now; `moved` adds one shape in full. Turned normals too if asked.
func _posed(body: RigBody3, m: MeshInstance3D, surface: int, moved: String = "", normals: Array = []) -> PackedVector3Array:
	var a: Array = m.mesh.surface_get_arrays(surface)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if moved != "":
		p = m.mesh.surface_get_blend_shape_arrays(surface)[m.find_blend_shape_by_name(moved)][Mesh.ARRAY_VERTEX]
		if m.mesh.get_blend_shape_mode() == Mesh.BLEND_SHAPE_MODE_RELATIVE:
			for i in p.size():
				p[i] += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]
	var by: Array[Transform3D] = []
	for b in m.skin.get_bind_count():
		by.append(body.skeleton.get_bone_global_pose(_bone(body, m, b)) * m.skin.get_bind_pose(b))
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var out := PackedVector3Array()
	out.resize(p.size())
	for i in p.size():
		var at := Vector3.ZERO
		var turned := Vector3.ZERO
		for k in 4:
			var w: float = weights[i * 4 + k]
			if w > 0.0:
				at += by[joints[i * 4 + k]] * p[i] * w
				if not normals.is_empty():
					turned += by[joints[i * 4 + k]].basis * (normals[0] as PackedVector3Array)[i] * w
		out[i] = at
		if not normals.is_empty():
			normals[1][i] = turned
	return out


func _surface(m: MeshInstance3D, id: String) -> int:
	for i in m.mesh.get_surface_count():
		if m.mesh.surface_get_name(i) == id:
			return i
	return -1


## In every clip her fist is where the fist of the plain body is, and her feet where its feet are: so blows and rules stay true.
func _places(body: RigBody3, flesh: RigFlesh, who: String) -> void:
	var worst: Array[float] = [0.0, 0.0, 0.0]
	var fists: int = 0
	var clips: Array = RigClips.names() if who == "mara" else ["guard_idle"]
	for clip: String in clips:
		_snap(body, clip, 0.5)
		var off := Vector3.ZERO
		if flesh.meshes.hands.get_blend_shape_value(flesh.meshes.hands.find_blend_shape_by_name("fist_r")) > 0.9:
			fists += 1
			off = _box(body, flesh.meshes.hands, RigBones.HAND_R, RigBones.THUMB_R, "fist_r").get_center() - _box(body, body.skin, RigBones.HAND_R, RigBones.THUMB_R).get_center()
		worst[0] = maxf(worst[0], off.length())
		for bone: int in [RigBones.FOOT_L, RigBones.FOOT_R]:
			var plain := _box(body, body.skin, bone, bone + 1)
			var hers := _box(body, flesh.meshes.body, bone, bone + 1)
			off = hers.get_center() - plain.get_center()
			worst[1] = maxf(worst[1], Vector2(off.x, off.z).length())
			worst[2] = maxf(worst[2], absf(hers.position.y - plain.position.y))
	check(fists > clips.size() / 3 and worst[0] < 0.015, "%s: her fist is at the fist of the plain body in %d of %d clips that make one, at most %.1f cm off" % [who, fists, clips.size(), worst[0] * 100])
	check(worst[1] < 0.015 and worst[2] < 0.006, "%s: her feet stand where its feet do: at most %.1f cm off, soles %.1f cm" % [who, worst[1] * 100, worst[2] * 100])


## The box around the points that hang on the bones first..last, seen from the first. Of a hand only what lies past the wrist.
func _box(body: RigBody3, m: MeshInstance3D, first: int, last: int, moved: String = "") -> AABB:
	var out := AABB()
	var none: bool = true
	var turn: Basis = body.solved().turn[first]
	if first == RigBones.HAND_R:                           # along the arm, across the palm, through it
		turn *= Basis(RigBones.arm_dir(1.0), Vector3.FORWARD, RigBones.arm_dir(1.0).cross(Vector3.FORWARD))
	var root_: Vector3 = body.solved().place[first] * turn
	for i in m.mesh.get_surface_count():
		var joints: PackedInt32Array = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_BONES]
		var p := _posed(body, m, i, moved)
		for k in p.size():
			var bone: int = _bone(body, m, joints[k * 4])
			var at: Vector3 = p[k] * turn
			if bone >= first and bone <= last and (first != RigBones.HAND_R or at.x - root_.x > 0.03):
				out = AABB(at, Vector3.ZERO) if none else out.expand(at)
				none = false
	return out


func _bone(body: RigBody3, m: MeshInstance3D, bind: int) -> int:
	var id := m.skin.get_bind_name(bind)
	return body.skeleton.find_bone(id) if id != &"" else m.skin.get_bind_bone(bind)


## Skin that lies under cloth stays there: each covered point of the skin against the cloth above it.
func _cover(body: RigBody3, flesh: RigFlesh, who: String) -> void:
	var m := flesh.meshes.body
	var s: int = _surface(m, "skin")
	var c: int = _surface(m, "cloth")
	var cloth: PackedVector3Array = m.mesh.surface_get_arrays(c)[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = m.mesh.surface_get_arrays(c)[Mesh.ARRAY_NORMAL]
	var cells: Dictionary = {}
	for i in cloth.size():
		(cells.get_or_add(Vector3i((cloth[i] / 0.03).floor()), []) as Array).append(i)
	var skin: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	var pairs: Array[Vector2i] = []
	for i in skin.size():
		var best: int = -1
		var far: float = 0.03
		for x in 27:
			for k: int in cells.get(Vector3i((skin[i] / 0.03).floor()) + Vector3i(x % 3 - 1, x / 3 % 3 - 1, x / 9 - 1), []):
				if skin[i].distance_to(cloth[k]) < far:
					far = skin[i].distance_to(cloth[k])
					best = k
		if best >= 0 and (skin[i] - cloth[best]).dot(n[best]) < -0.001 and (skin[i] - cloth[best]).slide(n[best]).length() < 0.015:
			pairs.append(Vector2i(i, best))
	var out: int = 0
	var seen: int = 0
	for pose: Array in POSES:
		if not pose[0] in RigClips.names():
			continue
		seen += 1
		_snap(body, pose[0], pose[1])
		var turned := PackedVector3Array()
		turned.resize(cloth.size())
		var normals: Array = [n, turned]
		var over := _posed(body, m, c, "", normals)
		var under := _posed(body, m, s)
		for pair in pairs:
			if (under[pair.x] - over[pair.y]).dot((normals[1][pair.y] as Vector3).normalized()) > 0.003:
				out += 1
	var share: float = 100.0 * out / maxf(pairs.size() * seen, 1.0)
	check(share < 2.0, "%s: %.2f of 100 covered points of the skin come through the cloth in %d poses" % [who, share, seen])


## Her black shape from the front in a grid of 3 cm.
func _shape(body: RigBody3, flesh: RigFlesh) -> Dictionary:
	var out: Dictionary = {}
	for m: MeshInstance3D in flesh.meshes.values():
		for i in m.mesh.get_surface_count():
			for p in _posed(body, m, i):
				out[Vector2i((Vector2(p.x, p.y) / 0.03).floor())] = true
	return out


func _black() -> void:
	var least: float = 1.0
	var two: String = ""
	var names: Array = _shapes.keys()
	for i in names.size():
		for k in i:
			var a: Dictionary = _shapes[names[i]]
			var b: Dictionary = _shapes[names[k]]
			var both: int = a.keys().filter(func(at: Vector2i) -> bool: return b.has(at)).size()
			var differ: float = 1.0 - float(both) / (a.size() + b.size() - both)
			if differ < least:
				least = differ
				two = "%s and %s" % [names[i], names[k]]
	check(least > 0.15, "as black shapes all differ; the two most alike, %s, in %.0f of 100 places" % [two, least * 100])
