extends TestKit
## A coat tail and a cape: they hang on hip or neck, keep their order and width, open when he runs, show their lining, and settle.


func run() -> void:
	FxWind.still()
	for kind: String in FxCloth.KINDS:
		for side: int in [1, -1]:
			_hangs(kind, side)
	await _worn()


func _hangs(kind: String, side: int) -> void:
	var c := FxCloth.make({"kind": kind}, 1.0)
	var word := "%s %s" % [kind, "right" if side == 1 else "left"]
	var root_ := Vector2(500, 150)
	var ground := 185.0
	check(c.threads.size() >= 4 and c.threads.size() <= 6, "%s: 3 to 5 bands" % word)
	var wrong := 0
	var deep := -INF
	var wide := 0.0
	var open := 0.0
	for i in 200:
		if i < 40:
			root_.x += 4.0 * side
		if i == 60:
			c.kick(Vector2(4 * side, -3))
		c.step(root_, side, ground)
		for t in range(1, c.threads.size()):
			var a := c.threads[t - 1].p
			var b := c.threads[t].p
			for k in range(1, a.size()):
				deep = maxf(deep, maxf(a[k].y, b[k].y))
				wide = maxf(wide, a[k].distance_to(b[k]))
				wrong += int(ground - a[k].y > 3.0 and (b[k] - a[k]).dot((a[k] - a[k - 1]).orthogonal() * side) < 0.0)
		if i == 39:
			open = _hem(c)
			var behind := (root_.x - c.threads[0].p[-1].x) * side
			check(behind > 0.55 * float(c.data.long) * 0.8, "%s: at full run its end is %.0f px behind him" % [word, behind])
			check(c.threads[0].p[-1].y < c.threads[-1].p[-1].y - 3.0, "%s: the back flies higher, so the lining is seen" % word)
	check(deep < ground, "%s: never in the ground" % word)
	check(wide <= float(c.data.hem) / (c.threads.size() - 1) + 0.1 and wrong == 0, "%s: never torn, never upside down (%d)" % [word, wrong])
	check(open > float(c.data.hem) * 0.55, "%s: open at speed: %.0f px" % [word, open])
	var end := c.threads[0].p[-1]
	for i in 60:
		c.step(root_, side, ground)
	check(end.distance_to(c.threads[0].p[-1]) < 3.0, "%s: and then it hangs still" % word)
	c.free()


func _hem(c: FxCloth) -> float:
	return c.threads[0].p[-1].distance_to(c.threads[-1].p[-1])


func _worn() -> void:
	var stage := FxStage.new()
	stage.style = FxStyle.from({"loose": [{"kind": "coat", "lining": ["000000", "ff0000", "00ff00"]}, {"kind": "cape", "place": "front"}]})
	root.add_child(stage)
	await frames(20)
	var coat: Variant = stage.feel.loose[0]
	check(coat is FxCloth and coat.lining[1] == Color.RED, "a style names a coat like a tail, in its own colours")
	check(coat.threads[0].p[0].distance_to(stage.feel.at.hip) < 12.0 * stage.feel.tall, "it hangs on the hip")
	check(stage.feel.loose[1].get_index() > stage.feel.trail.get_index() and not stage.feel.loose[1].show_behind_parent, "a cape in front is drawn after the body")
	stage.free()
