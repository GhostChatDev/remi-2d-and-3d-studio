extends TestKit
## Hair and cloth on one line: it stays on the neck and out of the ground, keeps its length, lags, whips, and settles last. The wind moves it.


func run() -> void:
	FxWind.still()
	for kind: String in FxRope.KINDS:
		_hangs(kind)
	_wind()
	await _worn()


func _hangs(kind: String) -> void:
	var r := FxRope.make({"kind": kind}, 1.2)
	var root_ := Vector2(100, 150)
	var ground := 200.0
	r.step(root_, 1, ground)
	var long := r.link() * int(r.data.links)
	var off := 0.0
	var deep := -INF
	var stretched := 0.0
	var behind := 0.0
	for i in 60:                       # he runs, then he stands at once
		if i < 30:
			root_.x += 4.0
		if i == 40:
			r.kick(Vector2(12, -9))
		r.step(root_, 1, ground)
		off = maxf(off, r.p[0].distance_to(root_))
		for k in range(1, r.p.size()):
			deep = maxf(deep, r.p[k].y)
			stretched = maxf(stretched, r.p[k].distance_to(r.p[k - 1]) / r.link())
		if i == 29:
			behind = root_.x - r.p[-1].x
		elif i == 33:
			check(r.p[-1].distance_to(r._old[-1]) > 0.5, "%s: he stands, it still moves" % kind)
	check(off == 0.0 and deep <= ground and stretched < 1.02, "%s: never off the neck, in the ground or longer (%.2f)" % [kind, stretched])
	check(behind > long * 0.6, "%s: at full run it flies %.0f px behind him" % [kind, behind])
	var still := 0
	for i in 240:
		r.step(root_, 1, ground)
		still = 0 if r.p[-1].distance_to(r._old[-1]) > 0.5 else still + 1
	check(still > 60 and r.p[-1].y > root_.y + long * 0.45, "%s: it comes to rest, hanging" % kind)
	r.step(root_ + Vector2(900, 0), -1, ground)
	check(r.p[-1].distance_to(root_ + Vector2(900, 0)) <= long + 1.0, "%s: after a door it hangs there at once" % kind)
	r.free()


func _wind() -> void:
	check(absf(FxWind.at(100.0)) <= FxWind.breath + 0.001, "without wind nearly nothing")
	var usual := _reach()
	FxWind.base = 2.5
	check(_reach() > usual + 6.0, "in the wind it hangs to the side: %.0f px instead of %.0f" % [_reach(), usual])
	FxWind.still()
	FxWind.blow(100.0, 3.0)
	check(FxWind.at(120.0) > 1.0 and FxWind.at(80.0) < -1.0 and absf(FxWind.at(400.0)) < 0.2, "a gust pushes to both sides, and only near by")
	for i in 40:
		FxWind.blow(0, 1)
	check(FxWind._blows.size() == FxWind.MOST, "and never piles up")
	FxWind.still()


func _reach() -> float:
	var r := FxRope.make({"kind": "scarf"})
	for i in 200:
		r.step(Vector2(100, 100), 1)
	var out := r.p[-1].x - 100.0
	r.free()
	return out


## On the hero: from the style alone, behind him, moving in the freeze, gone when it is off.
func _worn() -> void:
	var stage := FxStage.new()
	stage.style = FxStyle.from({"loose": [{"kind": "tail"}, {"kind": "scarf", "place": "front"}]})
	stage.look_for("great")
	root.add_child(stage)
	await frames(20)
	var tail: FxRope = stage.feel.loose[0]
	check(tail.show_behind_parent and not stage.feel.loose[1].show_behind_parent, "one behind him, one before him")
	stage.hero.look_play("great")
	var in_freeze := 0
	var ahead := -INF
	var before := tail.p[-1]
	for i in 45:
		await physics_frame
		await process_frame
		if not ActStep.running() and tail.p[-1] != before:
			in_freeze += 1
		before = tail.p[-1]
		ahead = maxf(ahead, tail.p[-1].x - stage.hero.position.x)
	check(in_freeze in [1, 2, 3], "it moves a little while the time stands: %d steps" % in_freeze)
	check(ahead > 0.0, "after the blow it whips past him: %.0f px" % ahead)
	check(tail.p[0].distance_to(stage.feel.at.neck) < 8.0 * stage.feel.tall, "it hangs on the neck of this very step")
	FxFeel.off("cloth")
	await frames(2)
	check(not tail.visible, "not there when it is off")
	FxFeel.on("cloth")
	stage.free()
