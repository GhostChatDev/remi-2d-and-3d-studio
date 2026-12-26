class_name GameSteps
extends RefCounted
## The moves that only a duel needs, as key poses for both bodies (hero_body.gd and foe_body.gd name them under own_moves and own_poses). How a pose is
## written: the top of kit/draw/drw_moves.gd. See one: kit/draw/tools/see.sh low_cut res://game/hero_body.gd      After a change bake both bodies again.

const POSES: Dictionary = {
	# On guard: the blade stands across, between him and the other one, and he sits behind it.
	"guard": {"from": "ready", "hip": [-0.12, -0.86], "lean": -4, "curl": 6, "twist": 0.6, "neck": 8, "look": 2, "hand_n": [0.62, 0.02], "bend_n": 1, "hand_f": [0.52, -0.10], "bend_f": 1, "grip": 1,
		"blade": -72, "foot_n": [-0.40, 0, 0], "foot_f": [0.30, 0, 0], "wind": [-1, 0]},
	"guard_hit": {"from": "guard", "hip": [-0.24, -0.82], "lean": -12, "hand_n": [0.44, 0.02], "hand_f": [0.36, -0.08], "blade": -84, "foot_n": [-0.46, 0, 0], "wind": [6, 1]},
	"guard_low": {"from": "guard", "hip": [-0.10, -0.60], "lean": 16, "curl": 10, "neck": -10, "hand_n": [0.60, 0.42], "hand_f": [0.50, 0.30], "blade": -58, "foot_n": [-0.40, 0, 14], "foot_f": [0.36, 0, 0]},
	"guard_low_hit": {"from": "guard_low", "hip": [-0.20, -0.58], "lean": 6, "hand_n": [0.42, 0.42], "hand_f": [0.34, 0.30], "blade": -72, "wind": [6, 1]},
	# The low cut: down on the far heel, the blade flat over the floor.
	"low_wind": {"from": "crouched", "hip": [-0.18, -0.60], "lean": 20, "twist": -0.8, "hand_n": [-0.62, 0.36], "hand_f": [-0.30, 0.44], "bend_f": -1, "grip": 1, "blade": 176, "foot_n": [-0.42, 0, 14], "foot_f": [0.34, 0, 0], "wind": [-1, 0]},
	"low_hit": {"from": "low_wind", "hip": [0.10, -0.54], "lean": 40, "curl": 10, "twist": 1, "neck": -16, "look": -6, "hand_n": [0.80, 0.80], "hand_f": [-0.62, 0.10], "bend_f": 1, "grip": 0, "blade": 6, "foot_n": [-0.56, 0, 40], "foot_f": [0.62, 0, 0], "wind": [-9, -4]},
	"low_end": {"from": "low_hit", "lean": 34, "twist": 0.2, "hand_n": [0.66, 0.10], "blade": -52, "wind": [2, -6]},
	# He takes the other one by the collar and pulls him past himself.
	"grab": {"from": "ready", "hip": [0.10, -0.86], "lean": 20, "twist": -0.7, "hand_f": [0.96, -0.02], "bend_f": -1, "hand_n": [-0.52, 0.66], "blade": 150, "foot_n": [-0.44, 0, 24], "foot_f": [0.50, 0, 0], "wind": [-6, -2]},
	"pull": {"from": "grab", "hip": [-0.10, -0.80], "lean": -16, "curl": -6, "twist": 0.6, "hand_f": [0.30, -0.72], "hand_n": [-0.66, 0.42], "blade": 170, "foot_n": [-0.44, 0, 0], "foot_f": [0.40, 0, -8], "wind": [5, 2]},
	"cast": {"from": "pull", "hip": [-0.04, -0.72], "lean": 34, "curl": 12, "twist": 1, "hand_f": [-0.50, 0.66], "bend_f": 1, "hand_n": [0.30, 0.74], "blade": 60, "foot_n": [-0.48, 0, 20], "foot_f": [0.44, 0, 0], "wind": [-8, -6]},
	# Struck off his feet, along the ground, and up again.
	"thrown": {"from": "struck", "hip": [0, -0.98], "lean": -62, "curl": -16, "neck": -12, "hand_n": [0.70, -0.50], "hand_f": [0.60, -0.70], "blade": -60, "foot_n": [0.56, -0.66, -40], "foot_f": [0.80, -0.50, -40], "wind": [12, 4], "air": 1},
	"on_back": {"from": "thrown", "hip": [0.05, -0.30], "lean": -86, "curl": 0, "neck": 6, "look": 0, "hand_n": [0.52, -0.80], "bend_n": 1, "hand_f": [-0.30, -0.90], "bend_f": 1, "blade": 176, "foot_n": [0.98, -0.14, -60], "foot_f": [0.74, -0.10, 0], "wind": [0, -4], "air": 0},
	"bounced": {"from": "on_back", "hip": [0.05, -0.46], "lean": -78, "neck": -12, "hand_n": [0.66, -0.50], "hand_f": [0.10, -0.90], "blade": 150, "foot_n": [0.90, -0.34, -50], "foot_f": [0.74, -0.26, -30], "air": 1},
	"back_step": {"from": "ready", "hip": [-0.16, -0.98], "lean": -10, "curl": 8, "neck": 10, "hand_n": [0.70, 0.30], "hand_f": [0.60, 0.10], "blade": -20, "foot_n": [-0.44, -0.16, 30], "foot_f": [0.34, -0.10, -10], "wind": [9, 0], "air": 1},
	"up_high": {"from": "ready", "hip": [0, -0.97], "lean": -6, "curl": -8, "twist": 0.2, "neck": -6, "look": -10, "hand_n": [0.30, -0.95], "bend_n": 1, "hand_f": [-0.30, 0.72], "blade": -84, "foot_n": [-0.24, 0, 0], "foot_f": [0.26, 0, 0], "wind": [-2, 1]},
}

const ALL: Dictionary = {
	"block_high": {"phases": {"loop": 40}, "pictures": 3, "keys": [[0.0, "guard"], [0.5, {"from": "guard", "hip": [-0.12, -0.85], "blade": -70}], [1.0, "guard"]]},
	"block_low": {"phases": {"loop": 40}, "pictures": 3, "keys": [[0.0, "guard_low"], [0.5, {"from": "guard_low", "hip": [-0.10, -0.59], "blade": -56}], [1.0, "guard_low"]]},
	# Small steps, never crossed: the far foot goes, the near one follows.
	"walk_f": {"phases": {"loop": 28}, "keys": [
		[0.0, {"from": "ready", "hip": [-0.04, -0.91], "foot_f": [0.34, 0, 0], "foot_n": [-0.20, 0, 0]}],
		[0.25, {"from": "ready", "hip": [0.0, -0.94], "foot_f": [0.20, 0, 0], "foot_n": [-0.34, 0, 24], "blade": 27}],
		[0.5, {"from": "ready", "hip": [-0.02, -0.91], "foot_f": [0.06, 0, 0], "foot_n": [-0.30, -0.08, 20], "blade": 24}],
		[0.75, {"from": "ready", "hip": [-0.02, -0.94], "foot_f": [0.20, -0.09, -8], "foot_n": [-0.10, 0, 0], "blade": 28}],
		[1.0, {"from": "ready", "hip": [-0.04, -0.91], "foot_f": [0.34, 0, 0], "foot_n": [-0.20, 0, 0]}]]},
	"low_cut": {"phases": {"startup": 7, "active": 3, "recovery": 13}, "pictures": 13, "keys": [[-1, "crouched"], [3, "low_wind", {"ease": "out", "hold": 2}], [7, "low_hit", {"ease": "in", "hold": 2}], [12, "low_end", "out"], [22, "crouched", "both"]]},
	"throw": {"phases": {"startup": 5, "active": 20, "recovery": 24}, "pictures": 16, "keys": [[-1, "ready"], [5, "grab", {"ease": "in", "hold": 3}], [15, "pull", "both"], [23, "cast", {"ease": "in", "hold": 8}], [48, "ready", "both"]]},
	"launched": {"phases": {"stun": 24}, "pictures": 8, "keys": [[-1, "ready"], [3, "struck", "out"], [23, "thrown", "both"]]},
	"knockdown": {"phases": {"stun": 40}, "pictures": 12, "keys": [[-1, "thrown"], [10, "on_back", "in"], [17, "bounced", "out"], [26, "on_back", "in"], [39, "on_back"]]},
	"lie": {"phases": {"loop": 60}, "pictures": 3, "keys": [[0.0, "on_back"], [0.5, {"from": "on_back", "curl": 2}], [1.0, "on_back"]]},
	"get_up": {"phases": {"startup": 8, "active": 8, "recovery": 8}, "pictures": 10, "keys": [[-1, "on_back"], [9, {"from": "kneeling", "hip": [-0.16, -0.40], "lean": 10}, "both"], [15, "crouched", "both"], [23, "ready", "both"]]},
	"backdash": {"phases": {"startup": 5, "active": 12, "recovery": 5}, "pictures": 8, "keys": [[-1, "ready"], [4, {"from": "crouched", "hip": [-0.02, -0.78], "lean": 8}, "out"], [10, "back_step", "out"], [21, "ready", "both"]]},
	"win": {"phases": {"loop": 90}, "pictures": 5, "keys": [[0.0, "up_high"], [0.5, {"from": "up_high", "hip": [0, -0.95], "hand_n": [0.34, -0.90], "blade": -78}], [1.0, "up_high"]]},
}
