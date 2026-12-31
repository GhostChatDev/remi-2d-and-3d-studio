extends SceneTree
## A house from a plan, in a game that has this kit:
##   godot --headless -s kit/home/tools/house.gd -- plan=my_plan.txt                    reads the signs (HomPlan says which), tells what is wrong with them
##   ... out=homes/mill       writes homes/mill.txt (the signs, to be mended by hand) and homes/mill.tscn (put it into any scene); homes/house if not said
## In a scene the house is built when it is loaded, by home.gd beside this folder. Paths: res://, whole, or from where the command runs.


func _initialize() -> void:
	var words := {}
	for word in OS.get_cmdline_user_args():
		words[word.get_slice("=", 0)] = word.substr(word.find("=") + 1)
	var said := ""
	if words.has("plan"):
		said = FileAccess.get_file_as_string(_path(words.plan))
		if said == "":
			return _no("%s is empty or not there" % words.plan)
	else:
		return _no("say plan=<text file>")
	var out: String = words.get("out", "homes/house")
	var plan := HomPlan.read(said)
	if plan.name == "House":
		plan.name = out.get_file().capitalize()
	print(plan.text())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out).get_base_dir())
	FileAccess.open("res://%s.txt" % out, FileAccess.WRITE).store_string(plan.text())
	var wrong := plan.problems()
	for line in wrong:
		print("  mend this: " + line)
	FileAccess.open("res://%s.tscn" % out, FileAccess.WRITE).store_string("[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"res://kit/home/home.gd\" id=\"1\"]\n\n[node name=\"%s\" type=\"Node3D\"]\nscript = ExtResource(\"1\")\nplan = \"res://%s.txt\"\n" % [plan.name.validate_node_name(), out])
	print("HOUSE: %d rooms, %d doors, %.1f x %.1f m: %s.txt and %s.tscn%s" % [plan.rooms(), plan.doors().size(), (plan.size.x - 1) * plan.cell, (plan.size.y - 1) * plan.cell, out, out, "" if wrong.is_empty() else ". Mend the signs in the text and run it again with plan="])
	quit(0 if wrong.is_empty() else 1)


func _path(p: String) -> String:
	return p if p.is_absolute_path() or p.begins_with("res://") else DirAccess.open(".").get_current_dir().path_join(p) if FileAccess.file_exists(DirAccess.open(".").get_current_dir().path_join(p)) else "res://" + p


func _no(why: String) -> void:
	print("HOUSE: " + why)
	quit(1)
