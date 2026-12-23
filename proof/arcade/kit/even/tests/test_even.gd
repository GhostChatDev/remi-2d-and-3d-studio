extends TestKit
## Even decides by the pictures a second, not by the screen; it shows the way between two steps and never the way of a jump; bones too.
## Runs itself again with other numbers of pictures a second.

var _stage: Node3D


class Walker extends CharacterBody3D:
	var v: float = 0.1
	func _physics_process(_d: float) -> void:
		position.x += v


## A skeleton whose bone turns 10 degrees a step.
class Turner extends Skeleton3D:
	var seen_wrong: int = 0            # steps that did not find the pose they had left
	var deg: float = 0.0
	var shown: Array[float] = []       # in every picture
	func _process(_d: float) -> void:
		shown.append(rad_to_deg(get_bone_pose_rotation(0).get_angle()))
	func _physics_process(_d: float) -> void:
		if absf(rad_to_deg(get_bone_pose_rotation(0).get_angle()) - deg) > 0.1:
			seen_wrong += 1
		deg = fmod(deg + 10.0, 170.0)
		set_bone_pose_rotation(0, Quaternion(Vector3.UP, deg_to_rad(deg)))


func run() -> void:
	var how := OS.get_cmdline_user_args()
	if not how.is_empty():
		await _child(how[0].to_int())
		return
	for rate: int in [60, 90, 144]:
		var said := []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", str(rate), "-s", "res://kit/even/tests/test_even.gd", "--", str(rate)], said, true)
		var text: String = said[0]
		for line in text.split("\n"):
			if line.begins_with("PASS: ") or line.begins_with("FAIL: "):
				check(line.begins_with("PASS"), "%d pictures a second: %s" % [rate, line.substr(6)])
		check("RESULT: PASS" in text and not "ERROR" in text, "%d pictures a second: it ran to its end" % rate)
		if "ERROR" in text:
			print(text.right(1500))


func _child(rate: int) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var body := Walker.new()
	var camera := Camera3D.new()
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	for n: Node in [body, camera, many]:
		_stage.add_child(n)
	var bones := Turner.new()
	bones.add_bone("a")
	EvenBones.wear(bones)
	_stage.add_child(bones)
	var e := Even.keep(_stage)
	check(Even.keep(_stage) == e, "asked twice there is one")
	await frames(40)
	check(Even.on() == (rate > 66), "the way between two steps is shown: %s" % Even.on())
	check(is_equal_approx(Engine.physics_jitter_fix, 0.0 if rate > 66 else 0.5), "the engine smooths its steps by %.1f" % Engine.physics_jitter_fix)
	if rate <= 66:
		check(Even.part() == 1.0, "part is always 1")
		return
	check(many.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF, "sparks in one node are not mixed")
	var ways := await _pictures(body, 30)
	check(ways[0] > 0.06 * 60 / rate and ways[1] < 0.14 * 60 / rate, "a body goes %.3f to %.3f m a picture" % ways)
	var uneven := 0.0
	for i in range(-20, 0):
		var turn := bones.shown[i] - bones.shown[i - 1]
		uneven = maxf(uneven, absf(turn - 600.0 / rate) if turn > 0.0 else 0.0)
	check(uneven < 0.1, "a bone that turns 10 degrees a step turns %.1f in every picture, give or take %.2f" % [600.0 / rate, uneven])
	check(bones.seen_wrong == 0, "and every step finds the pose of the step before")
	await _jumps(body, camera)
	Even.keep(_stage, false)
	check(not Even.on() and Engine.physics_jitter_fix == 0.5, "who says no is obeyed at once, and the engine is as it was")
	Even.keep(_stage)
	check(Even.on(), "and yes counts at once too")
	_stage.queue_free()
	await frames(2)
	check(not Even.on(), "it goes with the one who asked")


## [least, most] metres from picture to picture, as the renderer shows it.
func _pictures(node: Node3D, n: int) -> Array:
	var least := INF
	var most := 0.0
	await process_frame
	var last := node.get_global_transform_interpolated().origin
	for i in n:
		await process_frame
		var at := node.get_global_transform_interpolated().origin
		least = minf(least, at.distance_to(last))
		most = maxf(most, at.distance_to(last))
		last = at
	return [least, most]


## After a jump nobody is seen between the two places; a fast car, and one step that is only a little faster, is no jump.
func _jumps(body: Walker, camera: Camera3D) -> void:
	for what: String in ["a body put 9 m away", "a camera put 9 m away", "a camera that turns round", "a small jump that was told"]:
		await physics_frame
		var n: Node3D = body if "body" in what else camera
		var from := n.global_transform
		match what:
			"a body put 9 m away": n.position.z += 9.0
			"a camera put 9 m away": n.position.z += 9.0
			"a camera that turns round": n.rotation.y += 2.0
			"a small jump that was told":
				Even.jump(n)
				n.position.z += 0.5
		var between := 0
		for i in 5:
			await process_frame
			var at := n.get_global_transform_interpolated()
			if absf(at.origin.z - from.origin.z) > 0.01 and absf(at.origin.z - n.position.z) > 0.01 or at.basis.z.angle_to(from.basis.z) > 0.01 and at.basis.z.angle_to(n.basis.z) > 0.01:
				between += 1
		check(between == 0, "%s is never seen on the way (%d pictures)" % [what, between])
	body.v = 0.6
	await frames(3)
	body.v = 1.6
	await frames(3)
	var ways := await _pictures(body, 20)
	check(ways[0] > 0.1, "one who goes 350 km an hour glides as well: %.2f to %.2f m a picture" % ways)
