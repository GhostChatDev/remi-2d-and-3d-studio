extends TestKit
## The hall as it is shipped: painted from hall.gd as it stands now, small, quick to open, and cheap in every step.

const HALL: String = "res://games/held_moon/art/hall"
const PLACE: GDScript = preload("res://games/held_moon/hall.gd")
const WHOLE: GDScript = preload("res://games/held_moon/place.gd")          # the hall and the lake: this one is played

var _art: Dictionary = {}              # layer -> its picture


func run() -> void:
	_files()
	await _speed()
	_way()
	_fight()


func _files() -> void:
	_shipped("hall", PLACE.place())
	_shipped("place", WHOLE.place())


func _shipped(called: String, place: Dictionary) -> void:
	var made := StgBake.bake(place)
	check(made.problems.is_empty(), "the %s is written without a fault: %s" % [called, made.problems])
	var again := StgBake.save(made, "user://hm_test/" + called)
	var bytes := 0
	var other: Array[String] = []
	for file in again:
		var shipped := HALL.get_base_dir() + "/" + file.get_file()
		var now := FileAccess.get_file_as_bytes(shipped)
		bytes += now.size()
		if file.ends_with(".json") and FileAccess.get_file_as_string(shipped) != FileAccess.get_file_as_string(file) \
				or file.ends_with(".png") and Image.load_from_file(ProjectSettings.globalize_path(shipped)).get_data() != Image.load_from_file(ProjectSettings.globalize_path(file)).get_data():
			other.append(file.get_file())
	check(other.is_empty() and again.size() == 9, "what is shipped is what %s.gd says (else bake it again): %s" % [called, other])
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


## Wherever the picture stands in a fight: every hour in the floor can be read, and no pier and no stone covers the moon, however far it swings.
func _fight() -> void:
	var room := StgRoom.open(HALL)
	var fight: Vector2i = PLACE.FIGHT
	var least := 480
	var hidden := 0
	for camera in range(fight.x, fight.y - 479, 8):
		room.at_camera(Rect2(camera, 0, 480, 270))
		for x in 480:
			for y in range(245, 262):
				if _covers(room, "near", x, y):
					least = mini(least, y)
		for swing: float in [-1.0, -0.6, 0.0, 0.6, 1.0]:
			room.light.swing = swing
			var moon := room.light.on_layer(0.9) - Vector2(roundi(camera * 0.9), 0)
			for i in 72:
				var p := moon + Vector2.from_angle(i * TAU / 72) * 64.0
				if p.x >= 0 and p.x < 480 and p.y >= 0 and p.y < 200:
					hidden += 1 if _covers(room, "way", int(p.x), int(p.y)) or _covers(room, "near", int(p.x), int(p.y)) else 0
	check(least == 480, "no near stone lies on the hours of the floor (the highest: y %d)" % least)
	check(hidden == 0, "the edge of the moon is free at every swing: %d places hidden" % hidden)
	room.free()


func _covers(room: StgRoom, name_: String, x: int, y: int) -> bool:
	for l in room.layers:
		if l.name == name_:
			var im: Image = _art.get_or_add(name_, l.texture.get_image())
			return im.get_pixel(clampi(x + l.shift.x, 0, im.get_width() - 1), y).r8 != StgInk.EMPTY
	return false
