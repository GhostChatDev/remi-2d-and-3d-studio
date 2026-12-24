class_name RemiClash
extends Node2D
## What flies when Remi's pencil meets a weapon: torn paper, splinters of graphite, flecks of gold. A repel rings: a star of paper with a gold heart along the way the blades slip off.
## A block is dull: dust and crumbs. Pushed back, his heels draw two pencil lines on the ground. The final stroke is one line through the whole picture; it stays, and then it falls apart.
##   var clash := RemiClash.wear(hero, skin)        listens to the signals of a hero with a CmbGuard; the order does not matter
##   clash.calm = true                              no veil, half as much in the air

const PAPER: Color = Color("#fbf3dc")
const SHADE: Color = Color("#d9c79c")
const LEAD: Color = Color("#2b2a30")
const GOLD: Color = Color("#f6b63c")
const EMBER: Color = Color("#e2742a")
const HEAD: float = 0.80                   # so high are his eyes, body heights
const STAR: int = 9                        # steps of the star of a repel
const RING: int = 13
const HEELS: int = 150                     # steps a line of his heels stays on the ground
const LINE: Vector4 = Vector4(3.0, 46.0, 26.0, 1.9)     # the final line: steps until it is drawn, stays, falls apart; half its length in pictures
const SLANT: float = 0.38                  # and how it rises, height for width
const VEIL: float = 0.46                   # how dark the world behind them goes then
const MOST: int = 110

var hero: ActBody
var skin: PntFrogSkin
var tall: float = 240.0
var calm: bool = false
var bits: Array[Dictionary] = []           # shard, fleck, crumb
var stars: Array[Dictionary] = []
var marks: Array[Dictionary] = []          # lines of his heels
var line: Dictionary = {}
var _under: Node2D
var _slides: Array = [null, null]
var _dice := RandomNumberGenerator.new()


static func wear(who: ActBody, its: PntSkin) -> RemiClash:
	var c := RemiClash.new()
	c.hero = who
	c.skin = its as PntFrogSkin
	c.tall = its.tall
	c._dice.seed = 5
	c.top_level = true
	c.z_index = 14
	c._under = Node2D.new()
	c._under.top_level = true
	c._under.z_index = -1
	c._under.draw.connect(c._draw_under)
	c.add_child(c._under)
	who.add_child(c)
	for one: Array in [["repelled", c._repelled], ["guarded", c._guarded], ["guard_broke", c._broke], ["answered", c._answered], ["final_stroke", c._final]]:
		if who.has_signal(one[0]):
			who.connect(one[0], one[1])
	return c


## Which way the blades slip off each other: along the weapon of the other, away from Remi.
func _along(side: String) -> Vector2:
	var way: Vector2 = {"high": Vector2(0.55, -0.85), "low": Vector2(0.85, 0.35), "back": Vector2(0.75, -0.6), "air": Vector2(0.8, -0.5)}.get(side, Vector2(0.45, -0.9))
	return Vector2(way.x * hero.facing, way.y).normalized()


func _repelled(hit: Dictionary, chain: int, at: Vector2) -> void:
	var s: Dictionary = hero.call("state")
	ring(at, _along(s.get("side", "middle")), ActWeight.of(hit.get("weight", 2)), chain, s.get("last", false) and chain > 1)


## A repel. chain makes it brighter, last throws it wide.
func ring(at: Vector2, way: Vector2, weight: int = 2, chain: int = 1, last: bool = false) -> void:
	var much := 0.75 + 0.13 * weight + 0.07 * mini(chain, 5) + (0.45 if last else 0.0)
	var rays: Array = []
	for i in 7 + (4 if last else 0):
		var side := 1.0 if i % 2 == 0 else -1.0       # most of them along the blades, to both ends
		var a := (way * side).angle() + _dice.randfn(0.0, 0.16 if i < 4 else 0.75)
		rays.append([a, _dice.randf_range(0.7, 1.0) * (1.0 if i < 4 else 0.5), _dice.randf_range(0.022, 0.036)])
	if hero != null:                              # his eyes are the best of the picture: rays towards his head stay short
		var head := hero.position + Vector2(0.06 * hero.facing, -HEAD) * tall
		for r: Array in rays:
			if absf(wrapf(float(r[0]) - (head - at).angle(), -PI, PI)) < 0.75:
				r[1] = minf(float(r[1]), at.distance_to(head) * 0.45 / (0.52 * much * tall))
	stars.append({"at": at, "age": -0.6, "rays": rays, "much": much, "way": way, "ring": true})
	var n := int((14 + 5 * weight + (12 if last else 0)) * (0.5 if calm else 1.0))
	for i in n:
		var side := 1.0 if _dice.randf() < 0.68 else -1.0
		var v := (way * side).rotated(_dice.randfn(0.0, 0.34)) * _dice.randf_range(0.018, 0.075) * much
		_bit(["fleck", "shard", "fleck", "splinter"][i % 4], at, v)


func _guarded(hit: Dictionary) -> void:
	var s: Dictionary = hero.call("state")
	var at: Vector2 = s.get("at", hero.middle())
	stars.append({"at": at, "age": -0.6, "rays": [[-0.5, 0.5, 0.03], [2.4, 0.45, 0.03], [1.2, 0.35, 0.03]], "much": 0.55 + 0.1 * ActWeight.of(hit.get("weight", 2)), "way": Vector2(hero.facing, 0), "ring": false})
	for i in 9 if not calm else 4:
		_bit("splinter" if i % 3 else "shard", at, Vector2(-hero.facing * _dice.randf_range(-0.01, 0.03), _dice.randf_range(-0.035, 0.0)))


func _broke() -> void:
	for i in 22 if not calm else 10:
		_bit(["shard", "splinter", "shard"][i % 3], hero.middle() + Vector2(hero.facing * 0.2 * tall, 0), Vector2.from_angle(_dice.randf_range(-PI, 0.2)) * _dice.randf_range(0.015, 0.05))


func _answered(what: String, _foe: Variant, at: Vector2) -> void:
	if what == "grab":
		return
	stars.append({"at": at, "age": -0.6, "rays": [[0.15, 0.9, 0.03], [PI - 0.15, 0.9, 0.03], [-0.7, 0.5, 0.025], [PI + 0.7, 0.5, 0.025]], "much": 0.95, "way": Vector2.RIGHT, "ring": true})
	for i in 14 if not calm else 6:
		_bit(["shard", "splinter", "fleck"][i % 3], at, Vector2.from_angle(_dice.randf_range(-PI, 0.0)) * _dice.randf_range(0.012, 0.045))


func _final(foe: Variant) -> void:
	var at: Vector2 = (foe as ActBody).middle() if is_instance_valid(foe) and foe is ActBody else hero.middle() + Vector2(hero.facing * 0.7 * tall, 0)
	cut(at)


## The line of the final stroke, through this place and through the whole picture.
func cut(at: Vector2) -> void:
	var wide := get_viewport_rect().size.x / maxf(get_global_transform_with_canvas().get_scale().x, 0.01)
	line = {"at": at, "age": -1.0, "way": Vector2(hero.facing, -SLANT).normalized(), "long": wide * LINE.w * 0.5, "bumps": []}
	for i in 160:
		var u := i / 159.0 * TAU
		line.bumps.append(Vector2(sin(u * 2.3 + 1.0) + 0.5 * sin(u * 5.1), 1.0 + 0.10 * sin(u * 6.7) + _dice.randf_range(-0.05, 0.05)))
	for i in 30 if not calm else 12:
		_bit(["shard", "fleck", "fleck", "splinter"][i % 4], at, (line.way as Vector2).rotated(_dice.randfn(0.0, 0.30)) * _dice.randf_range(0.02, 0.10))


func _bit(kind: String, at: Vector2, v: Vector2) -> void:
	if bits.size() >= MOST:
		bits.pop_front()
	bits.append({"kind": kind, "at": at, "v": v * tall, "age": 0.0, "life": _dice.randf_range(20.0, 40.0) * (1.5 if kind == "shard" else 1.0), "turn": _dice.randf_range(-PI, PI), "spin": _dice.randf_range(-0.3, 0.3),
		"size": _dice.randf_range(0.6, 1.2) * tall * {"shard": 0.034, "fleck": 0.013, "splinter": 0.028}[kind], "tone": _dice.randi() % 3, "phase": _dice.randf() * TAU})


func _physics_process(_delta: float) -> void:
	var by := 1.0 if ActStep.running() else 0.30              # while the world holds its breath it still flies, slowly
	for b in bits:
		b.age += by
		b.at += b.v * by
		b.turn += b.spin * by
		if b.kind == "shard":                     # paper stops in the air and rocks down
			b.v = b.v * pow(0.86, by) + Vector2(sin(b.age * 0.22 + b.phase) * 0.0012, 0.0011) * tall * by
		else:
			b.v = b.v * pow(0.93, by) + Vector2(0, 0.0022 * tall) * by
	bits = bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	for s in stars:
		s.age += by if s.age > 1.5 else 0.6
	stars = stars.filter(func(s: Dictionary) -> bool: return s.age < RING)
	_heels()
	if not line.is_empty():
		line.age += 1.0 if ActStep.running() or line.age < LINE.x else 0.5
		if line.age >= LINE.x + LINE.y and not line.has("falls"):
			line["falls"] = true
			for i in 46 if not calm else 16:
				var u := _dice.randf_range(-0.5, 0.5)
				_bit(["shard", "splinter", "fleck"][i % 3], line.at + line.way * line.long * u, Vector2(_dice.randf_range(-0.004, 0.004), _dice.randf_range(-0.006, 0.004)))
		if line.age > LINE.x + LINE.y + LINE.z:
			line = {}
	queue_redraw()
	_under.queue_redraw()


## Pushed back on the ground: each heel draws.
func _heels() -> void:
	var on: bool = ActStep.running() and hero.get("st") in ["guard_hit", "repel"] and hero.get("on_floor") and absf((hero.get("vel") as Vector2).x) > 0.0035 * tall
	if on and skin != null:
		var feet := skin.look_points()
		for i in 2:
			var at := Vector2((feet[["foot_l", "foot_r"][i]] as Vector2).x - hero.facing * 0.05 * tall, hero.position.y + (0.012 if i == 0 else 0.055) * tall)
			if _slides[i] == null:
				_slides[i] = {"way": PackedVector2Array([at]), "age": 0.0, "seed": _dice.randi() % 97}
				marks.append(_slides[i])
				if marks.size() > 12:
					marks.pop_front()
			elif at.distance_to(_slides[i].way[-1]) > 2.0:
				_slides[i].way = _add(_slides[i].way, at)
				if _dice.randf() < 0.45:
					_bit("splinter", at, Vector2(-hero.facing * _dice.randf_range(0.0, 0.012), _dice.randf_range(-0.018, -0.006)))
	else:
		_slides = [null, null]
	if ActStep.running():
		for m in marks:
			m.age += 1.0
		marks = marks.filter(func(m: Dictionary) -> bool: return m.age < HEELS)


static func _add(way: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	if way[-1] != at:
		way.append(at)
	return way


func _draw() -> void:
	for s in stars:
		if s.age >= 0.0:                          # a blow lands after he is drawn in that step: the star waits for the picture in which wood meets blade
			_star(s)
	for b in bits:
		_flies(b)
	if not line.is_empty():
		_line(self, true)


## Behind them: the veil of the final stroke. On the ground: the lines of his heels.
func _draw_under() -> void:
	for m in marks:
		var way: PackedVector2Array = m.way
		if way.size() < 2:
			continue
		var a := 0.85 * (1.0 - smoothstep(HEELS * 0.5, float(HEELS), m.age))
		for pass_ in 3:                           # a soft pencil: three strokes that do not quite meet
			for i in way.size() - 1:
				var grain := 0.5 + 0.5 * sin((way[i].x + m.seed) * (0.7 + 0.31 * pass_))
				_under.draw_line(way[i] + Vector2(0, pass_ * 1.6 - 1.6), way[i + 1] + Vector2(0, pass_ * 1.6 - 1.6), Color(LEAD, a * (0.35 + 0.5 * grain)), 0.0085 * tall, true)
	if not line.is_empty() and not calm:
		var much := smoothstep(0.0, 3.0, line.age) * (1.0 - smoothstep(LINE.x + LINE.y * 0.55, LINE.x + LINE.y, line.age))
		var r := get_viewport_transform().affine_inverse() * get_viewport_rect()
		_under.draw_rect(r.grow(80), Color(0.10, 0.09, 0.13, VEIL * much))
	if not line.is_empty():
		_line(_under, false)


func _star(s: Dictionary) -> void:
	var t: float = s.age / STAR
	var big: float = s.much * tall
	if t < 1.0:
		var out := 1.0 - pow(1.0 - minf(t * 2.2 + 0.28, 1.0), 2.0)
		var thin := 1.0 - smoothstep(0.35, 1.0, t)
		for layer in 3:                           # graphite edge, gold, paper
			var tone: Color = [LEAD, GOLD if s.ring else SHADE, PAPER][layer]
			var wide: float = [1.75, 1.25, 0.72][layer]
			for r: Array in s.rays:
				var d := Vector2.from_angle(r[0])
				var o := d.orthogonal() * float(r[2]) * big * wide * thin
				var far: Vector2 = d * float(r[1]) * 0.52 * big * out * [1.03, 1.0, 0.88][layer]
				var near: Vector2 = d * 0.52 * big * float(r[1]) * maxf(t - 0.35, 0.0) * 1.2
				if o.length() > 0.4 and near.length() < far.length() * 0.9:
					var mid := near.lerp(far, 0.30)
					draw_colored_polygon(PackedVector2Array([s.at + near, s.at + mid + o, s.at + far, s.at + mid - o]), Color(tone, 0.95))
		if t < 0.6:
			var hub := 0.075 * big * (1.0 - t)
			draw_colored_polygon(_blob(s.at, hub * 1.35, s.much), GOLD if s.ring else SHADE)
			draw_colored_polygon(_blob(s.at, hub, s.much + 1.0), PAPER)
	if s.ring:                                    # a thin line of gold runs out, broken like a drawn one
		var u: float = s.age / RING
		var r_ := (0.10 + 0.42 * (1.0 - pow(1.0 - u, 2.6))) * big
		var a := 1.0 - smoothstep(0.35, 1.0, u)
		for i in 5:
			var from := (s.way as Vector2).angle() + i * TAU / 5.0 + 0.2
			draw_arc(s.at, r_ * (1.0 + 0.03 * sin(i * 2.7)), from, from + 0.85, 12, Color(LEAD, a * 0.7), 0.018 * big * (1.0 - u) + 2.0, true)
			draw_arc(s.at, r_ * (1.0 + 0.03 * sin(i * 2.7)), from, from + 0.85, 12, Color(GOLD, a), 0.011 * big * (1.0 - u) + 0.8, true)


static func _blob(at: Vector2, r: float, of_seed: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 11:
		var a := TAU * i / 11.0
		out.append(at + Vector2.from_angle(a) * r * (1.0 + 0.22 * sin(i * 4.1 + of_seed * 9.0)))
	return out


func _flies(b: Dictionary) -> void:
	var left := 1.0 - smoothstep(0.65, 1.0, b.age / b.life)
	var d := Vector2.from_angle(b.turn)
	var o := d.orthogonal()
	var s: float = b.size
	match b.kind:
		"shard":                                  # a torn corner of paper that turns in the air
			var flat := absf(cos(b.age * 0.21 + b.phase)) * 0.8 + 0.2
			var c := PackedVector2Array([b.at + d * s, b.at + o * s * 0.6 * flat + d * s * 0.1, b.at - d * s * 0.8 + o * s * 0.25 * flat, b.at - o * s * 0.55 * flat])
			draw_polyline(c + PackedVector2Array([c[0]]), Color(LEAD, 0.55 * left), 1.6, true)
			draw_colored_polygon(c, Color(PAPER if b.tone else SHADE, left))
		"splinter":
			draw_line(b.at - d * s * 0.5, b.at + d * s * 0.5, Color(LEAD, left), 0.011 * tall, true)
			draw_line(b.at - d * s * 0.3, b.at + d * s * 0.35, Color(0.55, 0.54, 0.60, 0.8 * left), 0.004 * tall, true)
		_:                                        # gold: a drop that is long while it is fast
			var v: Vector2 = b.v
			var tail := v.limit_length(0.075 * tall) * 1.5
			draw_line(b.at - tail, b.at, Color(EMBER, 0.75 * left), s * 0.9, true)
			draw_line(b.at - tail * 0.5, b.at, Color(GOLD, left), s * 0.75, true)
			draw_circle(b.at, s * 0.5, Color(PAPER if b.age < 6.0 else GOLD, left))


## Drawn from his back to the edge of the picture in three steps; a ribbon of paper with a graphite edge and gold in it. It goes behind him, and before the one it cuts.
func _line(on: Node2D, ahead: bool) -> void:
	var edge := hero.position.x + hero.facing * 0.46 * tall
	var u := clampf(line.age / LINE.x, 0.0, 1.0)
	var goes: float = clampf((line.age - LINE.x - LINE.y) / LINE.z, 0.0, 1.0)
	var way: Vector2 = line.way
	var o := way.orthogonal()
	var n := (line.bumps as Array).size()
	var breathes := 1.0 - 0.45 * smoothstep(LINE.x, LINE.x + 10.0, line.age)
	for layer in 3:
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for i in n:
			var at := i / float(n - 1)
			if at > u + 0.001:
				break
			var b: Vector2 = line.bumps[i]
			var mid: Vector2 = line.at + way * line.long * (at - 0.5) + o * b.x * 0.004 * tall
			if ((mid.x - edge) * hero.facing > 0.0) != ahead:
				continue
			var wide: float = tall * (0.012 + 0.036 * pow(sin(PI * clampf(at * 0.94 + 0.03, 0.0, 1.0)), 2.0)) * b.y * breathes * [1.45, 0.95, 0.50][layer] * (1.0 - smoothstep(0.0, 0.7, goes + 0.25 * goes * b.x))
			up.append(mid + o * wide)
			down.append(mid - o * wide * 0.8)
		if up.size() < 2 or goes >= 0.7:
			continue
		down.reverse()
		for k in up.size() - 1:                   # strip by strip, so it can be as thin as it likes
			var m := up.size()
			var quad := PackedVector2Array([up[k], up[k + 1], down[m - 2 - k], down[m - 1 - k]])
			if up[k].distance_to(down[m - 1 - k]) > 0.3 and up[k + 1].distance_to(down[m - 2 - k]) > 0.3:
				on.draw_colored_polygon(quad, Color([LEAD, GOLD, PAPER][layer], 1.0 - goes))
