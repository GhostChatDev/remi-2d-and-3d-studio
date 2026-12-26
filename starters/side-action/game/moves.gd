class_name GameMoves
extends RefCounted
## Moves of your own for hero and foe, as key poses beside those of kit/draw/drw_moves.gd and drw_foe_moves.gd. How a pose is written: the top of drw_moves.gd.
## Names of their own, always: a name that the kit has too would change how everybody stands. After a change bake both bodies again (first lines of hero_body.gd).

const POSES: Dictionary = {
	# Turned away at the last moment: into the blow, blade across, and his weight goes with it.
	"meet": {"from": "ready", "hip": [0.10, -0.84], "lean": 16, "curl": 4, "twist": 0.8, "neck": -4, "hand_n": [0.62, -0.18], "bend_n": 1, "hand_f": [0.60, -0.04], "bend_f": 1, "grip": 1, "blade": -64, "foot_n": [-0.44, 0, 22], "foot_f": [0.46, 0, 0], "wind": [8, -4]},
	"meet_wait": {"from": "meet", "hip": [0.0, -0.86], "lean": 8, "hand_n": [0.46, 0.0], "hand_f": [0.44, 0.10], "blade": -72, "foot_n": [-0.38, 0, 0], "foot_f": [0.36, 0, 0], "wind": [-1, 0]},
	"meet_past": {"from": "meet", "hip": [0.18, -0.80], "lean": 24, "twist": 1, "hand_n": [0.90, 0.16], "grip": 0, "hand_f": [-0.40, 0.40], "blade": 18, "wind": [-6, -4]},
	# There: he lowers the blade, breathes out, and holds it up into the light.
	"arrive": {"from": "ready", "hip": [0, -0.95], "lean": 2, "curl": 6, "neck": 8, "look": 10, "hand_n": [0.30, 0.92], "hand_f": [-0.20, 0.90], "blade": 62, "foot_n": [-0.26, 0, 0], "foot_f": [0.24, 0, 0], "wind": [-2, 0]},
	"high": {"from": "arrive", "hip": [0, -0.98], "lean": -8, "curl": -10, "neck": -8, "look": -16, "hand_n": [0.32, -0.94], "bend_n": 1, "blade": -82, "wind": [-7, -3]},
}
const ALL: Dictionary = {
	"turn_away": {"phases": {"active": 9, "recovery": 10}, "pictures": 9, "keys": [[-1, "ready"], [2, "meet_wait", {"ease": "out", "hold": 7}], [18, "ready", "both"]]},
	"turned": {"phases": {"active": 14}, "whole": true, "pictures": 8, "blown": [8, -4], "keys": [[-1, "meet_wait"], [0, "meet", {"ease": "linear", "hold": 3}], [7, "meet_past", "out"], [13, "ready", "both"]]},
	"lift_light": {"phases": {"active": 48}, "whole": true, "pictures": 16, "keys": [[-1, "ready"], [12, "arrive", {"ease": "both", "hold": 10}], [36, "high", {"ease": "both", "hold": 11}]]},
	"in_light": {"phases": {"loop": 90}, "pictures": 6, "keys": [[0.0, "high"], [0.4, {"from": "high", "hip": [0, -0.96], "hand_n": [0.34, -0.92], "blade": -78, "wind": [-3, 3]}], [0.7, {"from": "high", "wind": [-9, 0]}], [1.0, "high"]]},
}

## The foe answers where it is struck: the first blow jolts it (hit_mid of the kit), the second spins it, a heavy one folds it.
const FOE_POSES: Dictionary = {
	"spun": {"from": "stand", "hip": [-0.14, -0.88], "lean": 12, "curl": 6, "twist": -1, "hand_n": [-0.70, 0.20], "hand_f": [0.60, 0.40], "blade": 160, "foot_n": [-0.44, 0, 0], "foot_f": [0.24, -0.06, 20], "wind": [12, 0]},
	"doubled": {"from": "stand", "hip": [-0.34, -0.80], "lean": 40, "curl": 14, "twist": 0.2, "hand_n": [0.30, 0.80], "hand_f": [0.50, 0.60], "blade": 70, "foot_n": [-0.52, 0, 0], "foot_f": [0.18, 0, -16], "wind": [14, -4]},
}
const FOE: Dictionary = {
	"hit_spin": {"phases": {"stun": 16}, "whole": true, "pictures": 7, "keys": [[-1, "stand"], [0, "spun"], [3, {"from": "spun", "hip": [-0.20, -0.86], "lean": 18}, {"ease": "out", "hold": 3}], [15, "stand", "both"]]},
	"hit_fold": {"phases": {"stun": 24}, "whole": true, "pictures": 9, "keys": [[-1, "stand"], [0, "doubled"], [4, {"from": "doubled", "hip": [-0.40, -0.74], "lean": 48}, {"ease": "out", "hold": 7}], [23, "stand", "both"]]},
}
