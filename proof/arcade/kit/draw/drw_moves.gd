class_name DrwMoves
extends RefCounted
## The move library of the drawn bodies: a few key poses with step numbers; DrwMove makes everything between them. One move serves every body.
## See a move:  kit/draw/tools/see.sh cut            film.png, path.png and the faults of the motion viewer, in look_film/drw_winder_cut
##              kit/draw/tools/see.sh cut drw_smith  the same move on another body
##
## A POSE. All lengths in the measure of the body, so it fits a tall and a short one. x forward, y DOWN as in Godot, feet at 0, 0.
##   hip      [x, y] in leg lengths. y -0.97 stands, -0.75 is a deep stance, -0.5 a knee on the floor; above -1 only in the air
##   lean     degrees the trunk leans forward; curl: more of it at the chest than at the hip (a stoop, or a bow bent back)
##   twist    -1..1, the near shoulder forward; stretch: 0.9 pressed together, 1.1 drawn long
##   neck     degrees more than the trunk gives; look: turns the face, + looks down
##   hand_n   [x, y] in arm lengths from its own shoulder: [0.9, 0] straight forward, [0, 1] hangs, [-0.4, -0.7] behind the head. n = near, holds
##            the weapon; hand_f = the far one. grip 1: the far hand holds the weapon too. bend_n, bend_f: 1 or -1, to which side the elbow goes
##   blade    degrees of the weapon: 0 forward, 90 down, -90 up. Never jumps: 170 and -190 are the same place, the number says which way it goes round
##   reach    below 1: the weapon points to the eye and looks shorter. By itself it does so before it would cut into the floor
##   foot_n, foot_f   [x, y, degrees] of the sole: y 0 stands, degrees + heel up, - toes up. A standing foot keeps its number, then it stays put
##   loose    0..1, for bodies of blocks: they come apart; roll: degrees a load between both hands turns over
##   wind     [x, y] blows on hair and cloth: [-6, -3] back and up
##   from     name of a pose this one changes a little
## Left out of a key = goes on to the next key that names it.
##
## A MOVE. "phases": {phase: steps}, 60 steps a second, in the order they are played. The first step of "active" is the CONTACT: the picture that
## stands in the freeze, so make it the widest and clearest pose of all. "keys": [step, pose, how]; -1 = where he comes from, one step before.
##   how      how he gets THERE: "both" "in" "out" "slow" "snap" "over" "linear" (DrwMove.eased), or {"ease": "out", "hold": 3}: stands 3 steps
## A loop: "phases": {"loop": steps}, keys at 0..1 of the round. "stride": leg lengths it travels in a round: standing feet then go with the floor,
##   only the first x of a stand counts. "tracks" are channels with keys of their own, "other_leg": the far foot does the same half a round later,
##   "twice": these channels are written for half a round. "pictures": how many, evenly; left out: a new one wherever the body moved 2 px.
##
## A GOOD BLOW: 1 wind-up against the way of the blow, body and all, reached early and held (60 % of the startup). 2 one key in the middle of the
## swing with the hips already there and the blade far behind. 3 the contact: long line from the back foot to the tip. 4 hold it 2 or 3 steps.
## 5 through, lower and further than you think. 6 hold that too, then home slowly. Look at film.png as black shapes: can you tell 1, 3 and 5 apart?

const POSES: Dictionary = {
	# The stand: weight on the back foot, point of the blade low in front, free hand at the belt. Hood, tail, coat and blade lie apart.
	"ready": {"hip": [-0.05, -0.93], "lean": 5, "curl": 3, "twist": 0.3, "stretch": 1.0, "neck": -4, "look": 0, "hand_n": [0.42, 0.70], "bend_n": 1, "hand_f": [-0.30, 0.74], "bend_f": 1, "grip": 0,
		"blade": 30, "reach": 1.0, "foot_n": [-0.27, 0, 0], "foot_f": [0.24, 0, 0], "wind": [-1, 0]},

	# A cut from above, near foot stays, far foot steps in.
	"cut_wind": {"hip": [-0.24, -0.84], "lean": -14, "curl": -14, "twist": -0.8, "neck": 26, "look": 6, "hand_n": [-0.36, -0.74], "hand_f": [-0.1, -0.7], "bend_f": -1, "grip": 1,
		"blade": -168, "reach": 1.0, "wind": [-1, 0], "foot_n": [-0.52, 0, 0], "foot_f": [0.20, 0, -10]},
	"cut_swing": {"hip": [0.02, -0.80], "lean": 14, "curl": 6, "twist": 0.4, "neck": 8, "look": 6, "hand_n": [0.42, -0.72], "grip": 1, "blade": -64, "foot_n": [-0.52, 0, 14], "foot_f": [0.60, -0.03, -8]},
	"cut_hit": {"hip": [0.17, -0.74], "lean": 28, "curl": 9, "twist": 1, "neck": 2, "look": 4, "hand_n": [0.97, 0.16], "hand_f": [0.74, 0.15], "bend_f": 1, "grip": 1,
		"blade": 3, "reach": 1.0, "wind": [-9, -9], "foot_n": [-0.52, 0, 30], "foot_f": [0.72, 0, 0]},
	"cut_pass": {"hip": [0.21, -0.71], "lean": 36, "curl": 12, "twist": 0.6, "hand_n": [0.62, 0.62], "grip": 1, "blade": 84},
	"cut_home": {"hip": [0.02, -0.84], "lean": 16, "curl": 8, "twist": -0.2, "hand_n": [-0.05, 0.62], "blade": 112, "wind": [-9, 1]},
	"cut_end": {"hip": [0.22, -0.69], "lean": 38, "curl": 14, "twist": -0.8, "neck": -6, "look": -4, "hand_n": [-0.48, 0.78], "hand_f": [0.05, 0.72], "grip": 0.0,
		"blade": 172, "reach": 1.0, "wind": [3, -9], "foot_n": [-0.52, 0, 30], "foot_f": [0.72, 0, 0]},
}

const ALL: Dictionary = {
	# Breath and weight: in, over to the front foot, out, back. The blade answers last.
	"idle": {"phases": {"loop": 96}, "pictures": 12, "keys": [[0.0, "ready"]], "tracks": {
		"hip": [[0.0, [-0.08, -0.915]], [0.30, [-0.06, -0.955]], [0.55, [0.01, -0.94]], [0.80, [-0.02, -0.905]]],
		"lean": [[0.0, 6.0], [0.32, 3.0], [0.75, 7.0]],
		"curl": [[0.0, 5.0], [0.34, -2.0], [0.80, 6.0]],
		"stretch": [[0.0, 0.98], [0.32, 1.05], [0.78, 0.98]],
		"look": [[0.0, 2.0], [0.40, -3.0], [0.85, 3.0]],
		"hand_n": [[0.0, [0.42, 0.72]], [0.36, [0.45, 0.64]], [0.82, [0.40, 0.75]]],
		"hand_f": [[0.0, [-0.30, 0.76]], [0.40, [-0.36, 0.70]], [0.86, [-0.28, 0.78]]],
		"blade": [[0.0, 31.0], [0.42, 26.0], [0.90, 34.0]],
		"wind": [[0.0, [-0.8, 0]], [0.45, [-2.6, -0.4]], [0.80, [-0.6, 0]]]}},

	# Contact, down, passing, up, twice. The sword trails, the free arm pumps.
	"run": {"phases": {"loop": 20}, "pictures": 10, "stride": 2.15, "other_leg": true, "twice": ["hip", "lean", "stretch", "look"],
		"keys": [[0.0, {"bend_n": 1, "bend_f": 1, "grip": 0, "reach": 1.0, "wind": [-7, -5], "neck": -4, "curl": 9}]], "tracks": {
		"foot_n": [[0.0, [0.52, 0, -18]], [0.07, [0.4, 0, 0]], [0.28, [0, 0, 8]], [0.40, [0, 0, 46]], [0.49, [-0.70, -0.20, 66]], [0.60, [-0.66, -0.47, 98]], [0.75, [0.0, -0.47, 52]], [0.89, [0.63, -0.24, 2]]],
		"hip": [[0.0, [0.03, -0.92]], [0.09, [0.05, -0.865]], [0.23, [0.04, -0.94]], [0.38, [0.03, -0.995]]],
		"lean": [[0.0, 24.0], [0.12, 29.0], [0.38, 20.0]],
		"stretch": [[0.0, 1.0], [0.10, 0.96], [0.36, 1.04]],
		"look": [[0.0, -4.0], [0.14, -1.0], [0.40, -8.0]],
		"twist": [[0.0, -1.0], [0.5, 0.9]],
		"hand_n": [[0.0, [-0.90, 0.36]], [0.5, [-0.56, 0.74]]],
		"blade": [[0.06, 166.0], [0.56, 178.0]],
		"hand_f": [[0.0, [0.66, 0.0]], [0.25, [0.30, 0.62]], [0.5, [-0.52, 0.52]], [0.75, [0.22, 0.62]]]}},

	"cut": {"phases": {"startup": 8, "active": 4, "recovery": 20}, "keys": [
		[-1, "ready"], [3.5, "cut_wind", {"ease": "out", "hold": 1.8}], [7, "cut_swing", "in"], [8, "cut_hit", {"ease": "linear", "hold": 3}],
		[12.5, "cut_pass", "in"], [15, "cut_end", {"ease": "out", "hold": 5}], [23, "cut_home", "in"], [31, "ready", "out"]]},
}


static func move(name: String, all: Dictionary = ALL, poses: Dictionary = POSES) -> DrwMove:
	return DrwMove.make(all[name], poses)
