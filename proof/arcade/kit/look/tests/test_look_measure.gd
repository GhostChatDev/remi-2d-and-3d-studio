extends TestKit
## The numbers of the motion viewer, on pictures painted here: each planted fault is named, and a clean blow gets no complaint.

const SIZE := Vector2i(160, 100)
const ORIGIN := Vector2(60, 80)
const SKIN := Color("#c8783c")
const STEEL := Color("#dce6ff")
const FLAME := Color("#ffe070")

## step -> angle of the blade (degrees, 0 ahead, minus is up): wind-up behind the head, through the front, down.
const SWING: Array[float] = [-20.0, -90.0, -135.0, -100.0, -45.0, 5.0, 5.0, 5.0, 5.0, 5.0, 30.0, 40.0, 30.0, 10.0, -10.0, -20.0, -20.0]
const PHASES: Array[String] = ["loop", "startup", "startup", "startup", "active", "active", "active", "active", "active", "active", "recovery", "recovery", "recovery", "recovery", "recovery", "recovery", "loop"]


func run() -> void:
	_clean()
	_torn()
	_smear()
	_hidden()
	_no_windup()
	_slide()
	_walk()
	_run_cycle()
	_lying_feet()
	_pictures()
	_combo()
	_struck()
	_unknown()


## A blow as a list of steps; `fault` breaks one thing.
func blow(fault: String = "") -> Array[LookShot]:
	var out: Array[LookShot] = []
	for i in SWING.size():
		var s := LookShot.new()
		s.phase = PHASES[i]
		s.frozen = i in [6, 7, 8]
		s.root = Vector2(100 + (mini(i, 9) * 2 if fault == "slide" else 0), 200)
		var way := Vector2.from_angle(deg_to_rad(SWING[i]))
		if fault == "no_windup" and i in [1, 2, 3]:
			way = Vector2.from_angle(deg_to_rad(SWING[0]))
		var hand := Vector2(8, -22) + way * 4.0
		var tip := hand + way * 26.0
		var apart := Vector2(12, -3) if fault == "torn" and i in [4, 5] else Vector2.ZERO
		s.body = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		_box(s.body, Rect2(-6, -40, 12, 34), SKIN)
		_box(s.body, Rect2(-9, -6, 6, 6), SKIN)
		_box(s.body, Rect2(4, -6, 6, 6), SKIN)
		_line(s.body, Vector2(4, -22) + apart, hand + apart, SKIN, 2)
		_line(s.body, hand + apart, tip + apart, STEEL, 1)
		s.points = {"hand": s.root + hand, "tip": s.root + tip, "feet": s.root, "loose_scarf": s.root + Vector2(-14 - (i * 5) % 7, -30)}
		s.whole = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		s.whole.fill(Color("#203040"))
		s.whole.blend_rect(s.body, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
		s.smear = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		if i in [4, 5]:
			for a in range(-10, 1):
				var old := Vector2.from_angle(deg_to_rad(SWING[i] + a * 4.0))
				_line(s.smear, hand + old * 14.0 + (Vector2(20, 14) if fault == "smear" else Vector2.ZERO), hand + old * 26.0 + (Vector2(20, 14) if fault == "smear" else Vector2.ZERO), FLAME, 1)
			s.sounds.assign(["slash"] if i == 4 else ["hit", "crack"])
		if i in [6, 7, 8] and fault == "hidden":
			_box(s.whole, Rect2(-20, -46, 50, 40), Color.WHITE)
		s.foe = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		_box(s.foe, Rect2(34, -36, 12, 36), Color("#402020"))
		out.append(s)
	return out


func _box(im: Image, r: Rect2, c: Color) -> void:
	im.fill_rect(Rect2i(r.position + ORIGIN, r.size), c)


func _line(im: Image, a: Vector2, b: Vector2, c: Color, wide: int) -> void:
	for k in 41:
		var p := (a.lerp(b, k / 40.0) + ORIGIN).round()
		im.fill_rect(Rect2i(Vector2i(p) - Vector2i.ONE * (wide / 2), Vector2i.ONE * (wide + 1)), c)


func faults(f: Dictionary) -> Array:
	return f.faults.map(func(x: Dictionary) -> String: return x.id)


func _clean() -> void:
	var f := LookMeasure.facts(blow(), 1, ORIGIN, 1.0)
	print(JSON.stringify(f))
	check(f.steps_of == {"startup": 3, "active": 3, "recovery": 6, "frozen": 3}, "steps of each phase, frozen ones apart: %s" % [f.steps_of])
	check(f.contact.step == 5 and f.contact.hit, "the blow lands in the last step before the freeze: %s" % [f.contact])
	check(f.contact.held_steps == 5, "the pose of the contact stands for the freeze and one step more")
	check(f.windup.step in [1, 2, 3] and f.windup.to_strike > 0.2, "the wind-up is found: %s" % [f.windup])
	check(f.sounds.at_hit == 2 and f.sounds.all == 3, "two sounds at the hit, three in all: %s" % [f.sounds])
	check(f.torn.is_empty(), "nothing is torn")
	check(f.smear.gap_px <= 3.0 and f.smear.on_way > 0.8, "the smear lies on the way of the blade: %s" % [f.smear])
	check(f.hidden.hero < 0.05 and f.hidden.blade < 0.1, "nothing hides the hero: %s" % [f.hidden])
	check(f.feet.slide_px < 1.0, "the feet stand")
	check(f.loose.parts == 1 and f.loose.moving == 1, "the scarf moves while the body stands: %s" % [f.loose])
	check(f.faults.is_empty(), "a clean blow gets no complaint: %s" % [f.faults])


func _torn() -> void:
	var f := LookMeasure.facts(blow("torn"), 1, ORIGIN, 1.0)
	check("torn" in faults(f) and f.torn[0].step == 4 and f.torn[0].gap_px >= 3.0, "an arm that left its shoulder is named with its step: %s" % [f.torn])


func _smear() -> void:
	var f := LookMeasure.facts(blow("smear"), 1, ORIGIN, 1.0)
	check("smear_off" in faults(f) and f.smear.beside_px > 14.0 and f.smear.beside_px < 26.0 and f.smear.on_way < 0.5, "a smear 20 px beside the blade is named: %s" % [f.smear])


func _hidden() -> void:
	var f := LookMeasure.facts(blow("hidden"), 1, ORIGIN, 1.0)
	check("hidden" in faults(f) and f.hidden.hero > 0.6 and f.hidden.by_effects > 0.6 and f.hidden.by_foe < 0.05, "a white cloud over the hero is named: %s" % [f.hidden])


func _no_windup() -> void:
	var f := LookMeasure.facts(blow("no_windup"), 1, ORIGIN, 1.0)
	check("no_windup" in faults(f) and f.windup.from_rest < 0.05, "a blow out of the rest pose is named: %s" % [f.windup])


func _slide() -> void:
	var f := LookMeasure.facts(blow("slide"), 1, ORIGIN, 1.0)
	check("feet_slide" in faults(f), "feet that slide are named: %s" % [f.feet])
	near(f.feet.slide_px, 18.0, 1.5, "and measured, px")


## Two feet in turn, 1.5 px a step under a body that goes as fast: nothing slides. A body that goes faster than its feet does.
func _walk() -> void:
	for extra: float in [0.0, 0.5]:
		var shots: Array[LookShot] = []
		for i in 42:
			var s := LookShot.new()
			s.phase = "loop"
			s.root = Vector2(100 + roundf(i * (1.5 + extra)), 200)
			s.points = {"feet": s.root}
			s.body = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
			_box(s.body, Rect2(-6, -40, 12, 34), SKIN)
			for foot in 2:                       # 12 steps on the floor going back, 8 low over it going ahead
				var t := (i + foot * 10) % 20
				var x := 9.0 - 1.5 * t if t < 12 else -9.0 + (t - 11) * 2.25
				_box(s.body, Rect2(roundf(x) - 3, -6 - int(t >= 12), 6, 6), SKIN)
			shots.append(s)
		var f := LookMeasure.facts(shots, 1, ORIGIN, 1.0)
		if extra == 0.0:
			check(not "feet_slide" in faults(f) and f.feet.slide_px < 3.0, "a clean walk does not slide, although a foot swings low over the floor: %s" % f.feet)
		else:
			check("feet_slide" in faults(f), "a body that goes 0.5 px a step faster than its feet slides: %s" % f.feet)
			near(f.feet.slide_px, 6.0, 1.5, "... by so much in one stand of 12 steps, px")


## A run as games draw it: each foot stands for a third of the time, comes down creeping low over the floor and leaves it as low.
## wrong: "half" too short a step, "mirror" the picture turned round, "statue" one picture for all, "fast" legs that run too fast.
func runner(wrong: String, named: bool = false, lie: bool = false) -> Array[LookShot]:
	var out: Array[LookShot] = []
	var speed := 2.3
	var reach := speed * 22.0 * 0.17 * float({"half": 0.5, "fast": 1.5}.get(wrong, 1.0))
	for i in 50:
		var s := LookShot.new()
		s.phase = "loop"
		s.root = Vector2(roundf(100 + i * speed), 200)
		s.points = {"feet": s.root}
		s.body = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		_box(s.body, Rect2(-6, -40, 12, 34), SKIN)
		for foot in 2:
			var u := fmod(i / 22.0 + foot * 0.5, 1.0)
			var k := smoothstep(0.34, 1.0, u)
			var at := Vector2(lerpf(reach, -reach, u / 0.34), 0.0) if u < 0.34 else Vector2(lerpf(-reach, reach, k), -8.0 * sin(PI * pow(k, 0.7)))
			if wrong == "statue":
				at = Vector2(-6 + foot * 11, 0)
			var drawn := at * Vector2(-1 if wrong == "mirror" else 1, 1)
			var x := roundf(100 + i * speed + drawn.x) - s.root.x
			_box(s.body, Rect2(x - 3, roundf(drawn.y) - 6, 8, 6), SKIN)
			_line(s.body, Vector2(0, -10), Vector2(x, roundf(drawn.y) - 5), SKIN, 3)
			if named:
				s.points[["foot_l", "foot_r"][foot]] = Vector2(100 + i * speed + (at if lie else drawn).x, 200 + at.y)
		out.append(s)
	return out


func _run_cycle() -> void:
	for named: bool in [false, true]:
		var by := " (feet named)" if named else " (seen in the picture)"
		var f := LookMeasure.facts(runner("", named), 1, ORIGIN, 1.0)
		check(f.feet.slide_px < 1.5 and f.faults.is_empty(), "a right run stands%s: %s" % [by, f.feet])
		f = LookMeasure.facts(runner("half", named), 1, ORIGIN, 1.0)
		check(faults(f) == ["feet_slide"] and f.feet.slide_px > 5.0 and absf(f.feet.with_body - 0.5) < 0.15 and "too short" in f.faults[0].says, "half a step slides half the way%s: %s" % [by, f.feet])
		f = LookMeasure.facts(runner("mirror", named), 1, ORIGIN, 1.0)
		check(faults(f) == ["feet_slide"] and f.feet.slide_px > 14.0 and "wrong way" in f.faults[0].says, "a body drawn the wrong way round is the worst%s: %s" % [by, f.feet])
		f = LookMeasure.facts(runner("statue", named), 1, ORIGIN, 1.0)
		check(faults(f) == ["feet_slide"] and f.feet.slide_px > 90.0 and "glides" in f.faults[0].says, "a statue glides all the way%s: %s" % [by, f.feet])
		f = LookMeasure.facts(runner("fast", named), 1, ORIGIN, 1.0)
		check(faults(f) == ["feet_slide"] and f.feet.with_body < -0.3 and "too long" in f.faults[0].says, "legs too fast run the floor away%s: %s %s" % [by, f.feet, f.faults])


## Feet named where nothing is drawn are not believed.
func _lying_feet() -> void:
	var f := LookMeasure.facts(runner("mirror", true, true), 1, ORIGIN, 1.0)
	check("feet_slide" in faults(f) and f.feet.by == "picture", "the names of the feet say a right run, the picture is turned round: the picture counts: %s" % f.feet)


## Baked pictures that stay for several steps, and a strike that begins with the last picture of the wind-up.
func _pictures() -> void:
	var shots := blow()
	for i in shots.size():
		shots[i].frame = ["a", "b", "b", "c", "c", "c", "c", "c", "c", "c", "d", "d", "d", "d", "d", "d", "a"][i]
	var f := LookMeasure.facts(shots, 1, ORIGIN, 1.0)
	check(f.pictures.different == 3 and f.pictures.strike_early == 1, "three pictures, the strike shows none of its own at first: %s" % [f.pictures])
	check(f.pictures.longest == 6 and "few_pictures" in faults(f) and "strike_early" in faults(f), "the longest stands six steps, and both are named")


## Two blows in a row: each is judged alone.
func _combo() -> void:
	var both := blow()
	both.append_array(blow("no_windup").slice(1))
	var f := LookMeasure.facts(both, 1, ORIGIN, 1.0)
	check(f.blows.size() == 2 and f.steps_of.active == 6, "two blows in a row are measured one by one, their steps added: %s" % f.steps_of)
	check(f.blows[1].contact.step == f.blows[0].contact.step + 16, "the steps are counted on through the second blow: %d and %d" % [f.blows[0].contact.step, f.blows[1].contact.step])
	check(faults(f) == ["no_windup"] and f.faults[0].blow == 2, "only the second one gets the complaint: %s" % [f.faults])


## Somebody hits him while he runs: that freeze is no blow of his.
func _struck() -> void:
	var shots := blow()
	for s in shots:
		s.phase = "loop"
	var f := LookMeasure.facts(shots, 1, ORIGIN, 1.0)
	check(not f.contact.hit and not "thin_sound" in faults(f), "a freeze without a strike of his own is no hit: %s" % f.contact)


## What nobody can know is said so, never guessed as fine.
func _unknown() -> void:
	var shots := blow()
	for s in shots:
		s.points = {"feet": s.root}
		s.smear = null
		s.heard = false
	var f := LookMeasure.facts(shots, 1, ORIGIN, 1.0)
	check(f.smear.is_empty() and f.hidden.blade == null, "no smear and no blade known: nothing is claimed")
	check(f.sounds.at_hit == null and not "thin_sound" in faults(f), "nobody counted sounds: no complaint about silence")
	check(f.not_measured.size() >= 3, "and it is said: %s" % [f.not_measured])
