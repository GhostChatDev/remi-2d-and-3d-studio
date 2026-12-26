extends SceneTree
# bodies=a,b  clip@phase@t,...  -> one row for each body, k times as big
func _init() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=",0)] = a.get_slice("=",1)
	var bodies: PackedStringArray = o.bodies.split(","); var shots: PackedStringArray = o.get("shots", "idle:4,run:4,run:14,sword_1:3,dash:6,hurt:4").split(",")
	var k := int(o.get("k", "4")); var w := int(o.get("w", "110")); var h := int(o.get("h", "112"))
	var out := Image.create_empty(w * shots.size() * k, h * bodies.size() * k, false, Image.FORMAT_RGBA8); out.fill(Color(o.get("bg", "8f8580")))
	for y in bodies.size():
		var body := DrwBody.open(bodies[y] if bodies[y].contains("/") else "res://anime/%s.gd" % bodies[y])
		for p in body.problems(): print("PROBLEM ", p)
		for x in shots.size():
			var clip := shots[x].get_slice(":",0); var move := DrwMove.make(body.moves()[clip], body.poses(), body.moves())
			var take := DrwTake.of(body, move, true)
			var img := body.paint(take.stances[int(shots[x].get_slice(":",1))], Vector2i(w, h), Vector2(w * 0.5, h - 12), "all").image()
			img.convert(Image.FORMAT_RGBA8); img.resize(w * k, h * k, Image.INTERPOLATE_NEAREST)
			out.blend_rect(img, Rect2i(0, 0, w * k, h * k), Vector2i(x * w * k, y * h * k))
	out.save_png(o.out); quit()
