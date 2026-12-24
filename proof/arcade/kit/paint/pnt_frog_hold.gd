class_name PntFrogHold
extends RefCounted
## What his pencil may not go through: his head with its eyes, his trunk and his thighs. The solver asks it to keep the shaft out, the tests ask it in every step.
##   PntFrogHold.pokes(solve)          {"head": 0.012, ...}   how deep the shaft is in him, body heights; empty: nowhere

const R: float = 0.036                     # half the thickness of the pencil (pnt_frog.R)
const STEP: float = 0.045                  # body heights from one place of the shaft that is looked at to the next
const DULL: float = 0.10                   # the last bit before the point is thin
## bone -> balls that are not quite round: [middle, how far they go], as he is modelled (pnt_frog.py), at rest
const BALLS: Dictionary = {
	"head": [[Vector3(0, 0.765, 0.010), Vector3(0.222, 0.130, 0.180)], [Vector3(0, 0.712, 0.018), Vector3(0.252, 0.093, 0.196)], [Vector3(0, 0.742, 0.130), Vector3(0.150, 0.078, 0.088)],
		[Vector3(0.130, 0.882, 0.030), Vector3(0.090, 0.090, 0.104)], [Vector3(-0.130, 0.882, 0.030), Vector3(0.090, 0.090, 0.104)]],
	"chest": [[Vector3(0, 0.525, 0.0), Vector3(0.096, 0.080, 0.080)]],
	"belly": [[Vector3(0, 0.415, 0.016), Vector3(0.126, 0.118, 0.115)]],
	"hips": [[Vector3(0, 0.350, -0.006), Vector3(0.115, 0.078, 0.100)]],
}
const RODS: Dictionary = {"thigh_l": ["shin_l", 0.072, 0.045], "thigh_r": ["shin_r", 0.072, 0.045]}      # to which joint, how thick at both ends


## The worst place of the shaft against one bone: [how deep, which way out]. 0 or less: it does not touch.
static func against(s: PntSolve, bone: String, at: Vector3, way: Vector3, from: float, to: float) -> Array:
	var b: int = s.fig.id[bone]
	var out := [-INF, Vector3.UP]
	var n := maxi(ceili((to - from) / STEP), 2)
	if BALLS.has(bone):
		var home := s.turn[b].inverse()
		for ball: Array in BALLS[bone]:
			var mid: Vector3 = ball[0] - s.fig.at[b]
			var far: Vector3 = ball[1]
			var most := maxf(far.x, maxf(far.y, far.z)) + R
			for i in n + 1:
				var q := at + way * lerpf(from, to, i / float(n))
				var l := home * (q - s.spot[b]) - mid
				if l.length_squared() > most * most:
					continue
				var u := l / far
				var a := u.length()
				var g := u / far
				var deep := R - a * (a - 1.0) / maxf(g.length(), 0.001)
				if deep > out[0]:
					out = [deep, (s.turn[b] * g.normalized()).normalized() if g.length() > 0.01 else Vector3.BACK]
	elif RODS.has(bone):
		var a := s.spot[b]
		var e: Vector3 = s.spot[s.fig.id[RODS[bone][0]]]
		var two := Geometry3D.get_closest_points_between_segments(a, e, at + way * from, at + way * to)
		var u := (two[0] - a).length() / maxf((e - a).length(), 0.001)
		var d := two[1] - two[0]
		out = [R + lerpf(RODS[bone][1], RODS[bone][2], u) - d.length(), d.normalized() if d.length() > 0.001 else Vector3.BACK]
	return out


## Where the shaft goes through him now. The hands and the shoulder it lies on don't count: there he holds it.
static func pokes(s: PntFrogSolve, much: float = 0.0) -> Dictionary:
	var w: int = s.fig.id.weapon
	var ends := s.fig.weapon_ends() * s.size[w]
	var way := s.weapon_way
	var out := {}
	for bone: String in BALLS.keys() + RODS.keys():
		var one := against(s, bone, s.spot[w], way, ends.x, ends.y - DULL)
		if one[0] > much:
			out[bone] = snappedf(one[0], 0.001)
	return out
