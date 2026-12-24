extends SceneTree
## Walk through the living street yourself:  godot --rendering-driver opengl3 --resolution 1280x720 -s life/play.gd -- day     (or night, pier)
## SETTING=light|middle|high chooses, else the machine is guessed and watched. F1 shows how it runs.


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var a := OS.get_cmdline_user_args()
	var game: Node = (load("res://life/street/game.gd") as Script).new()
	game.scene = a[0] if a.size() > 0 else "day"
	root.add_child(game)
