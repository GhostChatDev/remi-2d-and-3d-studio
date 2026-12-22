extends TestKit
## Numbers that stand in more than one place are the same in all of them: in the kits and in the handbook.


func run() -> void:
	_freeze()


static func chapter(file: String) -> String:
	return FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../../" + file).simplify_path())


## The numbers of a row of a table in a chapter, by the first words of the row.
static func row(text: String, starts: String) -> Array[int]:
	var out: Array[int] = []
	for line in text.split("\n"):
		if line.begins_with("| " + starts):
			for cell in line.split("|").slice(2):
				if cell.strip_edges().is_valid_int():
					out.append(int(cell))
	return out


## One freeze table: ActWeight. The fighting kit must not need the action kit, so it has its copy of the duel row.
func _freeze() -> void:
	check(Array(FightRules.arena_3d().pause_steps) == ActWeight.DUEL, "the duel row is the hit pause of the fighting kit: %s" % [ActWeight.DUEL])
	var text := chapter("36-2D-ACTION-KIT.md")
	for name_: String in ["Crowds", "Duels", "Shots"]:
		var code: Array[int] = {"Crowds": ActWeight.CROWD, "Duels": ActWeight.DUEL, "Shots": ActWeight.SHOT}[name_]
		check(row(text, name_) == code.slice(1), "chapter 36 says the same for %s: %s" % [name_.to_lower(), row(text, name_)])
	check("36 §3" in chapter("04-FEEL-AND-MOTION.md"), "chapter 04 points to the table")
