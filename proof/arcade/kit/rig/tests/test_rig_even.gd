extends TestKit
## On a screen with 90 to 144 pictures a second a body of bones glides over its planted foot; a step still sees the pose of the step; a slash hangs
## on the limb that is shown. Runs itself again with other numbers of pictures a second.

const WAY: float = 0.03                # metres a step
var how: String = "even"


## Walks, and notes in every picture where hips and the ball of his left foot are shown.
class Walk extends Node3D:
	var body: RigBody3
	var trail: RigTrail
	var far: float = 0.0
	var steps: int = 0
	var wrong: int = 0                 # steps that did not find the pose of the step before
	var hips := PackedVector3Array()
	var foot := PackedVector3Array()
	var gap: float = 0.0               # from the end of the slash to the foot that is shown
	var _last := Quaternion.IDENTITY

	func _init() -> void:
		process_priority = 2000        # after all have shown themselves
		body = RigBody3.build(RigLooks.ALL["bruno_kaz"])
		trail = RigTrail.make(body, "foot_l")
		trail.lit = true
		add_child(body)
		add_child(trail)

	func _physics_process(_d: float) -> void:
		if steps > 1 and not body.skeleton.get_bone_pose_rotation(RigBones.THIGH_L).is_equal_approx(_last):
			wrong += 1
		steps += 1
		far += WAY / RigClips.stride("walk_f")
		body.position.z -= WAY
		body.pose("walk_f", "loop", fposmod(far, 1.0))
		trail.step()
		_last = body.solved().local[RigBones.THIGH_L]

	func _process(_d: float) -> void:
		var world := body.get_global_transform_interpolated()
		hips.append(world * body.skeleton.get_bone_global_pose(0).origin)
		foot.append(world * body.skeleton.get_bone_global_pose(RigBones.TOES_L).origin)
		if steps > 30:
			var v: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			gap = maxf(gap, v[0].distance_to(foot[-1]))


func run() -> void:
	var words := OS.get_cmdline_user_args()
	if not words.is_empty():
		how = words[0]
		await _child(words[1].to_int())
		return
	for rate: int in [60, 90, 120, 144]:
		_again("even", rate)
	_again("nodes", 144)


func _again(what: String, rate: int) -> void:
	var said := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", str(rate), "-s", get_script().resource_path, "--", what, str(rate)], said, true)
	for line in (said[0] as String).split("\n"):
		if line.begins_with("PASS: ") or line.begins_with("FAIL: "):
			check(line.begins_with("PASS"), "%d pictures a second: %s" % [rate, line.substr(6)])
	check("RESULT: PASS" in said[0] and not "ERROR" in said[0], "%d pictures a second: it ran to its end" % rate)


func _child(rate: int) -> void:
	var w := Walk.new()
	root.add_child(w)
	Even.keep(w)
	await frames(60)
	if how == "nodes":                                         # what the engine does alone
		for n in w.body.skeleton.get_children():
			if n is EvenBones:
				n.free()
	w.hips.clear()
	w.foot.clear()
	w.gap = 0.0
	await frames(int(2.0 * RigClips.stride("walk_f") / WAY))
	var jumps := 0.0
	var stood := 0
	var ways: Array[float] = []
	var uneven := 0.0
	for i in range(1, w.foot.size()):
		ways.append(w.hips[i - 1].z - w.hips[i].z)
		uneven = maxf(uneven, absf(ways[-1] - ways[-2]) * 1000.0 if i > 1 else 0.0)
		if w.foot[i].y < 0.0315 and w.foot[i - 1].y < 0.0315:
			stood += 1
			jumps = maxf(jumps, absf(w.foot[i].z - w.foot[i - 1].z) * 1000.0)
	if how == "nodes":
		check(jumps > 6.0, "without the bones between two steps the planted foot jumps %.1f mm: this test can see it" % jumps)
		return
	check(stood > 12 and jumps < 10.0 * 60.0 / rate,                        # so much it rolls in the clip itself: 9.4 mm in one step
			 "the planted foot moves at most %.1f mm from picture to picture (%d pictures)" % [jumps, stood])
	var fair := WAY * 60.0 / rate
	check(uneven < fair * 450.0, "the hips go about %.1f mm a picture, and from one to the next it differs by at most %.1f" % [fair * 1000.0, uneven])
	check(w.wrong == 0, "every step finds the pose of the step before")
	check(w.gap < 0.012, "the slash ends %.1f mm from the foot that is shown" % (w.gap * 1000.0))
	if rate == 144:
		_costs(w)


## Of one body for one picture.
func _costs(w: Walk) -> void:
	var bones: EvenBones
	for n in w.body.skeleton.get_children():
		bones = n if n is EvenBones else bones
	var tries: Array[float] = []
	for i in 40:
		var from := Time.get_ticks_usec()
		for k in 20:
			bones._process(0.0)
			w.body.skeleton.force_update_all_bone_transforms()
		tries.append((Time.get_ticks_usec() - from) / 20000.0)
	tries.sort()
	check(bones._between and bones._turns.size() > 10, "%d bones turn between two steps" % bones._turns.size())
	print("TIME: a body between two steps costs %.3f ms a picture in the middle, %.3f at best" % [tries[20], tries[0]])
	check(tries[0] < 0.05, "a body between two steps costs %.3f ms a picture" % tries[0])
