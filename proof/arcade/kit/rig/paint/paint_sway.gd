class_name PaintSway
extends RefCounted
## What hangs loose on a painted person: the ring of chains of a skirt, belt ends, a beard. Points with weight, held by their length, their neighbours and the legs.

const PULL := 0.0026                 ## weight, metres per step and step
const DRAG := 0.93

class Ring:
	var chains := 0
	var parts := 0
	var rest: Array[PackedVector3Array] = []       ## rest places from the floor point
	var now: Array[PackedVector3Array] = []
	var old: Array[PackedVector3Array] = []
	var bone: Array[PackedInt32Array] = []
	var gap: Array[PackedFloat32Array] = []        ## rest distance to the next chain

class Loose:
	var name := ""
	var parent := 0
	var place := Vector3.ZERO
	var tip := Vector3.ZERO
	var stiff := 0.1
	var now := Vector3.ZERO
	var old := Vector3.ZERO
	var bone := -1

var ring: Ring
var loose: Array[Loose] = []
var fresh := true


static func of(info: Dictionary, s: Skeleton3D) -> PaintSway:
	var out := PaintSway.new()
	for e: Dictionary in info.get("extra", []):
		var i: int = s.add_bone(e.name)
		s.set_bone_rest(i, Transform3D(Basis.IDENTITY, _v(e.place)))
	out.thick = info.get("legs", [])
	if info.has("skirt"):
		var r := Ring.new()
		r.chains = int(info.skirt.chains)
		r.parts = int(info.skirt.parts)
		for j in r.chains:
			var line := PackedVector3Array()
			var b := PackedInt32Array()
			for k in r.parts + 1:
				line.append(_v(info.skirt.places[j][k]))
				if k < r.parts:
					b.append(s.find_bone("skirt_%d_%d" % [j, k]))
			r.rest.append(line)
			r.now.append(line.duplicate())
			r.old.append(line.duplicate())
			r.bone.append(b)
		for j in r.chains:
			var g := PackedFloat32Array()
			for k in r.parts + 1:
				g.append(r.rest[j][k].distance_to(r.rest[(j + 1) % r.chains][k]))
			r.gap.append(g)
		out.ring = r
	for e: Dictionary in info.get("sway", []):
		var l := Loose.new()
		l.name = e.name
		l.parent = RigBones.HEAD if e.parent == "head" else RigBones.HIPS
		l.place = _v(e.place)
		l.tip = _v(e.tip)
		l.stiff = float(e.stiff)
		l.bone = s.find_bone(e.name)
		out.loose.append(l)
	return out


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## One step, after the pose of the body is known.
func step(pose: RigPose, s: Skeleton3D, world: Transform3D) -> void:
	var back: Transform3D = world.affine_inverse()
	if ring:
		_ring(pose, s, world, back)
	for l in loose:
		var t: Basis = pose.turn[l.parent]
		var from: Vector3 = world * (pose.place[l.parent] + t * (l.place - pose.bones.rest[l.parent]))
		var want: Vector3 = world * (pose.place[l.parent] + t * (l.tip - pose.bones.rest[l.parent]))
		if fresh:
			l.now = want
			l.old = want
		var speed: Vector3 = (l.now - l.old).limit_length(0.12)
		l.old = l.now
		l.now += speed * 0.90 + Vector3(0, -PULL * (1.0 - l.stiff), 0)
		l.now = l.now.lerp(want, l.stiff)
		if l.parent == RigBones.HIPS:
			l.now = world * _out_of_legs(back * l.now, pose, 0.045)
		var long: float = l.place.distance_to(l.tip)
		l.now = from + (l.now - from).normalized() * long
		var a: Vector3 = (t * (l.tip - l.place)).normalized()
		var b: Vector3 = (world.basis.inverse() * (l.now - from)).normalized()
		var turn: Basis = Basis(Quaternion(a, b)) * t
		s.set_bone_pose(l.bone, Transform3D(turn, pose.place[l.parent] + t * (l.place - pose.bones.rest[l.parent])))
	fresh = false


func _ring(pose: RigPose, s: Skeleton3D, world: Transform3D, back: Transform3D) -> void:
	var r := ring
	var hip: Basis = pose.turn[RigBones.HIPS]
	var at: Vector3 = pose.place[RigBones.HIPS] - hip * pose.bones.rest[RigBones.HIPS]
	for j in r.chains:
		for k in r.parts + 1:
			var want: Vector3 = world * (at + hip * r.rest[j][k])
			if k == 0 or fresh:
				r.now[j][k] = want
				r.old[j][k] = want
				continue
			var p: Vector3 = r.now[j][k]
			var speed: Vector3 = (p - r.old[j][k]).limit_length(0.14)
			r.old[j][k] = p
			p += speed * DRAG + Vector3(0, -PULL, 0)
			r.now[j][k] = p.lerp(want, 0.045 if k == 1 else 0.020)      # cloth keeps some of its cut
	_legs(pose, world)
	var outs := PackedVector3Array()
	for j in r.chains:
		outs.append((world.basis * (hip * Vector3(r.rest[j][1].x, 0.0, r.rest[j][1].z))).normalized())
	for turn in 5:
		for j in r.chains:                                                # each point keeps its distance to the one above
			var line: PackedVector3Array = r.now[j]
			var rest: PackedVector3Array = r.rest[j]
			for k in range(1, r.parts + 1):
				line[k] = line[k - 1] + (line[k] - line[k - 1]).normalized() * rest[k].distance_to(rest[k - 1])
			r.now[j] = line
		for j in r.chains:                                                # and to its neighbours: folds may close, cloth does not stretch
			var q: int = (j + 1) % r.chains
			for k in range(1, r.parts + 1):
				var d: Vector3 = r.now[q][k] - r.now[j][k]
				var f: float = d.length()
				var g: float = r.gap[j][k]
				var good: float = clampf(f, g * 0.55, g * 1.25)
				if f > 0.0001 and absf(good - f) > 0.0001:
					var fix: Vector3 = d * ((f - good) / f * 0.5)
					r.now[j][k] += fix
					r.now[q][k] -= fix
		if turn != 2 and turn != 4:
			continue
		for j in r.chains:                                                # no chain hangs through a leg; the cloth between two is pushed out in the shader
			for k in range(1, r.parts + 1):
				var p: Vector3 = _over_legs(r.now[j][k], outs[j])
				p.y = maxf(p.y, world.origin.y + 0.04)
				r.now[j][k] = p
	var here: Array[PackedVector3Array] = []
	for j in r.chains:
		var line := PackedVector3Array()
		for k in r.parts + 1:
			line.append(back * r.now[j][k])
		here.append(line)
	for j in r.chains:
		var a: int = (j + r.chains - 1) % r.chains
		var b: int = (j + 1) % r.chains
		for k in r.parts:
			var one: Basis = _frame(r.rest[j][k + 1] - r.rest[j][k], r.rest[b][k + 1] - r.rest[a][k + 1])
			var two: Basis = _frame(here[j][k + 1] - here[j][k], here[b][k + 1] - here[a][k + 1])
			s.set_bone_pose(r.bone[j][k], Transform3D(two * one.transposed(), here[j][k]))


static func _frame(down: Vector3, side: Vector3) -> Basis:
	var y: Vector3 = down.normalized()
	var z: Vector3 = side.cross(y).normalized()
	return Basis(y.cross(z), y, z)


func _out_of_legs(p: Vector3, pose: RigPose, more: float) -> Vector3:
	var k: float = pose.bones.size
	for side in 2:
		var i: int = RigBones.THIGH_L + side * 4
		p = _out_of(p, pose.place[i], pose.place[i + 1], 0.105 * k + more, 0.075 * k + more)
		p = _out_of(p, pose.place[i + 1], pose.place[i + 2], 0.070 * k + more, 0.060 * k + more)
	return p


var thick: Array = []                ## the legs: [bone, along it, to the right, ahead, thickness], six places a leg
var leg := PackedVector4Array()      ## the same after the pose, in the space of the body, with the thickness
var _a := PackedVector3Array()       ## the four parts of each leg, in the world
var _axis := PackedVector3Array()
var _long := PackedFloat32Array()
var _ra := PackedFloat32Array()
var _rb := PackedFloat32Array()


var hip_turn := Basis.IDENTITY       ## for the shader
var _hip := Vector3.ZERO


func _legs(pose: RigPose, world: Transform3D) -> void:
	hip_turn = pose.turn[RigBones.HIPS]
	_hip = world * pose.place[RigBones.HIPS]
	leg.clear()
	for t: Array in thick:
		var i := int(t[0])
		var down: Vector3 = pose.bones.rest[i + 1] - pose.bones.rest[i]
		var p: Vector3 = pose.place[i] + pose.turn[i] * (down * float(t[1]) + Vector3(t[2], 0.0, t[3]))
		leg.append(Vector4(p.x, p.y, p.z, float(t[4])))
	_a.clear(); _axis.clear(); _long.clear(); _ra.clear(); _rb.clear()
	for i in [0, 1, 3, 4, 6, 7, 9, 10]:
		var a: Vector3 = world * Vector3(leg[i].x, leg[i].y, leg[i].z)
		var d: Vector3 = world * Vector3(leg[i + 1].x, leg[i + 1].y, leg[i + 1].z) - a
		_a.append(a)
		_long.append(d.length())
		_axis.append(d.normalized())
		_ra.append(leg[i].w + 0.022)
		_rb.append(leg[i + 1].w + 0.022)


## Seen from the middle of the hips cloth is always outside of the legs: it lies on a thigh that is lifted and hangs from it like a tent. The shader does the same for every point.
func _over_legs(p: Vector3, out: Vector3) -> Vector3:
	for n in _a.size():
		var axis: Vector3 = _axis[n]
		var q: Vector3 = p - _a[n]
		var s: float = q.dot(axis)
		var t: float = clampf(s / _long[n], 0.0, 1.0)
		var beyond: float = absf(s - t * _long[n])
		if beyond > 0.4:
			continue
		q -= axis * s
		var r: float = lerpf(_ra[n], _rb[n], t)
		var f: float = out.dot(axis)
		var way: Vector3 = out - axis * f                    # 1. what hangs between the hips and the leg goes to its outer side
		var l: float = way.length()
		if l > 0.1:
			way /= l
			var deep: float = q.dot(way)
			var least: float = r * 1.414 - (q - way * deep).length() - beyond * 4.0 \
				- 0.8 * smoothstep(0.05, -0.03, (_a[n] + axis * t * _long[n] - _hip).dot(way)) - 0.8 * smoothstep(0.45, 0.1, l)
			if deep < least and deep < 0.0:
				q += way * (minf(least, 0.0) - deep)
		way = (out - axis * f + (Vector3.UP - axis * axis.y) * 1.2 * smoothstep(0.35, 0.95, f) + Vector3(0, 0.0001, 0)).normalized()      # 2. what is in the leg goes out of it
		var d: float = q.length()
		var full: float = sqrt(maxf(0.0, r * r - beyond * beyond))
		if d < full:
			q = (q + way * (full - d) * 1.5).normalized() * full
		p = _a[n] + axis * s + q
	return p


static func _out_of(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> Vector3:
	var ab: Vector3 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var m: Vector3 = a + ab * t
	var r: float = lerpf(ra, rb, t)
	var d: Vector3 = p - m
	var f: float = d.length()
	return p if f >= r or f < 0.0001 else m + d * (r / f)
