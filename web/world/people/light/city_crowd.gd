class_name CityCrowd
extends Node3D
## Many light people who walk on paths. No bones, no AnimationPlayer: the graphics card bends them.
##   var c := CityCrowd.new()
##   c.add_path([Vector3(8, 0.15, -30), Vector3(8, 0.15, -8), Vector3(20, 0.15, -8)])   # up on the right side, back on the left
##   c.fill(40)
##   c.stand(Vector3(11, 0.15, -8), 0.5, "talk")
##   c.watch_out_for = player                                                            # they stop before they run into him
##   add_child(c)

const ROUND: float = 0.6                        ## metres before and after a corner in which the way bends
const STAND: PackedStringArray = ["idle", "talk", "listen"]
const STEPS: Dictionary = {"walk": 24, "idle": 20, "talk": 48, "listen": 28}
const COATS: Array[Color] = [Color("3a3f4a"), Color("6b4a32"), Color("7d2f2c"), Color("2f4a3c"), Color("8a7a5c"), Color("27384f"), Color("55555a"), Color("9a8f80"), Color("4a3348"), Color("a06a34"), Color("1f2226"), Color("5d7288")]
const LEGS: Array[Color] = [Color("26282e"), Color("2c3a52"), Color("4a4238"), Color("5c5a56"), Color("3a2f2a"), Color("6d6250"), Color("1c1d20")]

var without: PackedStringArray = ["hero"]     ## who never walks in the crowd
var machine: String = ""                      ## empty = as CityLight.machine
var watch_out_for: Node3D                     ## they wait instead of walking into this one
var shadows: bool = true
var layers: int = 1                           ## picture layers of the bodies (which lamps and mirrors see them)
var soft_light: Callable                      ## for streets with baked light: func(place: Vector3) -> Color, the light from all sides there
var people: Array[Person] = []

var _roads: Array[Road] = []
var _clock: float = 0.0
var _turn: int = 0
var _paints: Array[ShaderMaterial] = []
var _dice := RandomNumberGenerator.new()


class Person:
	var id: String
	var node: MultiMeshInstance3D
	var bodies: Array[Mesh] = []             ## middle, low, far
	var size: int = -1
	var tall: float = 1.0
	var road: Road
	var s: float = 0.0                        ## metres along the way
	var bend: float = 1.0                     ## a round corner is shorter than a sharp one: metres on the ground for one metre of the way
	var side: float = 0.0                     ## metres beside the middle line
	var to_side: float = 0.0
	var pace: float = 1.2                     ## the speed this one likes
	var speed: float = 1.2                    ## the speed now
	var stride: float = 1.2                   ## metres in one turn of the walk
	var rate: float = 1.0                     ## turns of the walk a second
	var offset: float = 0.0
	var stands: float = 0.0
	var code: int = 0
	var facing: float = 0.0                   ## the way the path runs here
	var aside: float = 0.0                    ## metres a second to the side, to walk past somebody
	var owed: float = 0.0
	var waits: float = 0.0
	var gap: float = 99.0
	var lit: float = 0.0


## A closed way: up on one side of the path and back on the other.
class Road:
	var at: PackedVector3Array = []
	var far: PackedFloat32Array = []          ## metres from the start to every corner
	var long: float = 0.0
	var row: Array[Person] = []               ## in the order in which they walk

	func finish() -> void:
		long = 0.0
		far.clear()
		for i in at.size():
			far.append(long)
			long += at[i].distance_to(at[(i + 1) % at.size()])

	func place(s: float, from: int) -> Array:   ## [place, piece]
		var i := from
		var n := at.size()
		s = fposmod(s, long)
		if s < far[i]:
			i = 0
		while i < n - 1 and far[i + 1] <= s:
			i += 1
		var a := at[i]
		var b := at[(i + 1) % n]
		return [a.lerp(b, (s - far[i]) / maxf(a.distance_to(b), 0.001)), i]

	## The same with round corners: the mean place of the way from ROUND metres before to ROUND metres ahead. It runs exactly
	## towards the way from the one to the other end, so nobody walks with the feet sliding sideways. [place, way]
	func soft(s: float) -> Array:
		s = fposmod(s - ROUND, long)
		var p := place(s, 0)
		var i: int = p[1]
		var from: Vector3 = p[0]
		var first := from
		var left := ROUND * 2.0
		var sum := Vector3.ZERO
		while left > 0.0001:
			var b := at[(i + 1) % at.size()]
			var d := from.distance_to(b)
			var to := b if d <= left else from.lerp(b, left / d)
			sum += (from + to) * 0.5 * minf(d, left)
			left -= d
			from = to
			i = (i + 1) % at.size()
		return [sum / (ROUND * 2.0), from - first]


## points: the middle of the pavement. width: how much of it people use. round_: the path ends where it begins.
func add_path(points: PackedVector3Array, width: float = 1.8, round_: bool = false) -> void:
	var off := width / 4.0
	var there := _beside(points, off, round_)
	var back := _beside(points, -off, round_)
	back.reverse()
	if round_:
		for way: PackedVector3Array in [there, back]:
			var r := Road.new()
			r.at = way
			r.finish()
			_roads.append(r)
	else:
		var r := Road.new()
		r.at = there
		r.at.append_array(back)
		r.finish()
		_roads.append(r)


## Puts so many walkers on all paths, spread evenly, and never two alike behind each other.
func fill(count: int, seed_: int = 1) -> void:
	_dice.seed = seed_
	var total := 0.0
	for r in _roads:
		total += r.long
	var who := _who()
	if who.is_empty() or total <= 0.0:
		push_error("The crowd has no light people or no paths")
		return
	var left := count
	for k in _roads.size():
		var r := _roads[k]
		var n := left if k == _roads.size() - 1 else mini(left, roundi(count * r.long / total))
		left -= n
		for i in n:
			var p := _new(who, r.row)
			p.road = r
			p.s = r.long * (i + _dice.randf_range(-0.3, 0.3)) / n
			p.s = fposmod(p.s, r.long)
			p.side = _dice.randf_range(-0.35, 0.35)
			p.to_side = p.side
			r.row.append(p)
		r.row.sort_custom(func(a: Person, b: Person) -> bool: return a.s < b.s)
	for p in people:
		if p.road != null:
			_step(p, 0.0)


## One who stays: "idle", "talk" or "listen". turn: which way they face, in radians, 0 = towards -Z.
func stand(at: Vector3, turn: float, what: String = "idle") -> void:
	var p := _new(_who(), people.slice(-3))
	p.stands = 1.0
	p.code = maxi(STAND.find(what), 0) + p.code / 4 * 4
	p.facing = turn
	_tell(p)
	p.node.transform = Transform3D(Basis(Vector3.UP, turn + PI).scaled(Vector3.ONE * p.tall), at)
	_shine(p)


func _who() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in CityLight.book():
		if not without.has(k):
			out.append(k)
	return out


func _beside(p: PackedVector3Array, off: float, round_: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := p.size()
	for i in n:
		var a := p[(i - 1 + n) % n] if round_ or i > 0 else p[i]
		var b := p[(i + 1) % n] if round_ or i < n - 1 else p[i]
		var u := (p[i] - a)
		var v := (b - p[i])
		u.y = 0.0
		v.y = 0.0
		u = u.normalized() if u.length() > 0.01 else v.normalized()
		v = v.normalized() if v.length() > 0.01 else u
		var side := (u + v).normalized().cross(Vector3.UP)
		out.append(p[i] + side * off / maxf(0.5, side.dot(u.cross(Vector3.UP))))
	return out


func _new(who: PackedStringArray, before: Array) -> Person:
	var p := Person.new()
	# the one that is least like the last few
	var best := -1.0
	var coat := -1
	var last := before.slice(-4)
	var first: Person = before[0] if before.size() > 6 else null
	for t in 12:
		var id := who[_dice.randi() % who.size()]
		var c := _dice.randi_range(-3, COATS.size() - 1)       # below 0: the clothes of the file
		var good := _dice.randf() * 0.5
		var near := 4.0
		for i in range(last.size() - 1, -1, -1):
			var o: Person = last[i]
			good += (0.0 if o.id == id else near) + (0.0 if int(o.node.get_meta("coat")) == c else near * 0.5)
			near *= 0.6
		if first != null and first.id == id:
			good -= 1.0
		if good > best:
			best = good
			p.id = id
			coat = c
	var parts := CityLight.parts(p.id)
	for size in CityLight.SIZES:
		p.bodies.append(_mesh(p.id, size, parts))
	p.tall = _dice.randf_range(0.94, 1.05)
	var walk: Dictionary = (CityLight.book()[p.id]["moves"] as Dictionary).get("walk", {"time": 1.06, "speed": 1.25})
	p.stride = float(walk["speed"]) * float(walk["time"]) * p.tall
	p.pace = float(walk["speed"]) * p.tall * _dice.randf_range(0.90, 1.10)
	p.speed = p.pace
	p.rate = snappedf(p.speed / p.stride, 1.0 / 1024.0)       # the graphics card keeps no finer numbers here
	p.offset = _dice.randf()
	p.code = 4 * _dice.randi_range(0, LEGS.size())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = p.bodies[1]
	mm.instance_count = 1
	mm.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.2, 1.6))
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var dye := _dull(COATS[coat], 0.52) if coat >= 0 else Color(1, 1, 1)
	mm.set_instance_color(0, Color(dye.r, dye.g, dye.b, 0.9 if coat >= 0 else 0.0))
	p.node = MultiMeshInstance3D.new()
	p.node.multimesh = mm
	p.node.set_meta("coat", coat)
	p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.node.layers = layers
	p.node.visible = false
	add_child(p.node)
	_tell(p)
	people.append(p)
	return p


## Cloth in the sun looks louder than on a colour card.
static func _dull(c: Color, light: float) -> Color:
	var l := c.srgb_to_linear()
	return l.lerp(Color(l.get_luminance(), l.get_luminance(), l.get_luminance()), 0.3) * light


func _tell(p: Person) -> void:
	p.node.multimesh.set_instance_custom_data(0, Color(p.offset, p.rate, p.stands, p.code))


## The body of the file with bones and weights in places where our shader finds them, and the moves in a picture.
func _mesh(id: String, size: String, parts: Dictionary) -> Mesh:
	var key := "%s/%s/crowd mesh" % [id, size]
	if CityLight._kept.has(key):
		if not _paints.has(CityLight._kept[key].surface_get_material(0)):
			_paints.append(CityLight._kept[key].surface_get_material(0))
		return CityLight._kept[key]
	var old: Array = (parts[size] as Mesh).surface_get_arrays(0)
	var bones: PackedInt32Array = old[Mesh.ARRAY_BONES]
	var much: PackedFloat32Array = old[Mesh.ARRAY_WEIGHTS]
	var n := (old[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / n
	var which := PackedFloat32Array()             # as plain numbers: bytes arrive with only the first of four in this renderer
	var pull := PackedFloat32Array()
	for i in n:
		for k in 4:
			which.append(float(bones[i * per + k]))
			pull.append(much[i * per + k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		a[k] = old[k]
	a[Mesh.ARRAY_CUSTOM0] = which
	a[Mesh.ARRAY_CUSTOM1] = pull
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.2, 1.6))
	var paint := CityLight.paint(id, size, "crowd")
	var film := _film(id, parts["skin"])
	paint.set_shader_parameter("moves", film["picture"])
	paint.set_shader_parameter("row", film["rows"])
	var dyes := PackedVector4Array([Vector4(1, 1, 1, 0)])
	for c in LEGS:
		var l := _dull(c, 0.7)
		dyes.append(Vector4(l.r, l.g, l.b, 0.9))
	paint.set_shader_parameter("leg_dyes", dyes)
	m.surface_set_material(0, paint)
	_paints.append(paint)
	CityLight._kept[key] = m
	return m


## All moves of a person as one small picture.
static func _film(id: String, skin: Skin) -> Dictionary:
	var key := id + "/film"
	if CityLight._kept.has(key):
		return CityLight._kept[key]
	var n: Node3D = CityLight.scene(id).instantiate()
	var bones: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var count := skin.get_bind_count()
	var where := PackedInt32Array()
	for i in count:
		where.append(bones.find_bone(skin.get_bind_name(i)))
	var data := PackedFloat32Array()
	var rows := PackedVector4Array()
	var row := 0
	for what: String in ["walk"] + Array(STAND):
		var a := player.get_animation(what)
		var steps: int = STEPS[what]
		var tracks: Array[Vector3i] = []           # track, bone, kind: read by hand, so that no scene tree is needed
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			var b := bones.find_bone(path.get_subname(0)) if path.get_subname_count() > 0 else -1
			if b >= 0:
				tracks.append(Vector3i(t, b, a.track_get_type(t)))
		for s in steps + 1:
			var at := a.length * float(s % steps) / steps
			bones.reset_bone_poses()
			for t in tracks:
				if t.z == Animation.TYPE_ROTATION_3D:
					bones.set_bone_pose_rotation(t.y, a.rotation_track_interpolate(t.x, at))
				elif t.z == Animation.TYPE_POSITION_3D:
					bones.set_bone_pose_position(t.y, a.position_track_interpolate(t.x, at))
			var whole: Array[Transform3D] = []         # parents come before their children in the file
			for b in bones.get_bone_count():
				var up := bones.get_bone_parent(b)
				whole.append(whole[up] * bones.get_bone_pose(b) if up >= 0 else bones.get_bone_pose(b))
			for i in count:
				var m := whole[where[i]] * skin.get_bind_pose(i)
				var x := m.basis.x
				var y := m.basis.y
				var z := m.basis.z
				data.append_array(PackedFloat32Array([x.x, y.x, z.x, m.origin.x, x.y, y.y, z.y, m.origin.y, x.z, y.z, z.z, m.origin.z]))
		rows.append(Vector4(row, steps, 1.0 / a.length, 0.0))
		row += steps + 1
	n.free()
	var im := Image.create_from_data(count * 3, row, false, Image.FORMAT_RGBAF, data.to_byte_array())
	im.convert(Image.FORMAT_RGBAH)
	CityLight._kept[key] = {"picture": ImageTexture.create_from_image(im), "rows": rows}
	return CityLight._kept[key]


func _process(dt: float) -> void:
	step(dt, get_viewport().get_camera_3d())


## One moment of the crowd. Can be called by hand, for tests.
func step(dt: float, cam: Camera3D) -> void:
	_clock += dt
	_turn += 1
	for m in _paints:
		m.set_shader_parameter("clock", _clock)
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var zoom := tan(deg_to_rad(cam.fov) / 2.0) / tan(deg_to_rad(30.0)) if cam != null else 1.0
	var reach: Dictionary = CityLight.REACH[machine if machine != "" else CityLight.machine]
	var ends: Array[float] = [reach["middle"], reach["low"], reach["far"]]
	for r in _roads:
		_order(r)
	for i in people.size():
		var p := people[i]
		p.owed += dt
		var away := eye.distance_to(p.node.position) * zoom
		# size, with a little overlap so that nothing flickers
		var want := CityLight.pick(p.size, away, ends)
		if want != p.size:
			p.size = want
			p.node.visible = want < 3
			if want < 3:
				p.node.multimesh.mesh = p.bodies[want]
		if p.road == null:
			continue
		var every := 1 if want < 2 else (2 if away < 50.0 else 4)       # far away: fewer steps, the limbs still move smoothly
		if (i + _turn) % every == 0:
			_step(p, p.owed)
			p.owed = 0.0


## Who walks before whom, and how much room there is.
func _order(r: Road) -> void:
	var n := r.row.size()
	for i in n:
		var a := r.row[i]
		var b := r.row[(i + 1) % n]
		var gap := fposmod(b.s - a.s, r.long)
		if gap > r.long * 0.75 and i < n - 1:            # has gone past
			r.row[i] = b
			r.row[i + 1] = a
			gap = 0.0
			a = b
		a.gap = gap if n > 1 else 99.0
		if a.gap < 1.5 and absf(a.side - b.side) < 0.5:
			if a.pace > b.speed + 0.05 and absf(a.to_side - a.side) < 0.12:
				a.to_side = b.side + (0.62 if b.side < 0.0 else -0.62)
		elif a.gap > 3.0 and absf(a.to_side) > 0.4:
			a.to_side = _dice.randf_range(-0.35, 0.35)
		if absf(a.side - b.side) >= 0.5:
			a.gap = 99.0


func _shine(p: Person) -> void:
	if soft_light.is_valid():
		var c: Color = soft_light.call(p.node.position)
		p.node.set_instance_shader_parameter("soft_light", Vector4(c.r, c.g, c.b, 1.0))


func _step(p: Person, dt: float) -> void:
	var want := p.pace
	if p.gap < 1.3:
		want = minf(want, p.pace * clampf((p.gap - 0.55) / 0.75, 0.0, 1.0))
	if watch_out_for != null:
		var to := watch_out_for.global_position - p.node.global_position
		to.y = 0.0
		if to.length() < 1.5 and to.dot(p.node.global_basis.z) > 0.3 * to.length():
			want = 0.0
	p.speed = move_toward(p.speed, want, dt * 2.5)
	if p.speed < 0.25 and want <= 0.25:
		p.waits = 0.5
	p.waits -= dt
	var stands := move_toward(p.stands, 1.0 if p.waits > 0.0 else 0.0, dt * 3.5)
	var rate := snappedf(maxf(p.speed, 0.35) / p.stride, 1.0 / 1024.0)
	if absf(rate - p.rate) > 0.02 or stands != p.stands:
		p.offset = fposmod(p.offset + _clock * (p.rate - rate), 1.0)      # the feet go on from where they are
		p.rate = rate
		p.stands = stands
		_tell(p)
	p.s = fposmod(p.s + (p.speed if p.waits <= 0.0 else 0.0) * dt / p.bend, p.road.long)
	if dt > 0.0:                                                 # to the side only while walking, and the body turns that way: no foot slides
		p.aside = move_toward(p.aside, clampf((p.to_side - p.side) * 1.5, -0.35, 0.35) * clampf(p.speed, 0.0, 1.0) * (1.0 if p.waits <= 0.0 else 0.0), dt)
		p.side += p.aside * dt
	var here := p.road.soft(p.s)
	var way: Vector3 = here[1]
	way.y = 0.0
	if way.length() > 0.05:
		p.bend = clampf(way.length() / (ROUND * 2.0), 0.4, 1.0)
		p.facing = atan2(way.x, way.z)
	var b := Basis(Vector3.UP, p.facing)
	p.node.transform = Transform3D(Basis(Vector3.UP, p.facing - atan2(p.aside, maxf(p.speed, 0.4))).scaled(Vector3.ONE * p.tall), (here[0] as Vector3) + b.x * -p.side)
	p.lit -= dt
	if p.lit <= 0.0:
		p.lit = 0.25                                                 # the light of the place, four times a second
		_shine(p)
