extends TestKit
## The tool tools/even.gd tells of a scene who trembles on a fast screen and what to do next.


func run() -> void:
	var folder := ProjectSettings.globalize_path("user://")
	_write(folder + "even_walker.gd", "extends CharacterBody2D\nvar held := 0\nfunc _physics_process(_d):\n\tif Input.is_action_pressed(\"ui_right\"): position.x += 5.0; held += 1\n")
	_write(folder + "even_late.gd", "extends Node2D\nfunc _process(d):\n\tposition.x += 300.0 * d\n")
	for even: bool in [false, true]:
		_write(folder + "even_scene.gd", "extends Node2D\nfunc _ready():\n\t%s\n" % ("Even.keep(self)" if even else "pass"))
		var parts := ""
		for part: String in ["even_scene", "even_walker", "even_late"]:
			parts += "[ext_resource type=\"Script\" path=\"user://%s.gd\" id=\"%s\"]\n" % [part, part]
		_write(folder + "even_%s.tscn" % even, "[gd_scene format=3]\n" + parts + "[node name=\"Scene\" type=\"Node2D\"]\nscript = ExtResource(\"even_scene\")\n"
			+ "[node name=\"Hero\" type=\"CharacterBody2D\" parent=\".\"]\nscript = ExtResource(\"even_walker\")\n[node name=\"Late\" type=\"Node2D\" parent=\".\"]\nscript = ExtResource(\"even_late\")\n")
		var said := _tool(["scene=user://even_%s.tscn" % even, "nodes=Hero" + (",Late" if even else ""), "do=hold right for 60", "rates=60,144"])
		print(said)
		var lines := said.split("\n")
		var hero: Array = Array(lines).filter(func(l: String) -> bool: return l.begins_with("  Hero"))
		check(hero.size() == 2 and "goes 5.0 px a picture, trembles 0.00 px" in hero[0], "60 pictures a second: he goes 5 px in each")
		if even:
			check("goes 2.1 px a picture, trembles 0.0" in hero[1], "144: he glides")
			check("move it in _physics_process" in said.get_slice("next: ", 1) and "Late" in said, "who moves in _process is told to stop that")
		else:
			check("one sees that" in hero[1], "144: he trembles, and that is said")
			check("Even.keep(self)" in said.get_slice("next: ", 1), "and what to call")
	var none := _tool(["scene=user://even_true.tscn", "nodes=Heero", "rates=60"])
	check("There is no node Heero" in none and "next: " in none, "a wrong name is refused and helped")
	check("next: " in _tool(["scene=res://nothing.tscn"]), "a wrong scene too")


func _tool(more: Array) -> String:
	var said := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://kit/even/tools/even.gd", "--"] + more, said, true)
	return said[0]


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
