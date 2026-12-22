class_name BlaFx
extends Node2D
## What is drawn over the fight and only looks: the smears of her blade, arcs of her foes, after-images, foes cut in two, rings, falling sparks of places.
## Reads the hero, changes nothing in the rules.

const GOLD: Color = Color("#ffe07a")
const FRAME: int = 2                 # steps each picture of an arc stays
## How the smear of a blow differs from SprSmear.STYLE. Its way is that of the blade in her sheet, nobody places it by hand.
const SMEARS: Dictionary = {
	"slash_1": {}, "slash_2": {}, "air_slash": {}, "dash_cut": {"thin": 0.17, "long": 1.3, "last": 7},
	"slash_3": {"rim": Color("#ff7a3c"), "long": 1.3, "wide": 1.0, "from": 0.2},
	"rise": {"rim": Color("#ffd05a"), "long": 1.2, "wide": 1.0, "from": 0.2},
	"great": {"rim": Color("#ff5a3c"), "long": 2.0, "wide": 0.9, "from": 0.1, "last": 8},      # light that reaches farther than the blade
}

var arcs: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []
var halves: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var _whites: Dictionary = {}


func _init() -> void:
	z_index = 30
	process_physics_priority = 80


## The same sheet as one white shape: for flashes and after-images in any colour.
func white(of: SprSheet) -> SprSheet:
	if not _whites.has(of):
		var w := SprSheet.new()
		w.clips = of.clips
		var image := of.texture.get_image()
		image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var bytes := image.get_data()
		for i in range(0, bytes.size(), 4):
			bytes[i] = 255
			bytes[i + 1] = 255
			bytes[i + 2] = 255
		w.texture = ImageTexture.create_from_image(Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes))
		_whites[of] = w
	return _whites[of]


## Her blow begins: `t` is 0 in the first step that hits, not one earlier. This runs in the step of the press, and the clock below goes on once more in it.
func slash(who: ActBody, attack_name: String) -> void:
	var a: ActAttack = who.get("attack")
	arcs.append({"who": who, "name": attack_name, "clip": a.clip, "active": a.active, "f": who.facing, "t": -a.startup - 1, "at": who.position})


## A blade of somebody else: big arcs of the bosses. `turn` degrees.
func arc(at: Vector2, facing: int, radius: float, from: float, to: float, thick: float, colour: Color, flat: float = 0.8) -> void:
	arcs.append({"who": null, "name": "", "f": facing, "t": 0, "at": at, "arc": [Vector2.ZERO, radius, from, to, thick, flat, colour]})


func ghost(h: BlaHero) -> void:
	ghosts.append({"at": h.position, "frame": h.frame(), "left": 14, "sheet": white(BlaHero.sheet()), "colour": Color("#4ad0ff") if h.st == "dash" or h.carry else Color("#ff8a5c")})


func ghost_of(sheet: SprSheet, at: Vector2, frame: Array, colour: Color) -> void:
	ghosts.append({"at": at, "frame": frame, "left": 14, "sheet": white(sheet), "colour": colour})


func ring(at: Vector2, radius: float, colour: Color, steps: int = 16) -> void:
	rings.append({"at": at, "r": radius, "colour": colour, "t": 0, "all": steps, "flat": 1.0})


func crater(at: Vector2) -> void:
	rings.append({"at": at, "r": 46.0, "colour": GOLD, "t": 0, "all": 14, "flat": 0.25})
	ActJuice.burst(at, 10, Color("#d8c8a0"))


## Cuts a picture in two along a line and lets the halves slide apart.
func split(sheet: SprSheet, frame: Array, at: Vector2, dir: int, colour: Color) -> void:
	halves.append({"sheet": sheet, "frame": frame, "at": at, "dir": dir, "t": 0, "slope": -0.55 * dir, "colour": colour})


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		for a in arcs:
			a.t += 1
		for g in ghosts:
			g.left -= 1
		for h in halves:
			h.t += 1
		for r in rings:
			r.t += 1
		arcs = arcs.filter(func(a: Dictionary) -> bool: return a.t < _steps(a) and (a.name != "anvil" or a.who.attack != null))
		ghosts = ghosts.filter(func(g: Dictionary) -> bool: return g.left > 0)
		halves = halves.filter(func(h: Dictionary) -> bool: return h.t < 34)
		rings = rings.filter(func(r: Dictionary) -> bool: return r.t < r.all)
	queue_redraw()


func _steps(a: Dictionary) -> int:
	return SprSmear.steps(a.active, SMEARS[a.name]) if SMEARS.has(a.name) else (22 if a.name in ["gale", "rush", "anvil"] else 5 * FRAME)


func _draw() -> void:
	for g in ghosts:
		var f: Array = g.frame
		(g.sheet as SprSheet).draw(self, f[0], f[1], f[2], g.at, f[3], Color(g.colour, 0.55 * g.left / 14.0))
	for h in halves:
		_draw_halves(h)
	for r in rings:
		var k: float = float(r.t + 1) / r.all
		var radius: float = r.r * (1.0 - (1.0 - k) * (1.0 - k))
		_ellipse(r.at, radius, r.flat, r.colour, maxf(5.0 * (1.0 - k), 1.0))
	for a in arcs:
		if a.t >= 0:
			_draw_arc(a)


func _ellipse(at: Vector2, r: float, flat: float, colour: Color, wide: float) -> void:
	var points: PackedVector2Array = []
	for i in 25:
		points.append((at + Vector2.from_angle(TAU * i / 24.0) * Vector2(r, r * flat)).round())
	draw_polyline(points, colour, wide)


func _draw_arc(a: Dictionary) -> void:
	var at: Vector2 = a.who.position if is_instance_valid(a.who) else a.at
	if SMEARS.has(a.name):
		return SprSmear.draw(self, BlaHero.sheet(), a.clip, a.t, a.active, a.f < 0, SMEARS[a.name].merged({"at": at}))
	match a.name:
		"gale": return _draw_gale(at, a.t)
		"rush": return _draw_thrust(at, a.f, a.t)
		"anvil":
			if a.who.attack != null and a.who.t >= a.who.attack.startup and not a.who.on_floor:
				for i in 5:
					var x := -8.0 + i * 4.0
					draw_rect(Rect2(at + Vector2(x, -78 + absf(x) * 3.0), Vector2(2, 48)), Color(GOLD, 0.35 + 0.12 * (2 - absi(i - 2))))
				draw_colored_polygon([at + Vector2(-13, -8), at + Vector2(13, -8), at + Vector2(0, 11)], Color.WHITE if a.t % 4 < 2 else GOLD)
			return
	var d: Array = a.arc
	var frame := mini(a.t / FRAME, 4)
	var middle := at + Vector2(d[0].x * a.f, d[0].y)
	var from: float = d[2]
	var to: float = d[3]
	match frame:            # drawn on, full and white, thin and coloured, last streaks
		0: _crescent(middle, a.f, d[1], from, lerpf(from, to, 0.62), d[4], d[5], Color.WHITE, d[6])
		1: _crescent(middle, a.f, d[1] + 1.0, lerpf(from, to, 0.12), to, d[4] * 1.1, d[5], Color.WHITE, d[6])
		2: _crescent(middle, a.f, d[1] + 2.0, lerpf(from, to, 0.35), to, d[4] * 0.75, d[5], Color("#fff0c0"), d[6])
		3: _crescent(middle, a.f, d[1] + 3.0, lerpf(from, to, 0.55), to, d[4] * 0.4, d[5], d[6], (d[6] as Color).darkened(0.35))
		4: _crescent(middle, a.f, d[1] + 4.0, lerpf(from, to, 0.75), to, d[4] * 0.2, d[5], (d[6] as Color).darkened(0.3), Color.TRANSPARENT)


## A sickle: sharp where the blade came from, thick where it is now, with a coloured rim inside.
func _crescent(c: Vector2, f: int, r: float, from: float, to: float, thick: float, flat: float, colour: Color, rim: Color) -> void:
	for pass_ in 2:
		var wide := thick * (1.45 if pass_ == 0 else 0.85)
		var tone := rim if pass_ == 0 else colour
		if tone.a <= 0.0:
			continue
		var outer: PackedVector2Array = []
		var inner: PackedVector2Array = []
		for i in 15:
			var k := i / 14.0
			var way := Vector2.from_angle(deg_to_rad(lerpf(from, to, k)))
			var w := wide * pow(sin(PI * minf(k * 0.93 + 0.02, 1.0)), 0.7) * (0.45 + 0.55 * k)
			outer.append(c + Vector2(way.x * r * f, way.y * r * flat))
			inner.append(c + Vector2(way.x * (r - w) * f, way.y * (r - w) * flat))
		for i in 14:
			_tri(outer[i], outer[i + 1], inner[i + 1], tone)
			_tri(outer[i], inner[i + 1], inner[i], tone)


func _tri(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	if absf((b - a).cross(c - a)) > 0.4:
		draw_primitive([a, b, c], [colour, colour, colour], [])


func _draw_gale(at: Vector2, t: int) -> void:
	for k in 4:
		var y := -2.0 - k * 12.0
		var wide := (12.0 + k * 5.0) * minf(t / 4.0, 1.0)
		var a := t * 0.9 + k * 1.1
		var fade := clampf((22 - t) / 8.0, 0.0, 1.0)
		var x := cos(a) * wide
		var tone := Color("#d8fff4") if sin(a) > 0.0 else Color("#5cd8c8")
		_tri(at + Vector2(-wide, y), at + Vector2(x, y + 7), at + Vector2(wide, y - 2), Color(tone, 0.85 * fade))
		_tri(at + Vector2(-wide, y), at + Vector2(x * 0.5, y + 2), at + Vector2(wide, y - 2), Color(1, 1, 1, fade))


func _draw_thrust(at: Vector2, f: int, t: int) -> void:
	var long := 92.0 * minf((t + 1) / 3.0, 1.0)
	var high := 13.0 * clampf(1.0 - (t - 12) / 6.0, 0.0, 1.0)
	var tip := at + Vector2(f * 34.0, -16)
	var tail := tip - Vector2(f * long, 0)
	for part: Array in [[high, Color("#ff70c8")], [high * 0.55, Color.WHITE]]:
		var h: float = part[0]
		if h > 0.6:
			_tri(tail, tip + Vector2(-f * 14, -h), tip + Vector2(-f * 14, h), part[1])
			_tri(tip, tip + Vector2(-f * 14, -h), tip + Vector2(-f * 14, h), part[1])


func _draw_halves(h: Dictionary) -> void:
	var f: Array = h.frame
	var sheet: SprSheet = h.sheet
	var n := sheet.numbers(f[0], f[1], f[2])
	var size := Vector2(n[2], n[3])
	var whole := sheet.texture.get_size()
	var off := Vector2(n[4] - n[2] if f[3] else -n[4], -n[5])
	var mid := size.y * 0.48
	var half: float = size.x * 0.5 * h.slope
	var t: float = h.t
	var fade := 1.0 if t < 20 else (34.0 - t) / 14.0
	for up: bool in [true, false]:
		var corners: PackedVector2Array = [Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, mid + half), Vector2(0, mid - half)]
		if not up:
			corners = [Vector2(0, mid - half), Vector2(size.x, mid + half), size, Vector2(0, size.y)]
		var move_by := Vector2(h.dir * t * 0.9, -t * 1.1 + t * t * 0.05) if up else Vector2(-h.dir * t * 0.25, 0)
		var turn: float = h.dir * t * 0.02 if up else 0.0
		var points: PackedVector2Array = []
		var uvs: PackedVector2Array = []
		for p in corners:
			var q := p.clamp(Vector2.ZERO, size)
			points.append(((q - size * 0.5).rotated(turn) + size * 0.5 + off + h.at + move_by).round())
			uvs.append((Vector2(n[0], n[1]) + Vector2(size.x - q.x if f[3] else q.x, q.y)) / whole)
		var tone := Color(1, 1, 1, fade) if t > 4 or int(t) % 2 == 1 else Color(3, 3, 3)
		draw_polygon(points, [tone, tone, tone, tone], uvs, sheet.texture)
	if t < 9:
		var c: Vector2 = h.at + Vector2(0, off.y + mid)
		var way := Vector2(1, h.slope).normalized() * (size.x * 0.5 + 26.0)
		draw_line(c - way, c + way, Color.WHITE, 4.0 - t * 0.4)
