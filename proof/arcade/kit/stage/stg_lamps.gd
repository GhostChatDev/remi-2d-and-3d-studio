class_name StgLamps
extends Node2D
## Lamps in a StgRoom, beside its one great light. Near the flame stones are two steps lighter and take its colour, farther away they are one step
## lighter and nearly keep their own; the rings go over into each other in small dots. Stones shine on the side where it hangs, and actors in the
## light of the room (room.light_on) get its colour on their edge.
##   StgLamps.of(room).add(Vector2(210, 96), {"ramp": 1, "reach": 90, "flicker": 0.2, "shows": "torch"})     -> the lamp, a Dictionary; change it as you like
##   lamp.on = false        lamp.reach = 40        lamp.at = hero.middle()
##   StgLamps.of(room).add_all([{"at": [210, 96], ...}])      as StgWords.place() gives them
## ramp: number or name of a ramp of the place. shows: "torch", "candle", "lantern" (hangs on "long" px), "fire" or "" for light alone;
## "stand": px of a pole under it. "candles": four on a chandelier of the place (StgHang), light and flames swing with it. As many as you like;
## the six nearest to the middle of the picture shine. A layer under NEAR in depth gets no light, a wall behind a little.

const MOST: int = 6
const NEAR: float = 0.45
const WARM: Array[float] = [0.3, 0.58, 0.85]     # how much of its colour the third, fourth and fifth ring take
const SOOTHE: int = 7                  # steps between two sizes of a flame: it wavers, it does not flash
const FLAMES: Array = [
	["...2...", "...3...", "..33...", "..343..", ".2454..", ".345432", "2455543", "3455543", ".34543."],
	["....2..", "...32..", "...33..", "..343.2", "..4543.", ".345543", "2455543", "2455543", ".34543."],
	["..2....", "..23...", "..33...", "2.3432.", ".34543.", "2455543", "2455543", ".355543", ".34543."],
	["...2...", ".2.32..", "..343..", "..3443.", ".245432", "2455542", "3455543", "3455542", ".34543."]]
const STICKS: Dictionary = {           # under the flame, from its foot: [x, y, wide, high, step of the first ramp]
	"torch": [[-2, 0, 5, 2, 5], [-1, 2, 3, 3, 3], [0, 5, 1, 7, 4], [-1, 5, 1, 7, 2], [-3, 8, 5, 1, 5]],
	"candle": [[-1, 0, 2, 5, 7], [1, 0, 1, 5, 5], [-3, 5, 7, 1, 5], [-1, 6, 3, 2, 3]],
	"lantern": [[-4, -10, 9, 1, 5], [-3, -12, 7, 2, 3], [-1, -14, 3, 2, 4], [-4, -9, 1, 10, 3], [4, -9, 1, 10, 3], [-4, 1, 9, 2, 3], [-4, 1, 9, 1, 5], [0, 0, 1, 0, 2]],
	"fire": [[-6, 0, 13, 2, 3], [-7, 1, 6, 2, 4], [2, 1, 6, 2, 2], [-4, 3, 10, 1, 1]]}

static var _shaders: Dictionary = {}

var room: StgRoom
var lamps: Array[Dictionary] = []
var _clock: int = 0
var _rows: Dictionary = {}             # ramp -> number of the first of three ramps in the colours of the room lit by it
var _lit: bool = false                 # some material knows lamps


static func of(room_: StgRoom) -> StgLamps:
	if room_.back.has_node("Lamps"):
		return room_.back.get_node("Lamps")
	var l := StgLamps.new()
	l.name = "Lamps"
	l.room = room_
	l.process_physics_priority = 201       # after the room
	room_.back.add_child(l)
	return l


func add(at: Vector2, how: Dictionary = {}) -> Dictionary:
	var lamp := {"at": at, "ramp": 1, "reach": 90.0, "flicker": 0.2, "shows": "torch", "long": 24, "stand": 0, "on": true, "now": 0.0}.merged(how, true)
	if lamp.ramp is String:
		lamp.ramp = room.data.ramps.keys().find(lamp.ramp)
	if lamp.ramp < 0 or lamp.ramp >= room.ramps.size():
		room.problems.append("a lamp wants ramp %s, the place has %s" % [how.get("ramp"), ", ".join(room.data.ramps.keys())])
		lamp.ramp = 0
	lamp.now = float(lamp.reach)
	lamps.append(lamp)
	_tell()
	return lamp


func add_all(list: Array) -> void:
	for l: Dictionary in list:
		add(Vector2(l.at[0], l.at[1]), l.merged({"at": Vector2(l.at[0], l.at[1])}, true))


## A shader of the room with the lamps in it. It reads the words of the old one, so a change there comes along.
static func lit(old: Shader) -> Shader:
	if _shaders.has(old):
		return _shaders[old]
	var dir := old.resource_path.get_base_dir() + "/"
	var code := old.code.replace("#include \"stg_light.gdshaderinc\"", "#include \"%sstg_light.gdshaderinc\"\n#include \"%sstg_lamps.gdshaderinc\"" % [dir, dir])
	var changes := {
		"\tint s = number - ramp * 16;\n": """	float how;
	int lamp = lamp_at(world, how);
	int ring = lamp_ring(how) - lamp_less;
	if (ring > 1) {
		number = int((lamps[lamp].x < world.x ? tones.r : tones.g) * 255.0 + 0.5);
		ramp = number / 16;
	}
	int s = number - ramp * 16;
	int painted = s;
""",
		"\tif (s < 0) {\n": """	if (ring > 0 && painted > 1) {
		s = max(s, min(painted + min(ring - 2, ramp == 0 ? 2 : 1), max(top + 1, painted)));
		if (ramp == 0 && ring > 2) {
			ramp = int(lamps[lamp].w) + ring - 3;
		}
	} else if (ramp > 0 && painted > 0 && s > -3) {
		s = max(s, 0);                       // a red cloth in the dark is dark red
	}
	if (s < 0) {
"""} if "tones" in code else {
		"\tvec4 c = COLOR;\n": """	vec4 c = COLOR;
	float how;
	int lamp = lamp_at(here, how);
	ring = lamp >= 0 ? max(ring, min(lamp_ring(how) - 2, 2)) : ring;
""",
		"\tvec2 to = light_air - here - air;\n": "\tvec2 to = lamp >= 0 ? lamps[lamp].xy - here : light_air - here - air;\n",
		"rim && ring >= 1 ? edge": "rim && ring >= 1 ? (lamp >= 0 ? lamp_edges[lamp] : edge)"}
	for a: String in changes:
		if code.count(a) != 1:
			push_error("StgLamps: %s has changed, lamps do not know where to shine: %s" % [old.resource_path, a.strip_edges()])
		code = code.replace(a, changes[a])
	var s := Shader.new()
	s.code = code
	_shaders[old] = s
	return s


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		_clock += 1
	position = Vector2.ZERO
	_tell()
	for l in lamps:
		if l.shows == "candles":
			_swing(l)
	if _clock % SOOTHE == 0 or lamps.any(func(l: Dictionary) -> bool: return l.shows == "candles"):
		queue_redraw()


## The chandelier that hangs where the lamp was put holds it from then on.
func _swing(l: Dictionary) -> void:
	if not l.has("by"):
		l.by = {}
		for layer in room.layers:
			for t: Dictionary in layer.node.things if layer.has("hang") else []:
				if t.kind == "lamp" and (layer.node.world_of(t) + Vector2(0, float(t.long))).distance_to(l.at) < 12.0:
					l.by = {"node": layer.node, "thing": t}
	if not l.by.is_empty():
		var t: Dictionary = l.by.thing
		var line := StgHang.line_of(t, l.by.node.world_of(t))
		l.at = line[-1]
		l.turn = -float(t.turn[-1])


func _tell() -> void:
	if lamps.is_empty() and not _lit:
		return
	for i in lamps.size():
		var l := lamps[i]
		if _clock % SOOTHE == 0 or not l.on:
			var waver := 0.0 if ActJuice.calm else sin(_clock * 0.09 + i * 2.1) * 0.5 + sin(_clock * 0.037 + i) * 0.5
			l.now = roundf(float(l.reach) * (1.0 + waver * float(l.flicker))) if l.on else 0.0
	var middle := Vector2(room.view.get_center())
	var shine := lamps.filter(func(l: Dictionary) -> bool: return l.on and room.view.grow(int(l.reach)).has_point(Vector2i(l.at)))
	if shine.size() > MOST:
		shine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(middle) < b.at.distance_squared_to(middle))
		shine.resize(MOST)
	var where: Array[Vector4] = []
	var edges := PackedVector3Array()
	for l in shine:
		where.append(Vector4(l.at.x, l.at.y, maxf(l.now, 1.0), _row(l.ramp)))
		var row := room.ramps[l.ramp]
		var c := row[maxi(row.size() - 2, 0)]
		edges.append(Vector3(c.r, c.g, c.b))
	for l in room.layers:
		if l.has("texture") and not l.has("light") and float(l.depth) >= NEAR and l.has("node"):
			_light(l.node.material, where, edges)
			l.node.material.set_shader_parameter("lamp_less", int(float(l.depth) < 0.7))
	for w in room._worn:
		_light(w.m, where, edges)


func _light(m: ShaderMaterial, where: Array[Vector4], edges: PackedVector3Array) -> void:
	if not m.has_meta("lamps"):
		m.set_meta("lamps", true)
		m.shader = lit(m.shader)
		_lit = true
	m.set_shader_parameter("n_lamps", where.size())
	if not where.is_empty():
		m.set_shader_parameter("lamps", where)
		m.set_shader_parameter("lamp_edges", edges)


## The room lit by a flame of this ramp: three ramps more, as light as the first one step by step, each with more of the colour of the flame.
func _row(ramp: int) -> int:
	if not _rows.has(ramp):
		var flame := room.ramps[ramp]
		var bright := flame[(flame.size() - 1) / 2]
		for part in WARM:
			var row := PackedColorArray()
			for c in room.ramps[0]:
				var l := c.get_luminance()
				var warm := (bright * (l / maxf(bright.get_luminance(), 0.01))).clamp()
				warm = warm.lerp(Color.WHITE, clampf((l - warm.get_luminance()) / maxf(1.0 - warm.get_luminance(), 0.01), 0.0, 1.0))
				row.append(Color(c.lerp(warm, part * smoothstep(0.03, 0.12, l)).to_html(false)))
			var number := StgGround.one_more_ramp(room, row)
			_rows[ramp] = _rows.get(ramp, number)
	return _rows[ramp]


func _draw() -> void:
	for i in lamps.size():
		var l := lamps[i]
		if l.shows == "" or not room.view.grow(40).has_point(Vector2i(l.at)):
			continue
		var at: Vector2 = l.at.round()
		if l.stand > 0:
			for r: Rect2 in [Rect2(at.x - 1, at.y + 9, 3, l.stand - 9), Rect2(at.x - 3, at.y + l.stand - 3, 7, 3)]:
				draw_rect(r, room.colour(1))
				draw_rect(Rect2(r.position, Vector2(1, r.size.y)), room.colour(4))
		for r: Array in STICKS.get(l.shows, []):
			var where := Rect2(at.x + r[0], at.y + r[1], r[2], r[3]) if r[3] > 0 else Rect2(at.x, at.y - 14 - l.long, 1, l.long)
			draw_rect(where, room.colour(r[4], _row(l.ramp) + 1 if l.on else 0))
		if not l.on:
			continue
		if l.shows == "candles":
			for k in 4:
				_flame(at + Vector2(k * 10 - 15, -5).rotated(l.get("turn", 0.0)).round(), l, i * 3 + k, true)
			continue
		var small: bool = l.shows in ["candle", "lantern"]
		var times := 2 if l.shows == "fire" else 1
		for k in times * 2 - 1:
			_flame(at + Vector2((k - times + 1) * 5, -3 if k == 1 else 0), l, i + k, small)


func _flame(at: Vector2, l: Dictionary, which: int, small: bool) -> void:
	var rows: Array = FLAMES[0 if ActJuice.calm else (_clock / SOOTHE + which) % FLAMES.size()]
	var last := room.ramps[l.ramp].size() - 1
	for y in 9:
		for x in 7:
			var c: String = rows[y][x]
			if small:                                      # half as big
				c = rows[y * 2][x + 2] if y < 5 and x < 3 else "."
			if c != ".":
				draw_rect(Rect2(at.x + x - (1 if small else 3), at.y + y - (5 if small else 9), 1, 1), room.colour(clampi(int(c) + last - 5, 0, last), l.ramp))
