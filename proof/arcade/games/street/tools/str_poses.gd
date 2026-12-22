class_name StrPoses
extends RefCounted
## What makes the four move differently: other clips under the same name, own clips, and a style laid over the stance.
## Channels are those of RigPose: P place of the hips, R hips turn, S spine, C chest, H head, LH RH hands, LF RF feet, G fists.

const SOURCE: Dictionary = {"bram": {"win": "str_laugh"}, "juno": {"win": "str_hooray"}, "vesna": {"win": "str_proud"}}
const CLIPS: Dictionary = {
	# arms crossed over the beard, the whole chest laughs
	"str_laugh": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0, -0.04, 0], "r": [-4, -24, 0], "s": [-8, 0, 0], "c": [-8, 0, 0], "h": [-12, 6, 0], "L": [0.10, -0.26, -0.27], "R": [-0.08, -0.20, -0.30], "el": [-1, -0.5, 0.1], "er": [1, -0.5, 0.1], "fl": [-0.24, 0, -0.16], "fr": [0.24, 0, -0.06], "tr": [0, -30, 0]}],
		[0.25, {"p": [0, -0.02, 0], "c": [-14, 0, 0], "h": [-22, 6, 0]}],
		[0.5, {"p": [0, -0.05, 0], "c": [-6, 0, 0], "h": [-12, 6, 0]}],
		[0.75, {"p": [0, -0.02, 0], "c": [-13, 0, 0], "h": [-20, 6, 0]}],
		[1.0, {"p": [0, -0.04, 0], "c": [-8, 0, 0], "h": [-12, 6, 0]}]]},
	# jumps on the spot with both fists in the air
	"str_hooray": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0, -0.20, 0], "r": [8, -26, 0], "s": [8, 0, 0], "c": [4, 0, 0], "L": [-0.24, -0.10, -0.26], "R": [0.24, -0.10, -0.22], "el": [-0.8, -0.8, 0.4], "er": [0.8, -0.8, 0.4], "F": [1, 1, 0]}],
		[0.35, {"p": [0, 0.16, 0], "r": [-2, -26, 0], "s": [-6, 0, 0], "c": [-8, 0, 0], "h": [-10, 4, 0], "LW": [-0.30, 2.04, -0.08], "RW": [0.32, 2.08, -0.04], "fl": [-0.12, 0.22, -0.10], "tl": [44, 6, 0], "fr": [0.13, 0.34, 0.14], "tr": [70, -10, 0]}],
		[0.7, {"p": [0, 0.02, 0], "LW": [-0.28, 1.86, -0.10], "RW": [0.30, 1.9, -0.06], "fl": [-0.12, 0.0, -0.10], "tl": [14, 6, 0], "fr": [0.13, 0.02, 0.02], "tr": [20, -12, 0]}],
		[1.0, {"base": "stand", "p": [0, -0.20, 0], "r": [8, -26, 0], "s": [8, 0, 0], "c": [4, 0, 0], "L": [-0.24, -0.10, -0.26], "R": [0.24, -0.10, -0.22], "el": [-0.8, -0.8, 0.4], "er": [0.8, -0.8, 0.4], "F": [1, 1, 0]}]]},
	# one hand on the hip, the pipe over the shoulder, the chin high
	"str_proud": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0.03, -0.01, 0], "r": [-2, -34, 0], "s": [-6, 4, 0], "c": [-6, 4, 0], "h": [-10, 14, 0], "L": [-0.24, -0.40, -0.10], "el": [-1, 0, 0.4], "R": [0.16, -0.06, -0.26], "er": [0.8, -1, 0.1], "blade": [0.10, 0.75, 0.65], "F": [0.5, 1, 0], "fr": [0.17, 0, 0.02], "tr": [0, -36, 0]}],
		[0.5, {"p": [0.03, -0.022, 0], "c": [-9, 4, 0], "h": [-13, 14, 0]}],
		[1.0, {"p": [0.03, -0.01, 0], "c": [-6, 4, 0], "h": [-10, 14, 0]}]]},
}
## Clips done with a thing in the hand.
const HOLD: Dictionary = {"vesna": {"sword_1": "sword", "sword_2": "sword", "sword_3": "sword", "sword_up": "sword", "win": "sword"}}
## Clips that are a stance from start to end; in moves the style fades in at the start and the end.
const STANCES: Array[String] = ["guard_idle", "walk_f", "walk_b", "crouch", "block_high", "block_low"]
## who -> changes of the fighting stance: channel -> [x, y, z] to add. "walk" etc. use the same.
const STYLE: Dictionary = {
	"suna": {RigPose.P: Vector3(0, 0.05, 0.0), RigPose.S: Vector3(-6, 0, 0), RigPose.C: Vector3(-6, 6, 0), RigPose.LH: Vector3(-0.02, 0.06, -0.10), RigPose.RH: Vector3(0.12, -0.16, 0.10), RigPose.G: Vector3(-0.85, -0.7, 0.1)},
	"bram": {RigPose.P: Vector3(0, -0.10, 0.02), RigPose.S: Vector3(6, 0, 0), RigPose.LH: Vector3(-0.16, -0.10, -0.06), RigPose.RH: Vector3(0.18, -0.06, -0.10), RigPose.G: Vector3(-0.8, -0.8, 0.5), RigPose.LF: Vector3(-0.06, 0, -0.08), RigPose.RF: Vector3(0.05, 0, 0.08)},
	"juno": {RigPose.P: Vector3(0, -0.02, -0.04), RigPose.R: Vector3(4, 14, 0), RigPose.LH: Vector3(-0.08, -0.12, 0.02), RigPose.RH: Vector3(0.05, 0.02, 0.02)},
	"vesna": {RigPose.P: Vector3(0, 0.075, 0.0), RigPose.R: Vector3(-4, -22, 0), RigPose.S: Vector3(-9, 0, 0), RigPose.C: Vector3(-8, 0, 0), RigPose.LH: Vector3(0.0, -0.06, -0.10), RigPose.RH: Vector3(0.16, -0.38, 0.30), RigPose.G: Vector3(-0.6, 0, 0.1)},
}


static func add_clips() -> void:
	for id: String in CLIPS:
		RigClips.add(id, CLIPS[id])


static func source(who: String, clip: String) -> String:
	return SOURCE.get(who, {}).get(clip, clip)


static func style(clip: String, phase: String, t: float, pose: PackedVector3Array, who: String) -> void:
	var much := 0.0
	if clip in STANCES:
		much = 1.0 if clip in ["guard_idle", "walk_f", "walk_b"] else 0.35
	elif phase == "startup":
		much = pow(1.0 - t, 2.0)
	elif phase == "recovery":
		much = pow(t, 2.0)
	if much <= 0.0 or clip in ["get_up", "jump", "land"] and phase == "startup":
		return
	for channel: int in STYLE[who]:
		pose[channel] += STYLE[who][channel] * much
	pose[RigPose.G] = pose[RigPose.G].clamp(Vector3.ZERO, Vector3.ONE)
	if who == "juno" and clip == "guard_idle":          # never still: a hop on the toes in every breath
		pose[RigPose.P].y += absf(sin(t * TAU)) * 0.05 - 0.02
		pose[RigPose.LF].y += maxf(0.0, sin(t * TAU)) * 0.04
		pose[RigPose.RF].y += maxf(0.0, sin(t * TAU + 0.6)) * 0.05
	elif who == "suna" and clip == "guard_idle":        # sways like a kite on its string
		pose[RigPose.LH] += Vector3(sin(t * TAU) * 0.05, cos(t * TAU) * 0.05, 0)
		pose[RigPose.RH] += Vector3(cos(t * TAU) * 0.04, sin(t * TAU) * 0.06, 0)
	elif who == "bram" and clip == "guard_idle":
		pose[RigPose.C].x += sin(t * TAU) * 4.0
		pose[RigPose.LH].y += sin(t * TAU) * 0.03
