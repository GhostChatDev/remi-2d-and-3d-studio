class_name PntFrogBlow
extends RefCounted
## The strokes of Remi as one line of drawn poses in time, and the chain in which his body throws the pencil: feet first, then hips, chest, arms, and last the shaft.
## Step 0 is the contact. A pose stands at its step for the shaft; for the rest of him it stands there so many steps earlier as LEADS says.

const LEADS: Dictionary = {"feet": 2.4, "hips": 2.0, "chest": 1.2, "arms": 0.4, "head": 1.0, "shaft": 0.0}
## stroke -> [[pose, step], ...] after the pose he comes from. The last one is where he is when no other stroke follows; from there he goes over into his guard.
const STROKES: Dictionary = {
	"reed_1": [["reed_1.wind", -3.4], ["reed_1.hit", 0.0], ["reed_1.past", 2.4], ["reed_1.end", 6.5]],
	"reed_2": [["reed_2.wind", -3.6], ["reed_2.hit", 0.0], ["reed_2.past", 2.2], ["reed_2.end", 6.5]],
	"reed_3": [["reed_3.wind", -3.2], ["reed_3.hit", 0.0], ["reed_3.past", 2.0], ["reed_3.end", 6.5]],
	"ferry": [["ferry.wind", -9.5], ["ferry.mid", -5.0], ["ferry.over", -2.0], ["ferry.hit", 0.0], ["ferry.end", 3.0], ["ferry.bounce", 8.0], ["ferry.down", 13.0], ["ferry.end", 16.0]],
}
const STRIKES: Dictionary = {"reed_1": 3.6, "reed_2": 3.6, "reed_3": 3.0, "ferry": 4.5}        # steps before the contact in which its line is drawn
const DRAWN: float = 3.0                   # and after it
const ERASER: Array[String] = ["reed_3"]   # here the other end of the pencil strikes

static var _of: PackedInt32Array = []      # which part of him each number of a pose belongs to
const PARTS: Array[String] = ["feet", "hips", "chest", "arms", "head", "shaft"]


static func has(name: String) -> bool:
	return STROKES.has(name)


static func _parts() -> void:
	_of.resize(PntPose.size)
	_of.fill(3)
	for word: String in PntPose.WORDS:
		var part := 3
		if word in ["foot_r", "foot_l", "open"]: part = 0
		elif word in ["hips", "yaw", "lean", "bow", "side"]: part = 1
		elif word in ["twist", "bend", "crunch", "tip"]: part = 2
		elif word in ["look", "nod", "tilt"]: part = 4
		elif word in ["aim", "deep", "flat", "long", "press"]: part = 5
		for i in int(PntPose.WORDS[word][0]):
			_of[int(PntPose.at[word]) + i] = part


## His pose at a step of the stroke. from: the pose he comes out of, at the step -startup.
static func pose(moves: PntMoves, name: String, step: float, from: PackedFloat32Array, startup: float) -> PackedFloat32Array:
	if _of.is_empty():
		_parts()
	var when: Array[float] = [-startup]
	var what: Array[PackedFloat32Array] = [from]
	for one: Array in STROKES[name]:
		var p := moves.get_pose(one[0])
		for i: int in [PntPose.YAW, PntPose.AIM, PntPose.LOOK]:
			p[i] += roundf((what[-1][i] - p[i]) / 360.0) * 360.0
		when.append(maxf(one[1], when[-1] + 0.6))
		what.append(p)
	var n := when.size()
	var out := PackedFloat32Array()
	out.resize(PntPose.size)
	for part in PARTS.size():
		var lead: float = LEADS[PARTS[part]]
		var t := PackedFloat32Array([when[0]])
		for k in range(1, n):
			t.append(maxf(when[k] - lead, t[k - 1] + 0.5))
		var i := 0
		while i < n - 2 and step >= t[i + 1]:
			i += 1
		var long := t[i + 1] - t[i]
		var u := clampf((step - t[i]) / long, 0.0, 1.0)
		var u2 := u * u
		var u3 := u2 * u
		for k in PntPose.size:
			if _of[k] != part:
				continue
			var a := what[i][k]
			var b := what[i + 1][k]
			var ma := _steep(what, t, i, k) * long
			var mb := _steep(what, t, i + 1, k) * long
			out[k] = a * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2)
	return out


## How quickly a number changes at a drawn pose: nothing where it turns back, so it never goes past what was drawn.
static func _steep(what: Array[PackedFloat32Array], t: PackedFloat32Array, i: int, k: int) -> float:
	if i == 0 or i == what.size() - 1:
		return 0.0
	var a := (what[i][k] - what[i - 1][k]) / (t[i] - t[i - 1])
	var b := (what[i + 1][k] - what[i][k]) / (t[i + 1] - t[i])
	if a * b <= 0.0:
		return 0.0
	return 2.0 * a * b / (a + b)
