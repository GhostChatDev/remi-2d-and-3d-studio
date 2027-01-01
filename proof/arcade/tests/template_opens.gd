extends SceneTree
## Run inside a game made from a template (templates_checks.gd): the first page opens, PLAY leads on, and the game runs.


func _initialize() -> void:
	_open()


func _open() -> void:
	var scene: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 10:
		await physics_frame
	if (scene.get_script() as Script).resource_path == "res://launcher.gd":
		scene.call("start")
		for i in 90:
			await physics_frame
		if current_scene == null or current_scene.scene_file_path == "res://main.tscn":
			print("FAIL: PLAY leads nowhere")
	for i in 30:
		await physics_frame
	print("OPENED")
	quit()
