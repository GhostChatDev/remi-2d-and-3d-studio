extends SceneTree
## Works out which doors of the House lead to which, with which skills, and writes data/ways.txt. Needed again after every
## change of house.txt or of the jumps of the hero (test_castle_ways.gd says so). From proof/arcade:
##   godot --headless -s games/castle/tools/make_ways.gd


func _initialize() -> void:
	var out: Array[String] = []
	for r: CasRooms.Room in CasRooms.load_file(CasHouse.FILE).values():
		out.append_array(CasRoute.measure(r))
	FileAccess.open(CasRoute.FILE, FileAccess.WRITE).store_string("\n".join(out) + "\n")
	print("%d ways" % out.size())
	quit()
