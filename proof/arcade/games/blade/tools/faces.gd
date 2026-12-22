extends SceneTree
## Bakes the portraits for the talks: head and shoulders, 44 x 44 px. Needs a screen. From proof/arcade:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s games/blade/tools/faces.gd

const SIDE: int = 44
const WHO: Dictionary = {"sael": 140, "odd": 150, "brasko": 118, "ilvane": 140, "mirelle": 132, "vesper": 112}     # px a body of 1.72 m is high


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for who: String in WHO:
		var body := BlaBody.build(BlaLooks.ALL[who])
		var job := SprBake.DEFAULTS.merged({"height_px": WHO[who], "body_m": 1.72, "views": {"": [66.0, 2.0]}, "clips": {"guard_idle": {"loop": 1}}}, true)
		var raws := await SprBake.shoot(self, body, body.snap, job)
		var made := SprBake.finish(raws, SprInk.plan(raws, PackedColorArray()), job)
		var frame: Array = made.json.clips.guard_idle.loop[0]
		var head := body.rig.joint("head")
		var px: float = WHO[who] / 1.72
		var right := Basis(Vector3.UP, PI * 0.5 + deg_to_rad(66.0)).x
		var mid := Vector2(frame[0] + frame[4] + right.dot(head) * px, frame[1] + frame[5] - (head.y + 0.06) * px)
		var out := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		var from := Vector2i(mid) - Vector2i(SIDE / 2, 20)
		var cell := Rect2i(frame[0], frame[1], frame[2], frame[3]).intersection(Rect2i(from, Vector2i(SIDE, SIDE)))
		out.blit_rect(made.image, cell, cell.position - from)
		out.save_png("res://games/blade/art/face_%s.png" % who)
		print("face ", who)
	quit()
