extends TestKit
## Baking: a sheet that SprSheet opens, with a picture for every step that needs one, the places of hand and blade in it, and a second picture
## for what lies before live cloth.


func run() -> void:
	var body := DrwBody.open("res://kit/draw/bodies/drw_winder.gd")
	var start := Time.get_ticks_msec()
	var made := DrwBake.bake(body, {"clips": ["idle", "cut"]})
	var file := "user://draw_test"
	check(SprBake.save(made, file) == OK, "saved")
	print("baked in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	var art := SprSheet.open(file)
	check(art.problems.is_empty() and art.has("idle", "loop") and art.has("cut", "startup") and art.has("cut", "active") and art.has("cut", "recovery"), "it opens with its clips and phases %s" % [art.problems])
	check(art.count("idle", "loop") == 12 and art.steps.cut == {"startup": 8.0, "active": 4.0, "recovery": 20.0}, "as many pictures and steps as the move says")
	_equal(art)
	_times(body, art)
	_points(art, made.image)
	var ramp := {}
	for colours: PackedInt32Array in body.ramps.values():
		for c in colours:
			ramp[Color8(c & 255, c >> 8 & 255, c >> 16 & 255).to_html(false)] = true
	check(art.palette.size() < 40 and Array(art.palette).filter(func(c: Color) -> bool: return not ramp.has(c.to_html(false))).size() <= 2, "only the colours of its ramps, the outline and the eye")
	_live(body)
	made = DrwBake.bake(DrwBody.open("res://kit/draw/bodies/drw_porter.gd"), {"clips": ["burst"]})
	check(made.cut_off.is_empty(), "a body that flies apart still fits on its paper %s" % [made.cut_off])
	var one := DrwBake.open("res://kit/draw/bodies/drw_winder.gd", {"clips": ["cut"]})
	start = Time.get_ticks_msec()
	check(one.problems.is_empty() and DrwBake.open("res://kit/draw/bodies/drw_winder.gd", {"clips": ["cut"]}) == one and Time.get_ticks_msec() - start < 100, "baked at the first start, only opened later")
	var other := DrwBody.open("res://kit/draw/bodies/drw_winder.gd")
	var name := DrwBake.key(other, {})
	other.data = other.data.duplicate(true)
	other.data.bones.thigh = 30.0
	check(DrwBake.key(other, {}) != name and DrwBake.key(DrwBody.open("res://kit/draw/bodies/drw_winder.gd"), {}) == name, "another body is baked anew, even in an exported game that has no source text")


## Outside of a hold two neighbours are never the same picture, or a step is wasted.
func _equal(art: SprSheet) -> void:
	var same := 0
	for clip: String in art.clips:
		for phase: String in art.clips[clip]:
			var frames: Array = art.clips[clip][phase]
			for i in range(1, frames.size()):
				same += int(frames[i] == frames[i - 1])
	check(same == 0, "no picture twice in a row")


## In every step of the rules the picture is shown that was made for it, or the one of the held steps before it.
func _times(body: DrwBody, art: SprSheet) -> void:
	var take := DrwTake.of(body, DrwMoves.move("cut"))
	var spans := take.spans()
	var wrong: Array[int] = []
	for step in take.move.length:
		var at := take.move.place(step)
		var shown := art.which(at[0], at[0], 0.0, 1)
		shown = art.which("cut", at[0], at[1], art.count("cut", at[0]))
		var mine := Array(take.shown).filter(func(i: int) -> bool: return i >= spans[at[0]][0] and i <= step)
		if shown != mine.size() - 1:
			wrong.append(step)
	check(wrong.is_empty(), "every step of the cut shows its own picture %s" % [wrong])


## The tip of the blade lies on something painted, the feet are where they stand.
func _points(art: SprSheet, image: Image) -> void:
	var p := art.points("cut", "active", 0.0)
	check(p.has_all(["neck", "hip", "head", "foot_l", "foot_r", "base", "hand", "tip"]), "all places are named: %s" % [p.keys()])
	check(p.tip.x > p.base.x + 40.0 and p.base.distance_to(p.hand) < 6.0 and p.head.y < p.neck.y and p.neck.y < p.hip.y and absf(p.foot_r.y) < 0.6, "and lie where they should: %s" % p)
	var frame := art.numbers("cut", "active", 0.0)
	var at: Vector2 = p.tip + Vector2(frame[4] + frame[0] - 2, frame[5] + frame[1])
	check(image.get_pixelv(Vector2i(at.floor())).a == 1.0, "the tip is painted there")
	check(SprSheet.open("res://kit/sprite/tests/runner").points("idle", "loop", 0.0).is_empty(), "an older sheet knows no places")
	var way := art.blade("cut", 0.0)
	check(way[0].distance_to(p.tip) < 1.0 and way[1].distance_to(p.hand) < 1.0, "the way of the blade goes through the contact")


func _live(body: DrwBody) -> void:
	var made := DrwBake.bake(body, {"clips": ["cut"], "live": true})
	SprBake.save(made, "user://draw_test_live")
	var art := SprSheet.open("user://draw_test_live")
	var under := Sprite2D.new()
	var front := Sprite2D.new()
	art.show_on(under, "cut", "active", 0.0, true)
	check(art.show_over(front, "cut", "active", 0.0, true) and front.visible and front.region_rect != under.region_rect and front.flip_h, "a second picture for what lies before live cloth")
	# Laid over the body the second picture changes nothing but its own outline.
	art.show_on(under, "cut", "active", 0.0)
	art.show_over(front, "cut", "active", 0.0)
	var changed := 0
	var there := 0
	for y in int(front.region_rect.size.y):
		for x in int(front.region_rect.size.x):
			var c: Color = made.image.get_pixel(int(front.region_rect.position.x) + x, int(front.region_rect.position.y) + y)
			if c.a > 0.0 and c != Color(body.data.get("line", "#170b20")):
				there += 1
				var q := Vector2(x, y) + front.offset - under.offset + under.region_rect.position
				changed += int(made.image.get_pixelv(Vector2i(q)) != c)
	check(there > 200 and changed < there * 0.02, "and it lies exactly on it: %d of %d pixels differ" % [changed, there])
	check(not SprSheet.open("res://kit/sprite/tests/runner").show_over(front, "idle", "loop", 0.0) and not front.visible, "an older sheet has none: the sprite hides")
	check(made.json.points.cut.active[0].has("tail") and made.json.points.cut.active[0].has("coat_n"), "it says where the cloth hangs")
	under.free()
	front.free()
