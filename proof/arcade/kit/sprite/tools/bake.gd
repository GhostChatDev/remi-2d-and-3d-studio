extends SceneTree
## Bakes sprite sheets from job files. From proof/arcade:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s kit/sprite/tools/bake.gd -- path/to/hero.json [more.json]
## A job: {"body": "RigBody3", "look": "id or a dictionary", "looks": "RigLooks", "output": "res://games/x/art/hero",
##         "height_px": 64, "palette": "own", "clips": {"idle": {"loop": 6}, "jab_l": {"startup": 2, "active": 1, "recovery": 2}}}
## and everything of SprBake.DEFAULTS. "body" is a class name or a res:// path of a script with build(look) and
## snap(clip, phase, t) or pose(clip, phase, t). A look that is a name is found in `looks`.ALL.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	var jobs := OS.get_cmdline_user_args()
	if jobs.is_empty():
		printerr("give one or more job files after --")
		bad = 1
	for path in jobs:
		var error: String = await _bake(path)
		if error != "":
			printerr("%s: %s" % [path, error])
			bad = 1
	quit(bad)


func _bake(path: String) -> String:
	var job: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not job is Dictionary:
		return "cannot be read as JSON"
	for need: String in ["body", "output", "clips"]:
		if not job.has(need):
			return "has no \"%s\"" % need
	if ProjectSettings.globalize_path(job.output + ".json") == ProjectSettings.globalize_path(path):
		return "the output would write over the job file; name the job hero_job.json"
	var script := find_class(job.body)
	if script == null:
		return "there is no script %s in this project" % job.body
	var look: Variant = job.get("look", {})
	if look is String:
		var looks := find_class(job.get("looks", "RigLooks"))
		var all: Variant = looks.get("ALL") if looks != null else null
		if not all is Dictionary or not all.has(look):
			return "there is no look '%s'" % look
		look = all[look]
	var body: Node3D = script.call("build", look)
	var start := Time.get_ticks_msec()
	var made: Dictionary = await SprBake.sheet(self, body, Callable(body, "snap" if body.has_method("snap") else "pose"), job)
	var error := SprBake.save(made, job.output)
	if error != OK:
		return "cannot write %s: %s" % [job.output, error_string(error)]
	var frames := 0
	for clip: Dictionary in made.json.clips.values():
		for phase: Array in clip.values():
			frames += phase.size()
	print("%s: %d frames, sheet %s, %d paints, %.1f s" % [job.output, frames, made.image.get_size(), made.paints, (Time.get_ticks_msec() - start) / 1000.0])
	return ""


## A script by its class name (from the project's own list) or by its path; null if it is not there.
static func find_class(name: String) -> GDScript:
	if name.begins_with("res://"):
		return load(name) if ResourceLoader.exists(name) else null
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == name:
			return load(c.path)
	return null
