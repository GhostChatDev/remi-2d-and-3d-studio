extends TestKit
## The game opens and runs for a second. Rules of yours get tests of their own beside this one.


func run() -> void:
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(main)
	await frames(60)
	check(is_instance_valid(main) and main.is_inside_tree(), "the first scene opens and is still there after a second")
