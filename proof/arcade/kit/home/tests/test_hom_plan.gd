extends TestKit
## Signs become plans: rooms, doors, and what is wrong with them.


func run() -> void:
	for file in ["cottage", "farm"]:
		var plan := HomPlan.read(FileAccess.get_file_as_string("res://kit/home/plans/%s.txt" % file))
		check(plan.problems().is_empty(), "%s: a house without a fault %s" % [file, plan.problems()])
		check(plan.rooms() == {"cottage": 2, "farm": 3}[file], "%s: %d rooms" % [file, plan.rooms()])
		check(HomPlan.read(plan.text()).rows == plan.rows, "%s: written and read again it is the same" % file)
		var covered := {}
		for r in plan.wings():
			for p in plan.inside():
				if r.has_point(p):
					covered[p] = true
		check(covered.size() == plan.inside().size(), "%s: the roof covers every room" % file)
	_faults()


func _says(rows: String, word: String, what: String) -> void:
	var said := " / ".join(HomPlan.read(rows).problems())
	check(word in said, "%s: %s" % [what, said])


func _faults() -> void:
	_says("#####\n#   \n##D##", "gap", "a house with an open side")
	_says("#####\n#   #\n#####", "no door", "a room without a door")
	_says("#######\n#  #  #\n#D#####", "no door", "one of two rooms without a door")
	_says("cell 0.5\n#####\n#   #\n##D##", "wide", "a door for cats")
	_says("roof straw\n#####\n#   #\n##D##", "straw", "a roof that is not known")
	_says("#####\n# ? #\n##D##", "?", "a sign that means nothing")
	_says("D####\n#   #\n##D##", "corner", "a door in a corner")
