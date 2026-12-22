extends TestKit
## The light of the blade: it follows the real way, ends at the blade, is open behind, goes out from its tail and never covers the floor.

var stage: FxStage
var made: Array[FxTrail] = []


func run() -> void:
	_shape()
	_stab()
	_round()
	await _blow("slash_1", 2)
	await _blow("great", 4)
	await _off()
	for t in made:
		t.free()


func _new() -> FxTrail:
	made.append(FxTrail.new())
	return made[-1]


static func at(degrees: float, long: float = 60.0) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees)) * long


## A blade that turns around a hand at 0,0 from behind over the head to the front.
func _cut(weight: int, over: String = "", from: float = -170.0, to: float = 10.0) -> FxTrail:
	var t := _new()
	t.over = over
	t.step(Vector2.ZERO, at(from), false)
	t.begin(weight)
	t.step(Vector2.ZERO, at(to), true)
	return t


func _shape() -> void:
	var t := _cut(2)
	var edges := t.shape()
	check(edges[0].size() > 20 and edges[0][-1].distance_to(at(10)) < 0.1, "it ends at the tip of the blade that is shown")
	check(Array(edges[0]).all(func(p: Vector2) -> bool: return absf(p.length() - 60.0) < 1.5), "it lies on the way of the tip, not on a line across")
	check(edges[0][edges[0].size() / 2].y < -50.0, "it went over the head")
	check(edges[0][0].distance_to(edges[1][0]) < 1.0 and edges[0][-8].distance_to(edges[1][-8]) > 20.0, "thin behind, wide in front")
	var widest := {}
	for w in range(1, 5):
		var other := _cut(w).shape()
		var most := 0.0
		for i in other[0].size():
			most = maxf(most, other[0][i].distance_to(other[1][i]))
		widest[w] = most
	check(widest[1] < widest[2] and widest[2] < widest[3] and widest[3] < widest[4] and widest[4] < 60.0, "the heavier, the wider: %s" % widest)
	var parts: Array[float] = []
	for i in FxTrail.LIFE[2] + 1:
		t.step(Vector2.ZERO, at(10), false)
		parts.append(t.left())
		if i == 3:
			check(t.shape()[0][-1].distance_to(at(10)) < 0.1 and t.shape()[0][0].x > 0.0, "it goes out from its tail, the end at the blade goes last")
	check(parts[0] == 1.0 and parts[3] < 0.8 and t.tips.is_empty(), "in steps, and then it is gone: %s" % [parts])


## A thrust has no turn: a thin lens on its line.
func _stab() -> void:
	var t := _new()
	t.step(Vector2(-20, 0), Vector2(20, 0), false)
	t.begin(2)
	t.step(Vector2(10, 0), Vector2(60, 0), true)
	var edges := t.shape()
	check(edges[0].size() > 5 and edges[0][edges[0].size() / 2].distance_to(edges[1][edges[1].size() / 2]) < 15.0, "a stab leaves a thin line, not a field")


func _round() -> void:
	check(_cut(3, "over", -170, 20).shape()[0][20].y < 0.0 and _cut(3, "under", -170, 20).shape()[0][20].y > 0.0, "which way round, if a style says so")
	var t := _cut(4, "", -170, -10)
	for i in range(1, 6):
		t.step(Vector2.ZERO, at(-10 + i * 80), true)
		var all := 0.0
		for k in range(1, t.tips.size()):
			all += absf(t.tips[k - 1].angle_to(t.tips[k]))
		check(all < 3.7, "never a ring: %.1f of 6.3" % all)
	t.ground = 5.0
	t.step(Vector2.ZERO, at(90), true)
	check(t.tips[-1].y <= 5.0, "not through the floor")


func _open() -> void:
	stage = FxStage.new()
	root.add_child(stage)
	await frames(10)


## On a hero, with the buttons: seen from the first step that hits, still while the time stands still, and it is behind him.
func _blow(move: String, weight: int) -> void:
	await _open()
	var trail := stage.feel.trail
	stage.hero.look_play(move)
	var early := false
	var seen := 0
	var frozen: Array[PackedVector2Array] = []
	for i in 60:
		await physics_frame
		var phase: String = stage.hero.state().phase
		early = early or (phase == "startup" and not trail.tips.is_empty())
		if not ActStep.running() and phase == "active":
			frozen.append(trail.tips)
		if trail.tips.size() > 2:
			seen += 1
			if trail.lit and phase == "active":
				var tip: Vector2 = stage.hero.look_points().tip
				if trail.tips[-1].distance_to(Vector2(tip.x, minf(tip.y, trail.ground))) > 1.0:
					check(false, "%s: the light ends %.1f px from the blade" % [move, trail.tips[-1].distance_to(tip)])
	check(not early, "%s: nothing before it hits" % move)
	check(seen >= FxTrail.LIFE[weight] and trail.weight == weight and trail.tips.is_empty(), "%s: seen in %d steps, then gone" % [move, seen])
	check(frozen.size() >= 3 and frozen.all(func(t: PackedVector2Array) -> bool: return t == frozen[-1] and t.size() > 10), "%s: it stands in the freeze, whole" % move)
	check(trail.show_behind_parent and trail.get_parent() == stage.hero, "%s: behind the hero" % move)
	stage.free()


func _off() -> void:
	FxFeel.off("trail")
	await _open()
	stage.hero.look_play("slash_1")
	var seen := 0
	for i in 40:
		await physics_frame
		seen += int(not stage.feel.trail.tips.is_empty())
	check(seen == 0, "switched off there is no light")
	FxFeel.on("trail")
	stage.free()
