extends SceneTree
## Tells of a scene how evenly it goes on fast screens: plays it with 90, 120 and 144 pictures a second and measures every picture.
##   godot --headless -s kit/even/tools/even.gd -- scene=res://game/main.tscn nodes=Hero,Camera do="hold right for 90, press jump, wait 30"
## nodes: names, paths or class names, "Camera" is the one that looks; left out: the camera and who walks. do: actions of the project ("act_right" is found by "right") or keys;
## the numbers are steps of 1/60 s. More: before=60 steps to wait first, rates=60,144, even=no shows it as it would be without Even,
## warp=res://x.gd#method calls method(scene) of that script when the scene is there (put the hero somewhere).
## For each node: how far it goes on the screen from picture to picture and by how many px that trembles; for bones, how far a planted foot jumps.
## Under 1 px nobody sees it; what trembles with 60 pictures a second too is the game itself. Steps without Even at 144 pictures a second: nothing, nothing, 11 px, nothing, 11 px.

const RATES: String = "90,120,144"
const SEEN: float = 1.0                # px of trembling that one sees
const FOOT_MM: float = 6.0             # that one sees at a planted foot

var words: Dictionary = {"rates": RATES, "before": "60", "do": "wait 90", "nodes": "", "even": "yes"}
var stage: Node
var eyes: Eyes


## Looks at the nodes in every picture, after all have been put in their places.
class Eyes extends Node:
	var watched: Array[Dictionary] = []
	var steps: int = 0

	func _init() -> void:
		process_priority = 4000
		process_physics_priority = 4000
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _enter_tree() -> void:
		get_tree().physics_frame.connect(_before)

	## The engine goes from the place a node had when the step began to the one it has now.
	func _before() -> void:
		for w in watched:
			if is_instance_valid(w.node) and w.node is Node2D:
				w.was = w.node.global_position

	func add(node: Node) -> void:
		var feet: Array = []
		var bones := node.find_children("*", "Skeleton3D", true, false)
		if node is Node3D and not node is Camera3D and not bones.is_empty():
			var s: Skeleton3D = bones[0]
			for word: String in ["toe", "foot"]:
				for i in s.get_bone_count():
					if feet.size() < 2 and word in s.get_bone_name(i).to_lower() and not "end" in s.get_bone_name(i).to_lower():
						feet.append({"bones": s, "bone": i, "step": Vector3.INF, "slow": 0.0, "way": INF, "seen": Vector3.INF, "jumps": []})
		watched.append({"node": node, "was": null, "seen": Vector2.INF, "ways": [], "feet": feet, "far": 0.0})

	func _physics_process(_d: float) -> void:
		steps += 1
		for w in watched:
			if not is_instance_valid(w.node):
				continue
			for f: Dictionary in w.feet:
				var at: Vector3 = f.bones.global_transform * f.bones.get_bone_global_pose(f.bone).origin
				var way: float = at.distance_to(f.step) if f.step != Vector3.INF else INF
				f.slow = maxf(way, f.way)                             # of the last two steps
				f.way = way
				f.step = at

	func _process(delta: float) -> void:
		var part := delta * Engine.physics_ticks_per_second           # of a step in a picture
		for w in watched:
			if not is_instance_valid(w.node):
				continue
			_way(w)
			for f: Dictionary in w.feet:
				var at: Vector3 = f.bones.get_global_transform_interpolated() * f.bones.get_bone_global_pose(f.bone).origin
				if f.seen != Vector3.INF and f.slow < 0.03:           # planted; what it slides in the steps themselves is not our matter
					f.jumps.append(maxf(at.distance_to(f.seen) - f.slow * part, 0.0) * 1000.0)
				f.seen = at

	func _way(w: Dictionary) -> void:
		var n: Node = w.node
		if n is Camera3D:
			var old: Variant = w.was                                  # a place that stood in the middle of the last picture
			if old != null and not n.is_position_behind(old):
				w.ways.append(n.unproject_position(old) - n.get_viewport().get_visible_rect().size * 0.5)
			w.was = n.get_camera_transform() * Vector3(0, 0, -6)
			return
		var at := Vector2.INF
		if n is Camera2D:
			at = -n.get_viewport().canvas_transform.origin
		elif n is Node2D:
			var place: Vector2 = n.global_position
			if w.was != null and n.is_physics_interpolated_and_enabled():
				place = (w.was as Vector2).lerp(place, Engine.get_physics_interpolation_fraction())
			at = n.get_canvas_transform() * place
		elif n is Node3D:
			var camera: Camera3D = n.get_viewport().get_camera_3d()
			var middle: Vector3 = n.get_global_transform_interpolated().origin
			if camera != null and not camera.is_position_behind(middle):
				at = camera.unproject_position(middle)
		if w.seen != Vector2.INF and at != Vector2.INF:
			w.ways.append(at - w.seen)
		w.seen = at


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		words[word.get_slice("=", 0)] = word.substr(word.find("=") + 1)
	if words.has("one"):
		_one.call_deferred()
	else:
		_all.call_deferred()


# --- all rates, each in a program of its own ------------------------------------------------------------------------------------------

func _all() -> void:
	if not words.has("scene") or not ResourceLoader.exists(words.scene):
		_end("There is no scene %s.\nnext: say scene=res://path/of/your.tscn" % words.get("scene", "named"), 2)
		return
	var bad: Array[String] = []            # what trembles
	var asleep := false                    # and nobody has called Even.keep
	var moved := false
	for rate: String in words.rates.split(","):
		var told := _run(rate)
		if told.is_empty():
			return
		print("%s pictures a second%s" % [rate, "" if told.on or rate.to_int() <= 66 else ", and nobody has asked for the way between two steps"])
		asleep = asleep or not told.on and rate.to_int() > 66
		for n: Dictionary in told.nodes:
			print("  ", _line(n))
			moved = moved or n.way >= 0.02
			if rate.to_int() > 66 and (n.tremble > SEEN or n.foot > FOOT_MM):
				bad.append(n.name)
	_end(_next(bad, asleep, moved), 0)


## What one program has seen; {}: it is said already why there is nothing.
func _run(rate: String) -> Dictionary:
	var arguments: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", rate, "-s", get_script().resource_path, "--", "one=yes"]
	arguments.append_array(OS.get_cmdline_user_args())
	var said := []
	OS.execute(OS.get_executable_path(), arguments, said, true)
	for line in (said[0] as String).split("\n"):
		if line.begins_with("EVEN "):
			var told: Dictionary = JSON.parse_string(line.trim_prefix("EVEN "))
			if told.has("no"):
				_end(told.no, 2)
				return {}
			return told
	_end((said[0] as String).right(1500) + "\nnext: the scene did not run to its end with %s pictures a second; mend what it says above" % rate, 1)
	return {}


func _line(n: Dictionary) -> String:
	var out := "%-22s " % n.name
	if n.pictures < 10:
		return out + "was not seen"
	if n.way < 0.02 and n.tremble < 0.02:
		out += "stands still on the screen"
	else:
		out += "goes %.1f px a picture, trembles %.2f px%s" % [n.way, n.tremble, "" if n.tremble <= SEEN else "   <- one sees that"]
	if n.stood > 5:
		out += "; its planted foot jumps %.1f mm%s" % [n.foot, "" if n.foot <= FOOT_MM else "   <- one sees that"]
	return out


func _next(bad: Array[String], asleep: bool, moved: bool) -> String:
	if not moved:
		return "next: nothing moved on the screen. Say what to do: do=\"hold right for 90\""
	if bad.is_empty():
		return "next: nothing, it goes evenly. Look at it once on a fast screen"
	if words.even != "yes":
		return "next: this is without Even. Run it again without even=no and compare"
	if asleep:
		return "next: call Even.keep(self) in _ready of the scene, then run this again. A game of pixels may stay as it is"
	return "next: whoever trembles moves in _process or is drawn in places of the world: move it in _physics_process, or do as RigTrail does with Even.part()"


func _end(what: String, code: int) -> void:
	print(what)
	quit(code)


# --- one rate -------------------------------------------------------------------------------------------------------------------------

func _one() -> void:
	stage = (load(words.scene) as PackedScene).instantiate()
	root.add_child(stage)
	if words.even != "yes":
		Even.keep(stage, false)
	await _wait(5)
	if words.has("warp"):
		await load(words.warp.get_slice("#", 0)).new().call(words.warp.get_slice("#", 1), stage)
	await _wait(int(words.before))
	eyes = Eyes.new()
	for id: String in words.nodes.split(",", false) if words.nodes != "" else [""]:
		var found := _find(id)
		if found.is_empty():
			print("EVEN ", JSON.stringify({"no": "There is no node %s. These are there: %s\nnext: say nodes= with one of them" % [id, ", ".join(_names())]}))
			quit()
			return
		for n in found:
			eyes.add(n)
	root.add_child(eyes)
	for part: String in words["do"].split(",", false):
		await _do(part.strip_edges())
	var told := {"on": physics_interpolation, "nodes": []}
	for w in eyes.watched:
		told.nodes.append(_sum(w, roundi(1.0 / root.get_process_delta_time() / 24.0)))
	print("EVEN ", JSON.stringify(told))
	quit()


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


## "hold right+jump for 20", "press jump", "wait 30"
func _do(part: String) -> void:
	var w := part.split(" ", false)
	if w.size() < 2:
		return
	if w[0] == "wait":
		await _wait(w[1].to_int())
		return
	for key in w[1].split("+"):
		_press(key, true)
	await _wait(w[3].to_int() if w.size() > 3 else 3)
	for key in w[1].split("+"):
		_press(key, false)


func _press(id: String, down: bool) -> void:
	for action: String in [id, "act_" + id, "ui_" + id]:
		if InputMap.has_action(action):
			if down:
				Input.action_press(action)
			else:
				Input.action_release(action)
			return
	var key := InputEventKey.new()
	key.keycode = OS.find_keycode_from_string(id)
	key.physical_keycode = key.keycode
	key.pressed = down
	Input.parse_input_event(key)


func _find(id: String) -> Array[Node]:
	var out: Array[Node] = []
	var all := stage.find_children("*", "", true, false)
	all.push_front(stage)
	for n in all:
		var script: Script = n.get_script()
		var is_it := n.name == id or script != null and script.get_global_name() == id or n.is_class(id) if id != "" else false
		if id == "":
			is_it = (n is Camera2D or n is Camera3D) and n.is_current() or n is CharacterBody2D or n is CharacterBody3D
		if is_it and (n is Node2D or n is Node3D) and out.size() < 4:
			out.append(n)
	if out.is_empty() and id == "Camera":
		out.append(stage.get_viewport().get_camera_3d() if stage.get_viewport().get_camera_3d() != null else _camera_2d())
	if out.is_empty() and id != "" and stage.has_node(id):
		out.append(stage.get_node(id))
	return out


func _camera_2d() -> Node:
	for n in stage.find_children("*", "Camera2D", true, false):
		if n.is_current():
			return n
	return stage


func _names() -> Array[String]:
	var out: Array[String] = []
	for n in stage.find_children("*", "", true, false):
		var script: Script = n.get_script()
		var id: String = script.get_global_name() if script != null else ""
		if (n is Node2D or n is Node3D) and id != "" and not id in out and out.size() < 20:
			out.append(id)
	return out


## Trembling: how far the way of a picture is from the middle way of the pictures `around` it, five steps in all. The one worst of twenty counts, so that a cut does not.
func _sum(w: Dictionary, around: int) -> Dictionary:
	var ways: Array = w.ways
	var off: Array[float] = []
	var far := 0.0
	for i in ways.size():
		far += (ways[i] as Vector2).length()
		if i < around or i >= ways.size() - around:
			continue
		var middle := Vector2.ZERO
		for k in range(-around, around + 1):
			middle += ways[i + k] / (2.0 * around + 1.0)
		off.append((ways[i] as Vector2).distance_to(middle))
	off.sort()
	var jumps: Array = []
	for f: Dictionary in w.feet:
		jumps.append_array(f.jumps)
	jumps.sort()
	var gone := not is_instance_valid(w.node)
	return {"name": "gone" if gone else _called(w.node), "pictures": ways.size(), "way": far / maxi(ways.size(), 1), "tremble": off[int(off.size() * 0.95)] if not off.is_empty() else 0.0,
		"stood": jumps.size(), "foot": jumps[int(jumps.size() * 0.95)] if not jumps.is_empty() else 0.0}


func _called(n: Node) -> String:
	var script: Script = n.get_script()
	var id: String = script.get_global_name() if script != null else ""
	return id if n.name.begins_with("@") and id != "" else String(n.name).trim_prefix("@").get_slice("@", 0)
