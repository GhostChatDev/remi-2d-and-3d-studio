class_name Moves
extends RefCounted
## Animations made from code for anything built by People: idle, walk, jump, talk (people) and
## idle, walk (the fox). Angles in radians, times in seconds. The step length matches the speed,
## so feet do not slide: one walk cycle covers STRIDE metres.

const STRIDE: float = 2.6          # m per walk cycle at full speed
const BLEND: float = 0.15          # s to change from one animation to another

## part -> list of [time 0..1, rotation x, rotation z]
const PEOPLE: Dictionary = {
	"idle": {"time": 3.2, "loop": true, "bob": [0.0, -0.012], "parts": {
		"ArmL": [[0, 0.02, -0.06], [0.5, 0.05, -0.10]], "ArmR": [[0, 0.30, 0.06], [0.5, 0.34, 0.09]],
		"Head": [[0, 0.0, 0.0], [0.5, 0.04, 0.02]], "LegL": [[0, 0, -0.03]], "LegR": [[0, 0, 0.03]]}},
	"walk": {"time": 1.0, "loop": true, "bob": [-0.035, 0.02], "parts": {
		"ArmL": [[0, -0.55, -0.08], [0.5, 0.55, -0.08]], "ArmR": [[0, 0.60, 0.06], [0.5, 0.10, 0.06]],
		"LegL": [[0, 0.62, 0], [0.5, -0.62, 0]], "LegR": [[0, -0.62, 0], [0.5, 0.62, 0]], "Head": [[0, 0.05, 0.03], [0.5, 0.05, -0.03]]}},
	"jump": {"time": 0.4, "loop": false, "bob": [0.0, 0.0], "parts": {
		"ArmL": [[0, 0.2, -0.2], [1.0, 1.0, -0.8]], "ArmR": [[0, 0.3, 0.2], [1.0, 1.1, 0.7]],
		"LegL": [[0, 0.1, 0], [1.0, 0.75, 0]], "LegR": [[0, -0.1, 0], [1.0, -0.35, 0]], "Head": [[0, 0.1, 0], [1.0, -0.12, 0]]}},
	"talk": {"time": 1.6, "loop": true, "bob": [0.0, -0.01], "parts": {
		"ArmL": [[0, 0.3, -0.25], [0.35, 0.95, -0.35], [0.6, 0.6, -0.2]], "ArmR": [[0, 0.25, 0.1], [0.5, 0.35, 0.12]],
		"Head": [[0, 0.05, 0.05], [0.4, -0.08, -0.05]], "LegL": [[0, 0, -0.03]], "LegR": [[0, 0, 0.03]]}},
}
const FOX: Dictionary = {
	"idle": {"time": 2.4, "loop": true, "bob": [0.0, -0.008], "parts": {"Tail": [[0, 0.0, -0.35], [0.5, 0.1, 0.35]], "Head": [[0, 0, 0], [0.6, 0.12, 0.10]]}},
	"walk": {"time": 0.5, "loop": true, "bob": [0.0, 0.03], "parts": {"LegL": [[0, 0.7, 0], [0.5, -0.7, 0]], "LegR": [[0, -0.7, 0], [0.5, 0.7, 0]],
		"BackL": [[0, -0.7, 0], [0.5, 0.7, 0]], "BackR": [[0, 0.7, 0], [0.5, -0.7, 0]], "Tail": [[0, 0.35, -0.1], [0.5, 0.35, 0.1]], "Head": [[0, 0, 0]]}},
}


static func add_to(who: Node3D, table: Dictionary) -> AnimationPlayer:
	var library := AnimationLibrary.new()
	var hips: Node3D = who.get_node("Hips")
	for id: String in table:
		var spec: Dictionary = table[id]
		var a := Animation.new()
		a.length = spec.time
		a.loop_mode = Animation.LOOP_LINEAR if spec.loop else Animation.LOOP_NONE
		for part: String in spec.parts:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "Hips/" + part)
			for k: Array in spec.parts[part]:
				a.rotation_track_insert_key(t, k[0] * spec.time, Quaternion.from_euler(Vector3(k[1], 0, k[2])))
			if spec.loop:
				var first: Array = spec.parts[part][0]
				a.rotation_track_insert_key(t, spec.time, Quaternion.from_euler(Vector3(first[1], 0, first[2])))
		var b := a.add_track(Animation.TYPE_POSITION_3D)   # the hips go up and down twice per cycle
		a.track_set_path(b, "Hips")
		for i in 5:
			a.position_track_insert_key(b, i * 0.25 * spec.time, hips.position + Vector3(0, spec.bob[i % 2], 0))
		library.add_animation(id, a)
	var player := AnimationPlayer.new()
	player.name = "Moves"
	player.playback_default_blend_time = BLEND
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	who.add_child(player)
	player.add_animation_library("", library)
	player.play("idle")
	return player


## Walk speed in cycles, so the feet match the ground at any speed (m/s).
static func walk_scale(speed: float) -> float:
	return speed / STRIDE
