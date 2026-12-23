extends TestKit
## The model of a blast: its smoke is one torn cloud, it stays on its paper and it thins out from its edge.

const KINDS: Array[String] = ["fuel", "ground", "air", "metal", "small"]


func run() -> void:
	for kind in KINDS:
		_one_cloud(kind)
	_throws()
	_loop()
	_no_rings()
	_streaks()
	_falls()
	_column()


## Every picture until 60 % of its life hangs together. Only streaks that say so ("free") may fly ahead.
func _one_cloud(kind: String) -> void:
	var c := BngCloud.throw(BngKinds.ALL[kind], BngKinds.ALL[kind].size, 2)
	var torn: Array[int] = []
	var dead := 0
	var cut_off := 0
	var areas: Array[int] = []
	for i in range(1, 20):
		var k := i / 20.0
		c.look(k)
		var there := PackedByteArray()
		there.resize(c.cover.size())
		for q in there.size():
			there[q] = int(c.cover[q] == 1 and c.free[q] == 0)
			if c.cover[q] and (q / c.side == 0 or q % c.side == 0 or q % c.side == c.side - 1):
				cut_off += 1
		areas.append(there.count(1))
		if k <= 0.6 and pieces(c.cover, there, c.side) != 1:
			torn.append(i * 5)
		if k <= 0.6 and i > 3:
			dead += int(areas[-1] < areas[2] * 0.6)
	check(torn.is_empty(), "%s: one cloud until 60 %% of its life, torn at %s %%" % [kind, torn])
	check(dead == 0, "%s: and as long it has a body: %s px" % [kind, areas])
	check(cut_off == 0, "%s: nothing is cut off at the side of its paper" % kind)
	check(areas[-1] < areas.max() * 0.6 and areas[-1] < areas[-4], "%s: at the end it gets thin: %d of %d px" % [kind, areas[-1], areas.max()])


## How many pieces of the picture have some of `body` in them.
static func pieces(all: PackedByteArray, body: PackedByteArray, side: int) -> int:
	var seen := all.duplicate()
	var n := 0
	for start in all.size():
		if seen[start] == 0 or body[start] == 0:
			continue
		n += 1
		var way := PackedInt32Array([start])
		seen[start] = 0
		while not way.is_empty():
			var i := way[-1]
			way.resize(way.size() - 1)
			for to: int in [i - 1, i + 1, i - side, i + side]:
				if to >= 0 and to < seen.size() and seen[to]:
					seen[to] = 0
					way.append(to)
	return n


## Two throws of a kind are two shapes, the same throw is always the same.
func _throws() -> void:
	var looks: Array[PackedByteArray] = []
	for number in [0, 1, 1]:
		var c := BngCloud.throw(BngKinds.ALL.air, 40, number)
		c.look(0.45)
		looks.append(c.cover)
	check(looks[1] == looks[2] and looks[0] != looks[1], "a throw has its own shape, and the same one every time")


## A flame that goes round ends where it began.
func _loop() -> void:
	var c := BngCloud.throw(BngKinds.ALL.burn, 24, 0)
	c.look(0.0)
	var first := c.cover
	c.look(1.0)
	check(first == c.cover and first.count(1) > 200, "the flame goes round without a jump, %d px" % first.count(1))


## In a painted picture nothing half thick hangs in the air: what is seen beyond the cloud and its streaks is their own soft edge.
func _no_rings() -> void:
	for kind: String in ["ground", "water", "air"]:
		var worst := 0
		for number in 2:
			var c := BngCloud.throw(BngKinds.ALL[kind], BngSheet.PAINTED, number)
			for frame: int in [4, 8, 14]:
				var px := BngInk.data(c, frame).get_data()
				var lost := 0
				for i in c.side * c.side:
					if px[i * 4 + 3] > 64 and c.cover[i] == 0 and c.skin[i] < -2.0:
						var near_ := false
						for y in range(maxi(i / c.side - 4, 0), mini(i / c.side + 5, c.side)):
							for x in range(maxi(i % c.side - 4, 0), mini(i % c.side + 5, c.side)):
								near_ = near_ or c.cover[y * c.side + x] == 1
						lost += int(not near_)
				worst = maxi(worst, lost)
		check(worst == 0, "%s: no ring in the air beside it: %d px" % [kind, worst])
	var c := BngCloud.throw(BngKinds.ALL.ground, BngSheet.PAINTED, 1)
	var px := BngInk.data(c, 6).get_data()
	var steps := {}
	for i in c.side * c.side:
		if c.free[i] or c.cover[i] == 0:
			steps[px[i * 4 + 3]] = true
	check(steps.size() > 6, "the streaks have a soft edge too, in %d steps" % steps.size())


## A streak is one line also when it flies fast, not a row of beads.
func _streaks() -> void:
	for kind: String in ["metal", "water", "fuel"]:
		var most := 0
		for number in 4:
			var c := BngCloud.throw(BngKinds.ALL[kind], 64, number)
			c.look(0.045)
			var balls := 0
			for b in c.balls:
				balls += int(b.free == 1 and b.tail > 0 and c._place(b, 0.045).z > 0.6)
			most = maxi(most, pieces(c.cover, c.cover, c.side) - balls - 1)
		check(most <= 1, "%s: the streaks of a young blast are whole, %d loose beads" % [kind, most])


	var longest := 0
	for number in 4:
		var c := BngCloud.throw(BngKinds.ALL.ground, 64, number)
		for k: float in [0.7, 0.74, 0.78, 0.82]:
			c.look(k)
			for x in range(1, c.side - 1):
				var run_ := 0
				for y in range(1, c.side - 1):
					var i := y * c.side + x
					run_ = run_ + 1 if c.free[i] and c.of[i] and c.cover[i - 3] == 0 and c.cover[i + 3] == 0 else 0
					longest = maxi(longest, run_)
	check(longest < 9, "the last clods are clods, not lines: %d px high" % longest)


## Water and earth come down in drops and clods, not in fingers.
func _falls() -> void:
	for want: Array in [["water", 0.62, 10], ["ground", 0.2, 10]]:
		var least := 99
		for number in 4:
			var c := BngCloud.throw(BngKinds.ALL[want[0]], 64, number)
			c.look(want[1])
			least = mini(least, pieces(c.cover, c.cover, c.side))
		check(least >= want[2], "%s: at %d %% of its life it is in %d pieces at least" % [want[0], want[1] * 100, least])


## The smoke over a wreck is a column: high, narrow below, wide above, torn at its end.
func _column() -> void:
	var c := BngCloud.throw(BngKinds.ALL.plume, 64, 1)
	var rows := PackedInt32Array()
	rows.resize(c.side)
	for i in 8:
		c.look(i / 8.0)
		for y in c.side:
			rows[y] += c.cover.slice(y * c.side, (y + 1) * c.side).count(1)
	var top := 0
	while rows[top] < 8:
		top += 1
	var high := int(c.middle.y) - top
	var wide := func(part: float) -> float: return rows[int(c.middle.y) - int(high * part)] / 8.0
	check(high >= 90 and high > 2.5 * wide.call(0.6), "the plume is a column %d px high" % high)
	check(wide.call(0.6) > 1.5 * wide.call(0.08) and wide.call(0.9) < 0.6 * wide.call(0.6), "it widens, then it thins out: %.0f, %.0f, %.0f px" % [wide.call(0.08), wide.call(0.6), wide.call(0.9)])
