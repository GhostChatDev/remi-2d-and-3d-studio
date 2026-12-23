extends TestKit
## The hall as it is shipped: painted from hall.gd as it stands now, small, quick to open, and cheap in every step.

const HALL: String = "res://games/held_moon/art/hall"
const PLACE: GDScript = preload("res://games/held_moon/hall.gd")


func run() -> void:
	_files()
	await _speed()
	_way()


func _files() -> void:
	var made := StgBake.bake(PLACE.place())
	check(made.problems.is_empty(), "the hall is written without a fault: %s" % [made.problems])
	var again := StgBake.save(made, "user://hm_test/hall")
	var bytes := 0
	var other: Array[String] = []
	for file in again:
		var shipped := HALL.get_base_dir() + "/" + file.get_file()
		var now := FileAccess.get_file_as_bytes(shipped)
		bytes += now.size()
		if file.ends_with(".json") and FileAccess.get_file_as_string(shipped) != FileAccess.get_file_as_string(file) \
				or file.ends_with(".png") and Image.load_from_file(ProjectSettings.globalize_path(shipped)).get_data() != Image.load_from_file(ProjectSettings.globalize_path(file)).get_data():
			other.append(file.get_file())
	check(other.is_empty() and again.size() == 9, "what is shipped is what hall.gd says (else bake it again): %s" % [other])
	check(bytes < 1_500_000, "all of it is %d KB" % (bytes / 1024))


func _speed() -> void:
	var start := Time.get_ticks_usec()
	var room := StgRoom.open(HALL)
	root.add_child(room)
	var ms := (Time.get_ticks_usec() - start) / 1000.0
	check(room.problems.is_empty() and ms < 500.0, "it opens in %.0f ms" % ms)
	var full := await _steps(room)
	room.queue_free()
	await frames(2)
	var bare := await _steps(null)
	check(full - bare < 2.0, "a step with the moon swinging, a pan and blows, drawing told too, takes %.2f ms" % (full - bare))


## The middle time of a whole step of the engine, which runs here as fast as it can.
func _steps(room: StgRoom) -> float:
	var took: Array[float] = []
	if room != null:
		room.light.push(1.0)
	for i in 240:
		if room != null:
			room.at_camera(Rect2(400 + i * 4, 0, 480, 270))
			if i % 30 == 0:
				room.answer(Vector2(600 + i * 4, 200), 2.0)
		var start := Time.get_ticks_usec()
		await physics_frame
		took.append((Time.get_ticks_usec() - start) / 1000.0)
	took.sort()
	return took[120]


## Where the game stands on it.
func _way() -> void:
	var words: Array = range(1, 13).map(func(n: int) -> int: return "".join(PLACE.hour(n)).count("X"))
	check(words.min() > 10 and PLACE.hour(12).size() == 12, "twelve hours to light")
	check(PLACE.hour_at(23) == Vector2i(938, 253) and PLACE.KEYHOLE.y == PLACE.FLOOR, "their places in the way")
