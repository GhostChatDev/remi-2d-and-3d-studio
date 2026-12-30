class_name TduFx
extends Node2D
## What the five throw: ink, water and ice, coins, stolen flame, cold light. All of it is strokes of one brush (tdu_stroke.gdshader), each matter with its own colours and its own way to move.
## Only picture: where a shot is and whom it hits the rules say.

class Stroke:
	var line: PackedVector2Array
	var wide: float
	var colour: Color
	var age: int = 0
	var lives: int = 16
	var opens: int = 4                 # steps until all of it is there
	var v: Vector2 = Vector2.ZERO
	var shape: Vector3 = Vector3(0.12, 1.0, 0.10)       # its breadth at the beginning, in the middle, at the head
	var light: bool = false


class Bit:
	var at: Vector2
	var v: Vector2
	var turn: float = 0.0
	var spin: float = 0.0
	var size: float = 6.0
	var colour: Color
	var age: int = 0
	var lives: int = 26
	var fall: float = 0.5
	var ice: bool = false


## matter -> [paint, light, dark]
const MATTER: Dictionary = {
	"ink": [Color("f4852a"), Color("ffd9a0"), Color("2c2a38")], "water": [Color("22b4c4"), Color("d2fbff"), Color("12506e")], "ice": [Color("9fe6f7"), Color("ffffff"), Color("2f7fa8")],
	"coin": [Color("e8a63a"), Color("fff0b0"), Color("6e3d1c")], "flame": [Color("5fb4ff"), Color("eaf8ff"), Color("20407e")], "bait": [Color("8ceeff"), Color("ffffff"), Color("23465e")]}
const SPLAT: int = 15                  ## steps a burst of paint is seen; it goes on while the world stands still
const WARM := Color("ffd27a")

var paint := Node2D.new()              # strokes of paint
var light := Node2D.new()              # strokes that shine
var behind := Node2D.new()            # ice that stands behind the two
var shade := Node2D.new()              # the place goes dark behind a finishing move
var dark: float = 0.0
var blaze: int = 0                     # steps in which the world is one colour of paint and both stand black before it: the last blow of a finishing move
var blaze_in: Color
var burst := Node2D.new()              # the burst of a blow, behind the two: whoever is hit stands dark before it
var rope: Array = []                   # [from, to]: the line of light on which the fisher has his catch
var things := Node2D.new()             # coins, shards, drops
var strokes: Array[Stroke] = []
var bits: Array[Bit] = []
var fighters: Array[TduFighter] = []
var sim: TduFight
var clock: int = 0
var spikes: Array[Dictionary] = []     # ice that stands on the ground: at, high, lean, age
var beams: Array[Dictionary] = []      # light that falls from above: x, age, colour, wide
var stars: Array[Dictionary] = []      # metal on metal: at, age, big
var splats: Array[Dictionary] = []     # a blow that lands: at, way, age, big, colour, rays [[angle, length, breadth]]
var dents: Array[Dictionary] = []      # cracks in the planks: at, lines, age
var _trail: Array = [[], []]           # the way of the hand of whoever has no weapon
var _last: Array = [[], []]
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	z_index = 20
	for n: Array in [[burst, 0.0], [paint, 0.0], [light, 1.0]]:
		var m := ShaderMaterial.new()
		m.shader = preload("tdu_stroke.gdshader")
		m.set_shader_parameter("glow", n[1])
		(n[0] as Node2D).material = m
	behind.z_as_relative = false
	behind.z_index = -1
	add_child(behind)
	shade.z_as_relative = false
	shade.z_index = -2
	add_child(shade)
	shade.draw.connect(func() -> void:
		if blaze > 0:
			shade.draw_rect(Rect2(fighters[0].stage_x - 6000.0, fighters[0].floor_y - 4000.0, 12000.0, 6000.0), blaze_in)
		elif dark > 0.0:
			shade.draw_rect(Rect2(fighters[0].stage_x - 6000.0, fighters[0].floor_y - 4000.0, 12000.0, 6000.0), Color("0d0c18", dark)))
	burst.z_as_relative = false
	burst.z_index = -1                       # just behind the fighters, before the place
	add_child(burst)
	burst.draw.connect(func() -> void:
		for o in splats:
			_splat(burst, o, 1.0))
	add_child(paint)
	add_child(things)
	add_child(light)
	paint.draw.connect(func() -> void: _paint(paint, false))
	light.draw.connect(func() -> void: _paint(light, true))
	things.draw.connect(_paint_things)
	behind.draw.connect(func() -> void:
		_paint_ice(behind, true)
		for o in dents:
			for line: PackedVector2Array in o.lines:
				var n := clampi(int(o.age) + 2, 2, line.size())
				behind.draw_set_transform(o.at)
				behind.draw_polyline(line.slice(0, n), Color("1a141c", 0.85), 6.0, true)
				behind.draw_polyline(line.slice(0, n), Color("ffd9a0", 0.25), 1.6, true)
		behind.draw_set_transform(Vector2.ZERO)
		_paint_stars(behind, false))


func matter_of(f: TduFighter) -> Array:
	return MATTER[f.one.matter]


# --- what a blow begins ---------------------------------------------------------------------------------------------------------------------------

## In the step in which a skill lands. fx: the word of its entry in tdu_book.gd.
func skill(f: TduFighter, entry: Dictionary) -> void:
	var c := matter_of(f)
	var way := float(f.facing)
	var foot := f.position
	var far: float = float(entry.box[1]) * TduBook.PX
	match entry.get("fx", ""):
		"shot":
			drops(f.tip(), Vector2(way * 9.0, -3.0), 10, c[0])
		"ring":
			for k in 3:
				_round(foot + Vector2(0, -f.size.y * (0.30 + 0.16 * k)), far * (1.0 - 0.13 * k), 0.24, way, c[k % 2], 46.0 - 11.0 * k, 17 + 2 * k, k * 0.7)
			drops(foot + Vector2(way * far * 0.6, -60), Vector2(way * 12, -7), 16, c[0])
		"pillar":
			for k in 4:
				_rises(foot + Vector2(way * (70.0 + 34.0 * k), 0), float(entry.box[3]) * TduBook.PX * (1.0 - 0.12 * k), way * (24.0 - 16.0 * k), c[k % 2], 54.0 - 8.0 * k, 20 + 2 * k)
			drops(foot + Vector2(way * 110, -40), Vector2(way * 3, -19), 22, c[0])
		"ice":
			for k in 7:
				var x := foot.x + way * (90.0 + k * far * 0.13)
				spikes.append({"at": Vector2(x, foot.y - 78.0 - 9.0 * sin(k * 2.1)), "high": 150.0 - 13.0 * k, "lean": way * 1.5, "age": -k, "lives": 28})
			_line(foot + Vector2(way * 40, -92), foot + Vector2(way * (far + 60.0), -100), 44.0, MATTER.ice[1], 13)
		"cross":
			var o := fighters[1 - f.body.who].position + Vector2(0, -130)
			for s: float in [1.0, -1.0]:
				_line(o + Vector2(-270.0 * way, -210.0 * s), o + Vector2(290.0 * way, 220.0 * s), 92.0, MATTER.ink[2], 40, 5 if s > 0.0 else 9)
				_line(o + Vector2(-250.0 * way, -196.0 * s), o + Vector2(270.0 * way, 204.0 * s), 44.0, c[0], 34, 6 if s > 0.0 else 10)
			drops(o, Vector2(way * 10, -8), 34, MATTER.ink[2])
			drops(o, Vector2(way * 12, -10), 20, c[0])
		"river":
			for k in 3:
				_line(foot + Vector2(-way * 60, -18.0 - 30.0 * k), foot + Vector2(way * far, -30.0 - 44.0 * k), 84.0 - 20.0 * k, c[k % 2], 34 + 4 * k, 9)
			for k in 13:
				spikes.append({"at": Vector2(foot.x + way * (130.0 + k * far * 0.075), foot.y + 6.0), "high": 150.0 + 170.0 * absf(sin(k * 1.9)) if k % 2 == 0 else 60.0 + 40.0 * absf(sin(k * 1.3)), "far": k % 2 == 0, "lean": way * (0.22 + 0.16 * sin(k * 3.1)), "age": -4 - k, "lives": 64})
			drops(foot + Vector2(way * far * 0.5, -60), Vector2(way * 9, -15), 40, c[1])
		"quake":
			for k in 3:
				_line(foot + Vector2(way * 40, -4.0 - 12.0 * k), foot + Vector2(way * far, -8.0 - 34.0 * k), 58.0 - 14.0 * k, c[k % 2], 30, 8)
			for k in 6:
				_rises(foot + Vector2(way * (120.0 + k * far * 0.14), 0), 190.0 - 16.0 * k, way * 26.0, c[0] if k % 2 == 0 else c[2], 40.0, 22 + k)
			drops(foot + Vector2(way * 130, -20), Vector2(way * 10, -17), 34, c[0])
		"pillars":
			for k in 3:
				beams.append({"x": foot.x + way * far * (0.24 + 0.30 * k), "y": foot.y, "age": -k * 5, "colour": c[0], "wide": 78.0})
			_round(foot + Vector2(0, -20), far * 0.9, 0.10, way, c[1], 40.0, 24, 0.0)


## A drawn stroke of light behind the point of any blow, once, over the whole arc.
func swing(f: TduFighter, weight: int) -> void:
	if f.fig_is_person() and not f.one.get("hand", false):
		return
	if f.one.get("hand", false):
		drops(f.tip(), Vector2(f.facing * 7.0, -2.0), 5 + 3 * weight, MATTER.water[1])


## The air gives way under a second jump.
func puff_ring(at: Vector2) -> void:
	_round(at + Vector2(0, 6), 70.0, 0.22, 1.0, Color("e8f2ff"), 16.0, 15, 0.0)


func clash(at: Vector2, big: float) -> void:
	stars.append({"at": at, "age": 0, "big": big})
	for i in 14 + int(big * 8.0):
		var b := Bit.new()
		b.at = at
		b.v = Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(6.0, 19.0) * big + Vector2(0, -4)
		b.size = _dice.randf_range(2.4, 5.0)
		b.colour = [Color("ffffff"), Color("cfeeff"), WARM][i % 3]
		b.lives = _dice.randi_range(14, 30)
		b.fall = 0.75
		bits.append(b)


## A blow that LANDS, and nothing else looks like it: a burst of the paint of whoever struck, dark round it and white within, longest the way he is pushed.
func splat(at: Vector2, push: Vector2, weight: int, by: TduFighter) -> void:
	var big: float = [0.0, 0.88, 1.05, 1.3, 1.65][clampi(weight, 1, 4)]
	var rays := []
	var many := 8 + weight
	for i in many:
		var a := push.angle() + TAU * (i + _dice.randf_range(-0.25, 0.25)) / many
		var ahead := cos(a - push.angle())
		rays.append([a, 150.0 * big * (0.62 + 0.75 * maxf(ahead, 0.0) + 0.18 * absf(ahead)) * (0.68 if i % 2 == 1 else 1.0) * _dice.randf_range(0.85, 1.15), 40.0 * big * _dice.randf_range(0.8, 1.15)])
	splats.append({"at": at, "age": 0, "big": big, "colour": matter_of(by)[0], "rays": rays})
	drops(at, push * (9.0 + 3.0 * weight), 7 + 6 * weight, matter_of(by)[0])


## His stroke, up to the place where it hits.
func reaches(f: TduFighter) -> void:
	_hands(f)


func drops(at: Vector2, push: Vector2, many: int, colour: Color) -> void:
	for i in many / (2 if ActJuice.calm else 1):
		var b := Bit.new()
		b.at = at + Vector2(_dice.randf_range(-22, 22), _dice.randf_range(-22, 22))
		b.v = push * _dice.randf_range(0.35, 1.25) + Vector2(_dice.randf_range(-5, 5), _dice.randf_range(-6, 3))
		b.size = _dice.randf_range(4.0, 11.0)
		b.colour = colour.lightened(_dice.randf_range(-0.12, 0.25))
		b.lives = _dice.randi_range(20, 40)
		b.fall = 0.62
		bits.append(b)


## The planks crack where somebody comes down on them: they stay for the round.
func cracks(at: Vector2, big: float) -> void:
	var lines: Array = []
	for i in 9:
		var out := Vector2.from_angle(PI * (i + 0.5) / 9.0 * 2.0) * Vector2(1.0, 0.16)
		var line := PackedVector2Array([Vector2.ZERO])
		for k in 3:
			line.append(line[-1] + (out * _dice.randf_range(24, 58) + Vector2(_dice.randf_range(-9, 9), _dice.randf_range(-3, 3))) * big)
		lines.append(line)
	dents.append({"at": at + Vector2(0, 7), "lines": lines, "age": 0})


func shards(at: Vector2, push: Vector2, many: int) -> void:
	for i in many:
		var b := Bit.new()
		b.at = at + Vector2(_dice.randf_range(-40, 40), _dice.randf_range(-60, 40))
		b.v = push * _dice.randf_range(0.4, 1.3) + Vector2(_dice.randf_range(-6, 6), _dice.randf_range(-9, 1))
		b.size = _dice.randf_range(9.0, 24.0)
		b.colour = MATTER.ice[0]
		b.turn = _dice.randf_range(0, TAU)
		b.spin = _dice.randf_range(-0.3, 0.3)
		b.lives = _dice.randi_range(26, 46)
		b.fall = 0.7
		b.ice = true
		bits.append(b)


func _line(a: Vector2, b: Vector2, wide: float, colour: Color, lives: int, opens: int = 4, shines: bool = false) -> void:
	var s := Stroke.new()
	var side := (b - a).orthogonal().normalized() * a.distance_to(b) * 0.05
	for i in 13:
		var u := i / 12.0
		s.line.append(a.lerp(b, u) + side * sin(PI * u))
	s.wide = wide
	s.colour = colour
	s.lives = lives
	s.opens = opens
	s.light = shines
	strokes.append(s)


func _round(at: Vector2, r: float, flat: float, way: float, colour: Color, wide: float, lives: int, from: float) -> void:
	var s := Stroke.new()
	for i in 25:
		var a := from + i / 24.0 * 5.4
		s.line.append(at + Vector2(-cos(a) * way * r, sin(a) * r * flat))
	s.wide = wide
	s.colour = colour
	s.lives = lives
	s.opens = 7
	strokes.append(s)


func _rises(foot: Vector2, high: float, lean: float, colour: Color, wide: float, lives: int) -> void:
	var s := Stroke.new()
	for i in 14:
		var u := i / 13.0
		s.line.append(foot + Vector2(lean * u * 2.0 + sin(u * 7.0 + foot.x) * 20.0 * u, -high * u))
	s.wide = wide
	s.colour = colour
	s.lives = lives
	s.opens = 6
	s.shape = Vector3(0.9, 1.0, 0.08)
	strokes.append(s)


# --- each step ------------------------------------------------------------------------------------------------------------------------------------

func step(running: bool) -> void:
	if running:
		clock += 1
		for s in strokes:
			s.age += 1
		strokes = strokes.filter(func(s: Stroke) -> bool: return s.age < s.lives)
		for b in bits:
			b.age += 1
			b.v.y += b.fall
			b.v *= 0.97
			b.at += b.v
			b.turn += b.spin
		bits = bits.filter(func(b: Bit) -> bool: return b.age < b.lives)
		for list: Array[Dictionary] in [spikes, beams]:
			for one in list:
				one.age += 1
		for one in dents:
			one.age += 1
		if sim.phase_id == FightSim.INTRO:
			dents.clear()
		for one in spikes:
			if one.age == int(one.lives) - 1:
				shards(one.at + Vector2(0, -one.high * 0.4), Vector2(0, -2), 2)
		spikes = spikes.filter(func(o: Dictionary) -> bool: return o.age < o.lives)
		beams = beams.filter(func(o: Dictionary) -> bool: return o.age < 34)
		for shot in sim.shots:
			if clock % 2 == 0:
				var f := fighters[shot.who]
				drops(f.at(shot.x, shot.y), Vector2(-signf(shot.speed) * 2.0, -2.0), 1, matter_of(f)[clock / 2 % 2])
		for f in fighters:
			_hands(f)
	else:                                      # a stroke is thrown in the moment of the blow, not after the stillness
		for s in strokes:
			if s.age < s.opens:
				s.age += 1
	for one in stars:                          # these go on while the world stands still: the blow is seen
		one.age += 1
	stars = stars.filter(func(o: Dictionary) -> bool: return o.age < 17)
	for one in splats:
		one.age += 1
	splats = splats.filter(func(o: Dictionary) -> bool: return o.age < SPLAT)
	paint.queue_redraw()
	burst.queue_redraw()
	var goal := TduEnds.dark(fighters[sim.finish_by].id, fighters[sim.finish_by].body.t) if sim.finish_by >= 0 else 0.0
	dark = goal if sim.finish_by >= 0 else maxf(dark - 0.05, 0.0)
	if blaze > 0:
		blaze -= 1
		for f in fighters:
			f.skin_.tone(Color("120e1c") if blaze > 0 else Color.WHITE)
	shade.queue_redraw()
	light.queue_redraw()
	things.queue_redraw()
	behind.queue_redraw()


## The stroke of water or ice behind Nerin's blade: the whole bow at once, from the drawn way of her hand. It stays where it was painted and dries slowly.
func _hands(f: TduFighter) -> void:
	var m := f.skin_.moves
	if f.one.matter == "ink":
		_pencil(f)
		return
	if not f.one.get("hand", false) or m.smear <= 0.0 or m.blow == "":
		_trail[f.body.who] = []
		return
	var was: Array = _trail[f.body.who]
	if was.is_empty() or was[0] != m.blow or was[1].age > 14:
		_dries(_last[f.body.who])
		var s := Stroke.new()
		s.colour = _carries(f)[0]
		s.wide = 64.0
		s.lives = 24
		s.opens = 1
		s.shape = Vector3(0.05, 1.0, 0.5)
		var t := Stroke.new()
		t.colour = _carries(f)[1]
		t.wide = 26.0
		t.lives = 20
		t.opens = 1
		t.shape = s.shape
		strokes.append_array([s, t])
		was = [m.blow, s, t]
		_trail[f.body.who] = was
		_last[f.body.who] = was
	if was[1].age < 7:
		var line := _soft(smooth_line(f.hand_way(0.26, clampf(m.smear, 0.2 if f.body.contact == 0 else 1.0, 1.5), 12)))
		was[1].line = line
		was[2].line = line


## A new stroke begins: the last one of the same hand dries at once, so two never stand in each other's way.
func _dries(was: Array) -> void:
	for i in range(1, mini(was.size(), 3)):
		was[i].age = maxi(was[i].age, was[i].lives - 6)


## Without the corners between two steps; both ends stay.
func _soft(line: PackedVector2Array) -> PackedVector2Array:
	for turn in 14:
		var was := line.duplicate()
		for i in range(1, line.size() - 1):
			line[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	return line


## The ink that Remi's pencil leaves: from step to step round his hand.
func _pencil(f: TduFighter) -> void:
	var m := f.skin_.moves
	var i := f.body.who
	if m.smear <= 0.0 or m.blow == "" or f.body.state != FightBody.State.ATTACK:
		_trail[i] = []
		return
	var was: Array = _trail[i]
	if was.is_empty() or was[0] != f.body.move_id:
		var s := Stroke.new()
		s.colour = MATTER.ink[2]
		s.wide = 62.0
		s.lives = 21
		var t := Stroke.new()
		t.colour = MATTER.ink[0]
		t.wide = 36.0
		t.lives = 24
		for one: Stroke in [s, t]:
			one.opens = 1
			one.shape = Vector3(0.05, 1.0, 0.45)
		was = [f.body.move_id, s, t, []]
		_trail[i] = was
		_dries(_last[i])
		_last[i] = was
		strokes.append_array([s, t])
	if was[1].age < 8:
		var hold: Vector2 = f.hand()[0]
		var arm := f.tip() - hold
		was[3].append([hold, arm.angle(), arm.length()])
		var line := _soft(smooth_line(was[3]))
		if line.size() > 1 and line[0].distance_to(line[-1]) < 90.0:       # a thrust goes there and back on one line: that is no bow
			line = PackedVector2Array()
		was[1].line = line
		was[2].line = line


## The hand moves and turns: between two steps the point goes round it, not straight across.
static func smooth_line(way: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in way.size() - 1:
		for k in 6:
			var u := k / 6.0
			out.append((way[i][0] as Vector2).lerp(way[i + 1][0], u) + Vector2.from_angle(lerp_angle(way[i][1], way[i + 1][1], u)) * way[i][2])
	if not way.is_empty():
		out.append((way[-1][0] as Vector2) + Vector2.from_angle(way[-1][1]) * way[-1][2])
	return out


# --- painting -------------------------------------------------------------------------------------------------------------------------------------

func _paint(on: Node2D, shines: bool) -> void:
	for s in strokes:
		if s.light == shines:
			var opened := clampf((s.age + 1.0) / s.opens, 0.0, 1.0)
			var left := 1.0 - smoothstep(0.35, 1.0, float(s.age) / s.lives)
			_strip(on, s.line, s.wide, Color(s.colour, left), s.shape, opened)
	if shines:
		for o in stars:
			_star(on, o)
		for o in beams:
			_beam(on, o)
		return
	for shot in sim.shots if sim != null else []:
		_shot(on, shot)
	for f in fighters:
		if f.one.get("hand", false):
			_water_blade(on, f)
	for o in splats:
		_splat(on, o, 0.36)


## A ribbon with the UVs that the brush needs. part: how much of it is drawn yet.
static func _strip(on: CanvasItem, line: PackedVector2Array, wide: float, colour: Color, shape: Vector3, part: float) -> void:
	var n := line.size()
	var last := maxi(roundi((n - 1) * part), 1)
	if n < 2 or colour.a <= 0.02:
		return
	var was_l := Vector2.ZERO
	var was_r := Vector2.ZERO
	for i in last + 1:
		var u := float(i) / last
		var along := line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]
		if along.length_squared() < 0.01:
			along = Vector2.RIGHT
		var w := wide * 0.5 * (lerpf(shape.x, shape.y, smoothstep(0.0, 0.62, u)) if u < 0.72 else lerpf(shape.y, shape.z, smoothstep(0.72, 1.0, u)))
		var side := along.orthogonal().normalized() * w
		var l := line[i] + side
		var r := line[i] - side
		if i > 0:
			var before := float(i - 1) / last
			on.draw_primitive([was_l, l, r], [colour, colour, colour], [Vector2(before, 0), Vector2(u, 0), Vector2(u, 1)])
			on.draw_primitive([was_l, r, was_r], [colour, colour, colour], [Vector2(before, 0), Vector2(u, 1), Vector2(before, 1)])
		was_l = l
		was_r = r


func _shot(on: Node2D, shot: FightShot) -> void:
	var f := fighters[shot.who]
	var at := f.at(shot.x, shot.y)
	var way := signf(shot.speed)
	var c := matter_of(f)
	var m: FightMove = f.body.data.moves[shot.move_id]
	var r := m.shot_size * TduBook.PX * 1.7
	match str(f.one.matter):
		"ink":                                 # a stroke that writes itself through the air
			for k in 2:
				var line := PackedVector2Array()
				for i in 16:
					var u := i / 15.0
					line.append(at + Vector2(-way * (1.0 - u) * r * 3.4, sin(u * 8.0 - clock * 0.45 + k * 0.5) * r * 0.36 * (1.1 - u) + k * 14.0))
				_strip(on, line, r * (0.95 - 0.45 * k), Color(MATTER.ink[2] if k == 0 else c[0], 1.0), Vector3(0.05, 0.9, 0.30), 1.0)
		"water":                               # a wave that curls over
			for k in 3:
				var line := PackedVector2Array()
				for i in 18:
					var u := i / 17.0
					var a := lerpf(0.2, 4.3, clampf((u - 0.45) / 0.55, 0.0, 1.0))
					var foot := Vector2(-way * (0.45 - u) * r * 4.2, r * 0.62) if u < 0.45 else Vector2(way * sin(a) * r * 0.80, r * 0.62 - (1.0 - cos(a)) * r * 0.86)
					line.append(at + foot * (1.0 - 0.17 * k) + Vector2(way * 6.0 * k, sin(clock * 0.3 + i) * 3.0))
				_strip(on, line, r * (0.86 - 0.24 * k), Color(c[[2, 0, 1][k]], 1.0), Vector3(0.05, 1.0, 0.25), 1.0)
		_:
			var line := PackedVector2Array()
			for i in 12:
				var u := i / 11.0
				line.append(at + Vector2(-way * (1.0 - u) * r * 2.6, sin(u * 6.0 - clock * 0.5) * r * 0.22 * (1.0 - u)))
			_strip(on, line, r * 1.1, Color(c[2], 0.8), Vector3(0.04, 0.75, 0.75), 1.0)
			_strip(on, line, r * 0.72, Color(c[0], 1.0), Vector3(0.04, 0.8, 0.85), 1.0)


## Hand, blade and trail are of one matter: ice for the ice skills, water for all others.
func _carries(f: TduFighter) -> Array:
	return MATTER.ice if f.body.state == FightBody.State.ATTACK and f.body.move().id in ["nerin_lance", "nerin_great"] else MATTER.water


## The blade that she holds only while she strikes or guards: always straight, one piece with her forearm.
func _water_blade(on: Node2D, f: TduFighter) -> void:
	var b := f.body
	var strikes := b.state == FightBody.State.ATTACK or f.in_finish() and b.state == FightBody.State.HOLD
	var guards := sim.guards[b.who] == 1 or b.state == FightBody.State.BLOCK
	if not strikes and not guards:
		return
	var h := f.hand()
	var long := f.size.y * (0.50 if strikes else 0.40)
	if strikes and b.state == FightBody.State.ATTACK:
		long *= clampf(b.t / 5.0, 0.15, 1.0)
	var line := PackedVector2Array()
	for i in 7:
		line.append(h[0] - h[1] * 10.0 + h[1] * (long + 10.0) * i / 6.0)
	var c := _carries(f)
	_strip(on, line, 40.0, Color(c[2], 1.0), Vector3(0.6, 1.0, 0.05), 1.0)
	_strip(on, line, 25.0, Color(c[0], 1.0), Vector3(0.6, 1.0, 0.05), 1.0)


## Three steps to its full size, some steps there, then it opens from within and is gone.
func _splat(on: Node2D, o: Dictionary, part: float) -> void:
	var u := float(o.age) / SPLAT
	var grows := 0.55 + 0.45 * smoothstep(0.0, 3.0, o.age)
	var opens := smoothstep(0.42 if part > 0.9 else 0.2, 1.0, u)
	for layer: Array in [[1.0, 1.55, MATTER.ink[2]], [0.93, 1.05, o.colour], [0.62, 0.66, Color("fffaf0")]]:
		for ray: Array in o.rays:
			var way := Vector2.from_angle(ray[0])
			var line := PackedVector2Array()
			for n in 6:
				line.append(o.at + way * ray[1] * part * grows * lerpf(opens * 1.05, layer[0], n / 5.0))
			if opens * 1.05 < layer[0]:
				_strip(on, line, ray[2] * sqrt(part) * layer[1] * (1.0 - opens * 0.7), Color(layer[2], 1.0), Vector3(1.0, 0.8, 0.03), 1.0)


func _star(on: Node2D, o: Dictionary) -> void:
	var k := float(o.age) / 17.0
	var long: float = (150.0 * o.big) * (1.0 - k * k * 0.5)
	for i in 8:
		var a := i * TAU / 8.0 + 0.22
		var way := Vector2.from_angle(a)
		var far := long * (1.0 if i % 4 == 0 else 0.42 if i % 2 == 1 else 0.68)
		var line := PackedVector2Array()
		for n in 6:
			line.append(o.at + way * far * lerpf(k * 0.7, 1.0, n / 5.0))
		_strip(on, line, 30.0 * o.big * (1.0 - k), Color([Color.WHITE, Color("bfe8ff")][i % 2], 1.0 - k * 0.6), Vector3(1.0, 0.7, 0.03), 1.0)
	var ring := PackedVector2Array()
	for i in 25:
		ring.append(o.at + Vector2.from_angle(i / 24.0 * TAU) * (20.0 + 95.0 * o.big * (1.0 - pow(1.0 - k, 3.0))))
	_strip(on, ring, 26.0 * (1.0 - k) + 4.0, Color(Color("e8f8ff"), 1.0 - k), Vector3.ONE, 1.0)


func _beam(on: Node2D, o: Dictionary) -> void:
	if o.age < 0:
		return
	var k := float(o.age) / 34.0
	var top := Vector2(o.x, o.y - 900.0)
	var line := PackedVector2Array()
	for i in 9:
		line.append(top.lerp(Vector2(o.x, o.y + 8.0), i / 8.0))
	var opened := clampf((o.age + 1.0) / 4.0, 0.0, 1.0)
	_strip(on, line, o.wide * 1.7 * (1.0 - k * 0.6), Color(o.colour, 0.85 * (1.0 - k)), Vector3(0.6, 1.0, 1.1), opened)
	_strip(on, line, o.wide * 0.7 * (1.0 - k), Color(Color.WHITE, 1.0 - k), Vector3(0.6, 1.0, 1.1), opened)


func _paint_things() -> void:
	if sim.finish_by >= 0 and rope.size() == 2:
		var hangs := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			hangs.append((rope[0] as Vector2).lerp(rope[1], u) + Vector2(0, 46.0 * sin(u * PI)))
		things.draw_polyline(hangs, MATTER.bait[2], 13.0, true)
		things.draw_polyline(hangs, MATTER.bait[0], 7.0, true)
		things.draw_polyline(hangs, Color.WHITE, 2.5, true)
	_paint_ice(things, false)
	_paint_stars(things, true)
	_paint_bits()


## Every second crystal stands behind them and is large, the others before their feet and low: whoever is struck stays to be seen.
func _paint_ice(on: Node2D, far: bool) -> void:
	for o in spikes:
		if o.age >= 0 and o.get("far", false) == far:
			_crystal(on, o.at, o.high * (1.0 - pow(1.0 - clampf(o.age / 5.0, 0.0, 1.0), 2.0)), o.lean, 1.0 - smoothstep(0.8, 1.0, float(o.age) / o.lives))


## Round the head of whoever lies there: half of them before him, half behind. And what falls on him.
func _paint_stars(on: Node2D, near: bool) -> void:
	for f in fighters:
		if f.doll == null or f.doll.lies < 0:
			continue
		var d := f.doll
		var come := clampf(d.lies / 10.0, 0.0, 1.0)
		var middle := d.head() + Vector2(0, -f.skin_.tall * (0.09 + TduDoll.HEADS[f.id][1]))
		for i in 5:
			var a := clock * 0.085 + TAU * i / 5.0
			if (sin(a) > 0.0) != near:
				continue
			var p := middle + Vector2(cos(a) * 82.0, sin(a) * 20.0 - 5.0 * sin(clock * 0.2 + i)) * come
			var r := (15.0 + 5.0 * sin(a)) * come
			var points := PackedVector2Array()
			for k in 10:
				points.append(p + Vector2.from_angle(clock * 0.05 + PI * k / 5.0) * r * (1.0 if k % 2 == 0 else 0.46))
			on.draw_polyline(points + PackedVector2Array([points[0]]), MATTER.ink[2], 8.0, true)
			on.draw_colored_polygon(points, Color("ffd64a") if i % 2 == 0 else Color("fff3b8"))
		if near and not d.thing.is_empty():
			_paint_thing(on, f.id, d.thing)


## One for each: a ball of paper for the one who draws, ice for the river, his own coin, a lamp, and what the fisher wanted all evening.
func _paint_thing(on: Node2D, id: String, o: Dictionary) -> void:
	var dark_: Color = MATTER.ink[2]
	on.draw_set_transform(o.at, o.turn)
	match id:
		"remi":
			var rim := PackedVector2Array()
			for k in 11:
				rim.append(Vector2.from_angle(TAU * k / 11.0) * (29.0 if k % 2 == 0 else 23.0))
			on.draw_colored_polygon(rim, Color("f4ecd8"))
			on.draw_polyline(rim + PackedVector2Array([rim[0]]), dark_, 5.0, true)
			for k in 4:
				on.draw_line(Vector2.from_angle(k * 1.7) * 20.0, Vector2.from_angle(k * 1.7 + 1.9) * 10.0, Color("a99c86"), 3.0, true)
			on.draw_arc(Vector2(-3, 2), 8.0, 0.4, 4.2, 9, MATTER.ink[0], 4.0, true)
		"nerin":
			var box := PackedVector2Array([Vector2(-26, -22), Vector2(24, -26), Vector2(28, 22), Vector2(-22, 27)])
			on.draw_colored_polygon(box, MATTER.ice[0])
			on.draw_colored_polygon(PackedVector2Array([Vector2(-26, -22), Vector2(24, -26), Vector2(15, -12), Vector2(-15, -9)]), Color.WHITE)
			on.draw_polyline(box + PackedVector2Array([box[0]]), MATTER.ice[2], 5.0, true)
			on.draw_line(Vector2(-12, 14), Vector2(-14, -2), Color.WHITE, 4.0, true)
		"toll_keeper":
			on.draw_circle(Vector2.ZERO, 32, MATTER.coin[2])
			on.draw_circle(Vector2.ZERO, 27, MATTER.coin[0])
			on.draw_arc(Vector2.ZERO, 19, 0, TAU, 28, MATTER.coin[2], 3.5, true)
			on.draw_rect(Rect2(-6, -6, 12, 12), MATTER.coin[2])
			on.draw_arc(Vector2.ZERO, 24, 3.4, 4.6, 9, MATTER.coin[1], 4.0, true)
		"warden":
			on.draw_circle(Vector2(0, 2), 40, Color("ffd36a", 0.20))
			on.draw_rect(Rect2(-21, -25, 42, 52), dark_)
			on.draw_rect(Rect2(-14, -17, 28, 36), Color("ffd36a"))
			on.draw_rect(Rect2(-2.5, -20, 5, 40), dark_)
			on.draw_rect(Rect2(-27, -31, 54, 9), dark_)
			on.draw_rect(Rect2(-25, 24, 50, 8), dark_)
			on.draw_arc(Vector2(0, -33), 11, PI, TAU, 12, dark_, 5.0, true)
		_:
			var flap := sin(clock * 0.9) * 9.0
			var fish := PackedVector2Array([Vector2(38, 0), Vector2(20, -17), Vector2(-8, -15), Vector2(-26, -3), Vector2(-45, -18 + flap), Vector2(-41, flap), Vector2(-45, 17 + flap), Vector2(-26, 4), Vector2(-8, 16), Vector2(20, 16)])
			on.draw_colored_polygon(fish, Color("7fc4d6"))
			on.draw_colored_polygon(PackedVector2Array([Vector2(36, 3), Vector2(20, 16), Vector2(-8, 16), Vector2(-20, 6)]), Color("e9f6ee"))
			on.draw_polyline(fish + PackedVector2Array([fish[0]]), dark_, 5.0, true)
			on.draw_circle(Vector2(20, -5), 6.0, Color.WHITE)
			on.draw_circle(Vector2(22, -5), 3.0, dark_)
			on.draw_line(Vector2(8, -10), Vector2(6, 9), dark_, 3.0, true)
	on.draw_set_transform(Vector2.ZERO)


func _paint_bits() -> void:
	for b in bits:
		var left := 1.0 - smoothstep(0.6, 1.0, float(b.age) / b.lives)
		if b.ice:
			var a := Vector2.from_angle(b.turn) * b.size
			var s := a.orthogonal() * 0.35
			things.draw_colored_polygon(PackedVector2Array([b.at - a, b.at + s, b.at + a, b.at - s]), Color(b.colour, left))
			things.draw_line(b.at - a * 0.8, b.at + a * 0.8, Color(1, 1, 1, left), 2.0, true)
		else:
			var along := b.v.normalized() * (b.size + b.v.length() * 0.9)
			var s := along.orthogonal().normalized() * b.size * 0.5 * left
			things.draw_colored_polygon(PackedVector2Array([b.at - along, b.at + s, b.at + along * 0.45, b.at - s]), Color(b.colour, left))
	if sim == null:
		return
	for shot in sim.shots:
		var f := fighters[shot.who]
		var at := f.at(shot.x, shot.y)
		var m: FightMove = f.body.data.moves[shot.move_id]
		var r := m.shot_size * TduBook.PX * 0.9
		match str(f.one.matter):
			"coin":
				for k in 3:
					var turn := absf(cos(clock * 0.42 + k * 1.1))
					var p := at + Vector2(-signf(shot.speed) * k * r * 1.05, sin(clock * 0.3 + k * 2.0) * r * 0.5)
					things.draw_set_transform(p, 0.3, Vector2(maxf(turn, 0.18), 1.0))
					things.draw_circle(Vector2.ZERO, r * 0.86, MATTER.coin[2])
					things.draw_circle(Vector2.ZERO, r * 0.74, MATTER.coin[0])
					things.draw_circle(Vector2(-r * 0.12, -r * 0.14), r * 0.52, MATTER.coin[1])
					things.draw_circle(Vector2.ZERO, r * 0.42, MATTER.coin[0].darkened(0.12))
				things.draw_set_transform(Vector2.ZERO)
			"flame", "bait":
				var c := matter_of(f)
				for k in 4:
					things.draw_circle(at, r * (1.35 - 0.3 * k) * (1.0 + 0.06 * sin(clock * 0.5 + k)), Color(c[0].lerp(Color.WHITE, k / 3.5), 0.22 + 0.24 * k))
				if f.one.matter == "bait":              # the line it hangs on
					var tip := f.tip()
					var bow := (tip + at) * 0.5 + Vector2(0, 46)
					var line := PackedVector2Array()
					for i in 15:
						var u := i / 14.0
						line.append(tip.lerp(bow, u).lerp(bow.lerp(at, u), u))
					things.draw_polyline(line, Color(c[1], 0.8), 3.0, true)


func _crystal(on: Node2D, foot: Vector2, high: float, lean: float, left: float) -> void:
	var up := Vector2(sin(lean), -cos(lean)) * high
	var side := up.orthogonal().normalized() * high * 0.13
	var c: Array = MATTER.ice
	var knee := foot + up * 0.62
	on.draw_colored_polygon(PackedVector2Array([foot - side * 1.35, knee - side * 1.25, foot + up * 1.05, knee + side * 1.25, foot + side * 1.35]), Color(c[2], left))
	on.draw_colored_polygon(PackedVector2Array([foot - side, knee - side * 0.9, foot + up, foot + up * 0.1]), Color(c[0], left))
	on.draw_colored_polygon(PackedVector2Array([foot + up * 0.1, foot + up, knee + side * 0.9, foot + side]), Color(c[0].darkened(0.22), left))
	on.draw_line(foot + up * 0.12, foot + up * 0.97, Color(1, 1, 1, left), 3.0, true)
