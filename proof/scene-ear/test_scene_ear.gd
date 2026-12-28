extends SceneTree
## Run with a temporary XDG_DATA_HOME so this test cannot overwrite anyone's scenes.

const Ear := preload("res://scene_ear.gd")
var passed := 0
var failed := 0


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)


func _initialize() -> void:
	var test_dir := "user://scene_ear_test_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(test_dir)
	for dimension in ["2d", "3d"]:
		test_dimension(dimension, test_dir)
	for file_name in DirAccess.get_files_at(test_dir):
		DirAccess.remove_absolute(test_dir.path_join(file_name))
	DirAccess.remove_absolute(test_dir)
	print("RESULT: %s (%d passed, %d failed)" % ["PASS" if failed == 0 else "FAIL", passed, failed])
	quit(1 if failed else 0)


func test_dimension(dimension: String, test_dir: String) -> void:
	var ear := Ear.new()
	ear.save_dir = test_dir
	check(ear.fresh(dimension), dimension + " creates a room")
	check(not ear.move_by(Vector2(2, 3)), dimension + " cannot move before choosing")
	check(ear.choose(), dimension + " chooses the object")
	check(not ear.move_by(Vector2(INF, 1)), dimension + " rejects non-finite movement")
	check(ear.move_by(Vector2(2, 3)), dimension + " moves the object")
	var error: Error = ear.save_scene()
	check(error == OK, dimension + " saves a packed scene")
	check(ear.move_by(Vector2(7, 8)), dimension + " can be changed after saving")
	ear._clear()
	ear = Ear.new()
	ear.save_dir = test_dir
	check(ear.open_scene(dimension) == OK, dimension + " opens the saved scene in a new instance")
	var object := ear.scene.get_node("Object")
	if dimension == "2d":
		check(object.position == Vector2(2, 3), "2d reload restores saved position")
	else:
		check(object.position == Vector3(2, 0, 3), "3d reload restores saved position")
	check(not ear.selected, dimension + " clears the selection on open")
	check(ear.open_scene("unknown") == ERR_INVALID_PARAMETER, dimension + " rejects an unknown kind")
	check(is_instance_valid(ear.scene), dimension + " keeps the room after a failed open")
	ear._clear()
