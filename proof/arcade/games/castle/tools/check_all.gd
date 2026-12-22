extends SceneTree
## Loads every script of the castle, so a word that does not fit shows at once.

func _initialize() -> void:
	for dir: String in ["scripts", "tools"]:
		for f in DirAccess.get_files_at("res://games/castle/" + dir):
			if f.ends_with(".gd") and not (load("res://games/castle/%s/%s" % [dir, f]) as GDScript).can_instantiate():
				print("BAD ", f)
	quit()
