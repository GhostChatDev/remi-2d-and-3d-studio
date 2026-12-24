extends TestKit
## Remi as a painted figure: what has to be true of his body whatever he does. Lengths in body heights.

const TALL: float = 240.0
const MOST_MB: float = 24.0
const SLIM: float = 0.05 / 1.06            # how thick his pencil is for its length
const ONE_HAND: Array[String] = ["stand", "stand_b", "carry", "run"]          # his near hand holds it, his far one is free
const HANDS_ON: Array[String] = ["guard", "guard_b", "reed_2.wind", "reed_2.hit", "reed_2.end", "reed_3.wind", "reed_3.hit", "reed_3.end", "ferry.over", "ferry.bounce", "reed_1.wind", "reed_1.hit", "reed_1.end", "ferry.wind", "ferry.mid", "ferry.hit", "ferry.end"]
const ALL_FACES: Array[String] = ["keen", "calm", "effort", "hurt", "glad", "worried", "sad", "angry", "surprised", "frightened", "proud"]

var fig: PntFigure


func run() -> void:
	fig = PntFigure.open((get_script() as Script).resource_path.get_base_dir().get_base_dir() + "/art/remi")
	check(fig.is_whole(), "his figure opens: %s" % [fig.problems])
	if not fig.is_whole():
		return
	check(fig.kind == "frog", "his body is a frog's")
	var m := PntFrogMoves.new(fig)
	check(m.problems.is_empty(), "his poses can be read: %s" % [m.problems])
	_memory()
	_floor(m)
	_hands(m)
	_whirl()
	_blinks()
	_faces()
	_breath()
	_squat()
	_scarf()


func _solved(p: PackedFloat32Array) -> PntFrogSolve:
	var s := PntFrogSolve.new(fig)
	s.pose(p)
	return s


func _of(clip: String, t: float = 0.0, more: Dictionary = {}) -> Dictionary:
	return {"clip": clip, "phase": "loop", "t": t, "attack": "", "state": "stand", "facing": 1}.merged(more, true)


func _body() -> PntFrogBody:
	var b := PntFrogBody.new()
	b.dress(fig, TALL)
	root.add_child(b)
	return b


func _memory() -> void:
	var b := _body()
	var paint := fig.paint.get_width() * fig.paint.get_height() * 4.0 * 4.0 / 3.0
	var all := (b.memory() + paint) / 1048576.0
	check(all <= MOST_MB, "his pictures take %.1f MB of %d" % [all, MOST_MB])
	var out := Rect2(b.room)
	check(out.size.x <= PntFrogBody.WINDOW.x + 0.01 and out.size.y <= PntFrogBody.WINDOW.y + 0.01, "his window is never larger than planned: %s" % out.size)
	var worst := ""
	var m := PntFrogMoves.new(fig)
	for name: String in m.book:
		if not m.owns(name):
			continue
		b.show_pose(m.get_pose(name), "calm", 1.0)
		if not b.room.grow(0.02).encloses(b.covers()):
			worst += " " + name
	check(worst == "", "and all of him is in it in each of his poses:%s" % worst)
	b.free()


func _floor(m: PntFrogMoves) -> void:
	var low := INF
	var under := ""
	for name: String in ["stand", "stand_b", "guard", "carry", "land", "brake", "pulled", "reed_1.wind", "reed_1.hit", "ferry.wind", "ferry.end"]:
		var s := _solved(m.get_pose(name))
		for side: String in ["l", "r"]:
			low = minf(low, s.place("toes_" + side).y)
			if m.get_pose(name)[(PntPose.FOOT_L if side == "l" else PntPose.FOOT_R) + 1] > 0.0:          # this foot is lifted
				continue
			for k in 3:
				var t := s.carried("toe%d_%s" % [k, side], fig.tip[fig.id["toe%d_%s" % [k, side]]])
				if t.y < 0.005 or t.y > 0.05:
					under += " %s %.3f" % [name, t.y]
		var ends := fig.weapon_ends()
		var w: int = fig.id.weapon
		for e: float in [ends.x, ends.y]:
			var at := s.spot[w] + s.turn[w] * Vector3(0, e * s.size[w], 0)
			if at.y < PntSolve.floor_at(at.z) - 0.005:
				under += " %s: pencil %.3f" % [name, at.y]
	check(low > 0.01, "his feet do not go through the floor: %.3f" % low)
	check(under == "", "his toes lie flat on it and the pencil stays over it:%s" % under)


## Palm and fingers against the middle line of the shaft.
func _hands(m: PntFrogMoves) -> void:
	var off := ""
	var R := (fig.weapon_ends().y - fig.weapon_ends().x) * SLIM * 0.5
	for name: String in HANDS_ON + ONE_HAND:
		var s := _solved(m.get_pose(name))
		for side: String in (["r", "l"] if name in HANDS_ON else ["r"]):
			var far := _to_shaft(s, s._palm(side))
			if far > 0.012:
				off += " %s %s palm %.3f" % [name, side, far]
			for k in 4:
				var b: int = fig.id["f%db_%s" % [k, side]]
				var tip := _to_shaft(s, s.spot[b] + s.turn[b] * (fig.tip[b] - fig.at[b]))
				if tip < R - 0.004 or tip > R + 0.030:
					off += " %s %s finger %d %.3f" % [name, side, k, tip]
	check(off == "", "both his hands lie round the pencil, four fingers each:%s" % off)
	var free := _solved(m.get_pose("fall"))
	var open := fig.tip[fig.id.f1b_l] - fig.at[fig.id.f1a_l]
	var now := free.spot[fig.id.f1b_l] + free.turn[fig.id.f1b_l] * (fig.tip[fig.id.f1b_l] - fig.at[fig.id.f1b_l]) - free.spot[fig.id.f1a_l]
	near(now.length(), open.length(), 0.004, "a hand that holds nothing is open")


func _to_shaft(s: PntSolve, q: Vector3) -> float:
	var w: int = fig.id.weapon
	var way := (s.turn[w] * Vector3.UP).normalized()
	var d := q - s.spot[w]
	return (d - way * d.dot(way)).length()


func _whirl() -> void:
	var s := PntFrogSolve.new(fig)
	var m := PntFrogMoves.new(fig)
	m.solve = s
	var w: int = fig.id.weapon
	var worst := 0.0
	var palms := 0.0
	var quarters := {}
	for i in 80:
		s.pose(m.step(_of("spin", 0.0, {"state": "spin"}), {"facing": 1.0, "spin": i, "wind": 6}))
		if m.ring < 0.0:
			continue
		worst = maxf(worst, (s.spot[w] + s.turn[w] * Vector3(0, fig.weapon_ends().y, 0)).length())
		if m.ring > 180.0:
			for side: String in ["r", "l"]:
				palms = maxf(palms, _to_shaft(s, s._palm(side)))
			quarters[floori(rad_to_deg(atan2(s.spot[0].z, s.spot[0].x)) / 90.0)] = true
	check(worst < 0.001, "the point of the compass stays where it went into the ground: %.4f" % worst)
	check(palms < 0.03, "both hands stay on the pencil while he flies: %.3f" % palms)
	check(quarters.size() == 4, "and he goes all the way round it")


func _blinks() -> void:
	var b := _body()
	var first := {}
	var both := 0
	var one := 0
	for i in 600:
		b.steps += 1
		var near_ := b._blink(false) > 0.5
		var far := b._blink(true) > 0.5
		one += int(near_ != far)
		both += int(near_ and far)
		for e: Array in [["near", near_], ["far", far]]:
			if e[1] and not first.has(e[0]):
				first[e[0]] = i
	check(first.size() == 2 and one > 0 and both < one, "he blinks one eye after the other: %s, one alone %d steps, both %d" % [first, one, both])
	b.free()


func _faces() -> void:
	var b := _body()
	b.blinks = false
	var seen := {}
	var same := ""
	for word in ALL_FACES:
		check(PntFrogBody.MOODS.has(word), "he knows the face %s" % word)
		b.show_pose(PntPose.rest(), word, 1.0)
		var print_ := []
		for i in fig.shapes.size():
			print_.append(snappedf(b._face.get_blend_shape_value(i), 0.05))
		for bone: String in ["lid_l", "lid_r", "low_l", "low_r"]:
			var t := b._skeleton.get_bone_pose_rotation(fig.id[bone])
			print_.append(snapped(Vector3(t.x, t.y, t.z), Vector3.ONE * 0.03))
		if seen.has(str(print_)):
			same += " %s=%s" % [word, seen[str(print_)]]
		seen[str(print_)] = word
	check(same == "", "no two of his faces are the same:%s" % same)
	b.free()


func _breath() -> void:
	var m := PntFrogMoves.new(fig)
	m.solve = PntFrogSolve.new(fig)
	var least := 9.0
	var most := -9.0
	for i in 200:
		m.step(_of("idle"), {"facing": 1.0})
		least = minf(least, m.solve.throat)
		most = maxf(most, m.solve.throat)
	check(most - least > 0.3, "his throat swells and sinks while he waits: %.2f to %.2f" % [least, most])


## He squats before he jumps, and while his body rises his feet stay where they stand.
func _squat() -> void:
	var m := PntFrogMoves.new(fig)
	for i in 30:
		m.step(_of("idle"), {"facing": 1.0})
	var high := m.now[PntPose.HIPS + 1]
	var lowest := 9.0                                              # over the ground, not in his own picture
	var slips := 0.0
	for i in 5:
		m.risen = 0.09 * i
		var p := m.step(_of("jump", i / 20.0, {"state": "air"}), {"facing": 1.0, "air": true})
		lowest = minf(lowest, p[PntPose.HIPS + 1] + m.risen)
		if i >= 2:
			slips = maxf(slips, absf(p[PntPose.FOOT_R + 1] + m.risen))
	check(lowest < high * 0.85, "his hips go down before he goes up: %.2f from %.2f" % [lowest, high])
	check(slips < 0.03, "his feet stay on the ground until his legs are long: %.3f" % slips)


func _scarf() -> void:
	var m := PntFrogMoves.new(fig)
	var s := PntFrogSolve.new(fig)
	var c := PntFrogCloth.new(fig)
	m.solve = s
	var x := 0.0
	var trails := 0.0
	for i in 90:
		x += 0.040
		s.pose(m.step(_of("run", fposmod(x / m.stride(), 1.0)), {"facing": 1.0}))
		c.step(s, Vector2(x, 0), 1.0, Vector2(-0.0006, 0))
		if i > 40:
			trails += (c.chains[0].p[0].x - c.chains[0].p[-1].x) / 49.0
	check(trails > 0.40, "his scarf streams behind him when he runs: %.2f" % trails)
	var before := 0                                                # parts of it that we would see over his face
	var quick := 0.0
	var were: Array = []
	for i in 160:
		s.pose(m.step(_of("idle"), {"facing": 1.0}))
		c.step(s, Vector2(x, 0), 1.0, Vector2(-0.0006, 0))
		for n in c.chains.size():
			var ch := c.chains[n]
			for k in range(1, ch.p.size()):
				var h: Vector3 = s.spot[fig.id.head] + s.turn[fig.id.head] * PntFrogCloth.HIS_HEAD
				var d: Vector3 = ch.p[k] - h - Vector3(x, 0, 0)
				before += int(k > 1 and Vector2(d.x, d.y).length() < 0.17 and d.z > 0.0)
				if i > 100:
					quick = maxf(quick, ch.p[k].distance_to(were[n][k]))
		were = c.chains.map(func(ch: PntCloth.Chain) -> PackedVector3Array: return PackedVector3Array(ch.p))
	check(before == 0, "when he stops dead it swings past his shoulder, not over his face: %d" % before)
	check(quick < 0.030, "and then it hangs quietly: %.3f a step" % quick)
