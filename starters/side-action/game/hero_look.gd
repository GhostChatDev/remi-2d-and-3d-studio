class_name GameHeroLook
extends Node2D
## The picture of the hero, drawn by code from poses. Your own art can take its place: the hero only calls show_state(), squash() and points(), and adds
## `behind` (pictures of a dash) and `swing` (the way of the blade) as nodes of their own, so the motion viewer can tell them from the body.
## A pose, in px, facing right, up is plus: [hips x, y,  lean in degrees,  front foot x, y,  back foot x, y,  front hand x, y,  back hand x, y (hands seen
## from the shoulder),  where the blade points in degrees: 0 down, 90 ahead, 180 up, 270 behind].

const POSES: Dictionary = {
	"idle": [0, 11, 6, 5, 0, -4, 0, 5, -6, -4, -7, -62], "land": [1, 6, 26, 8, 0, -7, 0, 7, -4, -7, -1, -75], "land_hard": [2, 4, 46, 9, 0, -8, 0, 8, -8, -8, 3, -98],
	"start": [4, 9, 36, 6, 2, -10, 0, -3, -6, 6, -4, -78], "turn": [3, 8, 30, 7, 0, -12, 0, 4, -5, -8, 0, -80], "skid": [-3, 8, -20, 9, 0, -3, 0, 7, -5, -7, 1, -72], "dash_end": [-2, 9, -12, 8, 0, -6, 0, 6, -5, -8, 0, -78],
	"rise": [0, 13, 10, 5, 7, -4, -1, 5, 6, -7, -3, -70], "top": [0, 12, 4, 6, 6, -5, 4, 7, 1, -8, 2, -85], "fall": [0, 13, -6, 5, 3, -4, 0, 5, 7, -8, 6, -120],
	"wall_slide": [-3, 12, -8, 5, 7, 3, 0, 7, 6, -6, -3, -45], "dash": [3, 8, 58, -9, 4, -13, 7, 4, -6, -8, 1, -96], "hurt": [-3, 10, -28, 6, 0, -5, 0, 6, 6, -3, 8, -150],
	"crouch": [0, 5, 20, 6, 0, -6, 0, 6, -5, -4, -5, -78], "roll": [0, 6, 75, 5, 4, -5, 5, 5, -3, 2, -5, -100], "backdash": [-3, 9, -24, 8, 1, 2, 3, 6, 2, -5, -3, -60],
	"ko": [-4, 3, -84, 9, 1, 6, 3, 3, 8, -6, 5, -95],
}
## Move (GameData.MOVES) -> [wound up, the moment it hits, how it swings out]. A move that is not here looks like "cut".
const BLOWS: Dictionary = {
	"cut": [[-3, 10, -14, 6, 0, -6, 0, -5, 7, 7, 0, 222], [5, 9, 24, 11, 0, -9, 0, 10, -1, -7, 1, 78], [5, 9, 28, 11, 0, -9, 0, 8, -5, -8, 3, 58]],
	"back_cut": [[3, 8, 34, 10, 0, -6, 0, -4, -6, 5, -6, -60], [5, 9, 12, 12, 0, -5, 0, 10, 1, -8, 2, 104], [5, 10, 2, 12, 0, -5, 0, 6, 8, -9, 0, 168]],
	"lift": [[-2, 6, 40, 8, 0, -8, 0, -6, -7, 6, -5, -80], [4, 12, -2, 7, 0, -7, 0, 8, 7, -7, -4, 146], [4, 15, -14, 5, 1, -5, -1, 1, 10, -8, -6, 214]],
	"air_cut": [[0, 13, -16, 5, 6, -6, 3, -5, 8, 6, 2, 232], [3, 12, 30, 7, 3, -8, 6, 9, -2, -7, 4, 66], [3, 12, 34, 6, 3, -9, 6, 3, -8, -8, 4, 6]],
	"air_back": [[2, 11, 36, 6, 4, -8, 6, -6, -6, 5, -5, -50], [3, 13, 2, 7, 5, -8, 2, 10, 2, -8, -1, 112], [2, 13, -10, 7, 5, -7, 1, 3, 9, -9, -3, 196]],
}
## Short pictures that lead into the next one -> part of their time they hold still first (when they come and how long they last: ActClips).
const LEADS: Dictionary = {"start": 0.2, "turn": 0.4, "skid": 0.5, "land": 0.0, "land_hard": 0.35, "dash_end": 0.2}
const LEG: float = 7.0                # px of thigh and of shin
const ARM: float = 5.5
const TRUNK: float = 9.0
const BLADE: float = 23.0
const SCARF: int = 8                  # links of 3 px
const SLIP: float = 4.0               # px the pose may be away from a standing foot before the foot makes a step
const STEP: int = 3                   # steps of the game that one step of a foot takes

var s: Dictionary = {}                # what the hero does now (ActHero.state)
var pose: Array = POSES.idle          # the one we see
var grow: Vector2 = Vector2.ONE       # squash and stretch, springs back to 1
var scarf: PackedVector2Array = []    # in the world
var ghosts: Array[Dictionary] = []    # pictures a dash leaves behind
var behind := Node2D.new()
var swing := Node2D.new()
var _before: PackedVector2Array = []
var _body: Array = POSES.idle         # the pose before the feet found their place
var _same: int = 0                    # steps of the same clip, or of the same part of the same blow
var _feet: Array[Dictionary] = [{}, {}]      # where each foot stands in the world, and while it makes a step: from where, steps left


func _init() -> void:
	behind.draw.connect(_draw_ghosts)
	swing.draw.connect(_draw_swing)


## The hero asks which pictures there are; for one that is missing he shows its stand-in (ActClips).
func has_clip(clip: String) -> bool:
	return POSES.has(clip) or clip in ["run", "jump", "apex"]


func squash(x: float, y: float) -> void:
	grow = Vector2(x, y).clamp(Vector2(0.6, 0.6), Vector2(1.5, 1.4))


## Called by the hero in every step, also while a hit holds the world: then only the scarf goes on.
func show_state(now: Dictionary) -> void:
	if ActStep.running():
		_same = _same + 1 if ["clip", "attack", "phase"].all(func(key: String) -> bool: return s.get(key) == now[key]) else 0
		s = now
		grow = grow.lerp(Vector2.ONE, 0.22)
		var at_once: bool = s.attack != "" and s.phase != "startup"
		_body = _mix(_body, _wanted(), 1.0 if at_once else minf(0.42 + 0.08 * _same, 1.0))
		pose = _stand(_body)
		for g in ghosts:
			g.left -= 1
		ghosts = ghosts.filter(func(g: Dictionary) -> bool: return g.left > 0)
		if (s.clip in ["dash", "roll", "backdash"] or s.carry) and _same % 3 == 1:
			ghosts.append({"at": global_position, "pose": pose, "facing": s.facing, "left": 11})
	s.flash = now.flash
	_wave()
	for c: Node2D in [self, behind, swing]:
		c.queue_redraw()


func _wanted() -> Array:
	var t: float = s.t
	if s.attack != "":
		var b := _blow()
		match s.phase:
			"startup":                       # the body goes ahead of the blade; that one leaves in the last step of a slow blow
				return _mix(b[0], b[1], 0.35, true) if t > 0.9 else _mix(b[0], b[1].slice(0, 7) + b[0].slice(7), smoothstep(0.4, 1.1, t) * 0.6)
			"active": return _mix(b[1], b[2], clampf(t * 1.3 - 0.45, 0.0, 1.0))     # its first step is the contact: a hit freezes on that
		return _mix(b[2], POSES.idle if s.floor else POSES.fall, smoothstep(0.4, 1.0, t))
	var out: Array = POSES.get(s.clip, POSES.idle)
	match s.clip:
		"idle": out = _mix(out, POSES.crouch, 0.07 + 0.07 * sin(t * TAU))
		"run": out = _run(t)
		"jump": out = _mix(POSES.rise, POSES.top, t * t)
		"apex": out = _mix(POSES.rise, POSES.top, 0.6 + 0.8 * t) if t < 0.5 else _mix(POSES.top, POSES.fall, t - 0.5)
		"fall": out = _mix(POSES.top, out, clampf(s.speed.y / 2.5, 0.0, 1.0))
	if LEADS.has(s.clip):
		out = _mix(out, _run(0.2) if s.clip in ["start", "turn"] else POSES.idle, smoothstep(LEADS[s.clip], 1.0, t))
	return out


## A foot that stands keeps its place on the ground while the body goes on. When the pose wants it too far away it makes a step, and a blow that lands ends it.
func _stand(p: Array) -> Array:
	var out := p.duplicate()
	var stands: bool = s.floor and (s.attack != "" or s.clip in ["idle", "land", "land_hard", "dash_end", "crouch"])
	for i in 2:
		var x := 3 + i * 2
		var wanted: float = global_position.x + s.facing * p[x]
		var foot := _feet[i]
		if not stands or not foot.has("at") or absf(wanted - foot.at) > 20.0 or (foot.left > 0 and s.phase == "active" and _same == 0):
			_feet[i] = {"at": wanted, "left": 0}
			continue
		if foot.left == 0 and absf(wanted - foot.at) > SLIP:
			foot.merge({"from": foot.at, "left": STEP}, true)
		if foot.left > 0:
			foot.left -= 1
			foot.at = lerpf(wanted, foot.from, float(foot.left) / STEP)
			out[x + 1] += 2.5 * sin(PI * foot.left / STEP)
		out[x] = (foot.at - global_position.x) * s.facing
	return out


func _blow() -> Array:
	return BLOWS.get(s.attack, BLOWS.cut)


## A foot stands for a third of the time and goes back as fast as the hero goes ahead; then it swings to the front.
func _run(t: float) -> Array:
	var feet: Array[Vector2] = []
	var reach: float = s.stride * 0.17
	for side in 2:
		var u := fmod(t + side * 0.5, 1.0)
		var k := smoothstep(0.34, 1.0, u)
		feet.append(Vector2(lerpf(reach, -reach, u / 0.34), 0.0) if u < 0.34 else Vector2(lerpf(-reach, reach, k), 8.0 * sin(PI * pow(k, 0.7))))
	var a := sin(t * TAU)
	return [2, 11.0 + 1.4 * cos((t - 0.42) * TAU * 2.0), 20, feet[0].x, feet[0].y, feet[1].x, feet[1].y, 1.0 - 4.0 * a, -6, 1.0 + 6.0 * a, -5, -84 + 6.0 * a]


## The blade turns the short way, or (straight) by its plain numbers: a cut goes round the long way.
func _mix(a: Array, b: Array, k: float, straight: bool = false) -> Array:
	var out := range(12).map(func(i: int) -> float: return lerpf(a[i], b[i], k))
	if not straight:
		out[11] = rad_to_deg(lerp_angle(deg_to_rad(a[11]), deg_to_rad(b[11]), k))
	return out


static func _bend(a: Vector2, b: Vector2, part: float, side: float) -> Vector2:
	var way := b - a
	return a + way * 0.5 + way.orthogonal().normalized() * -side * sqrt(maxf(part * part - way.length_squared() * 0.25, 0.0))


## The places of a pose in px from the feet, facing right, down is plus as on the screen. A blade that would go into the ground turns past us: it is shorter.
func _joints(p: Array) -> Dictionary:
	var hip := Vector2(p[0], -p[1])
	var up := Vector2.UP.rotated(deg_to_rad(p[2]))
	var shoulder := hip + up * (TRUNK - 1.5)
	var j := {"hip": hip, "up": up, "neck": hip + up * TRUNK, "shoulder": shoulder, "head": hip + up * (TRUNK + 4.0) + Vector2.RIGHT, "blade": Vector2.DOWN.rotated(-deg_to_rad(p[11]))}
	for i in 2:
		j["foot%d" % i] = hip + (Vector2(p[3 + i * 2], -p[4 + i * 2]) - hip).limit_length(LEG * 1.98)
		j["knee%d" % i] = _bend(hip, j["foot%d" % i], LEG, 1.0)
		j["hand%d" % i] = shoulder + Vector2(p[7 + i * 2], -p[8 + i * 2]).limit_length(ARM * 1.98)
		j["elbow%d" % i] = _bend(shoulder, j["hand%d" % i], ARM, -1.0)
	var deep: bool = s.get("floor", false) and j.blade.y > 0.0
	j["tip"] = j.hand0 + j.blade * (minf(BLADE, -j.hand0.y / j.blade.y) if deep else BLADE)
	return j


## In the world, for tools and tests: where the blade ends, the hand, the feet, and what hangs loose.
func points() -> Dictionary:
	var j := _joints(pose)
	var there := grow * Vector2(s.facing, 1)
	return {"tip": global_position + j.tip * there, "hand": global_position + j.hand0 * there, "feet": global_position,
		"loose_scarf": scarf[-1] if not scarf.is_empty() else global_position}


func _wave() -> void:
	var j := _joints(pose)
	var at: Vector2 = global_position + (j.neck + j.up - Vector2(2, 0)) * grow * Vector2(s.facing, 1)
	if scarf.is_empty() or scarf[0].distance_to(at) > 60.0:
		scarf.resize(SCARF)
		scarf.fill(at)
		_before = scarf.duplicate()
	scarf[0] = at
	for i in range(1, SCARF):
		var was := scarf[i]
		scarf[i] += (was - _before[i]) * 0.6 + Vector2(-s.facing * 0.32, 0.24 + 0.2 * sin(Engine.get_physics_frames() * 0.13 - i * 0.9))
		scarf[i] = scarf[i - 1] + (scarf[i] - scarf[i - 1]).limit_length(3.0)
		_before[i] = was


func _draw() -> void:
	if s.is_empty():
		return
	for wide: float in [2.0, 0.0]:
		for i in range(SCARF - 1, 0, -1):
			draw_line(scarf[i] - global_position, scarf[i - 1] - global_position, GameData.COLOURS.line if wide > 0.0 else GameData.COLOURS.scarf, 3.5 - i * 0.25 + wide)
	draw_set_transform(Vector2.ZERO, 0.0, grow * Vector2(s.facing, 1))
	_figure(self, _joints(pose), Color.WHITE if s.flash else Color.TRANSPARENT)


## Three groups from back to front, each with one dark line around it. With a tint everything is of that colour, without lines.
func _figure(c: CanvasItem, j: Dictionary, tint: Color) -> void:
	var col := GameData.COLOURS
	var side: Vector2 = j.up.orthogonal() * -1.0
	var hem: Vector2 = j.hip + j.up * -3.0
	var edge: Vector2 = j.blade.orthogonal()
	var toe := Vector2(3, 0)
	var coat := PackedVector2Array([j.neck + side * 2.5, hem + side * 4.0, hem + side * -5.5 + j.up * -1.5, j.neck + side * -3.0])
	var hood := PackedVector2Array([Vector2(4.5, -1), Vector2(2, -5), Vector2(-4, -5.5), Vector2(-9, -2.5), Vector2(-4, 3.5), Vector2(3, 3.5)])
	var steel := PackedVector2Array([j.hand0 + edge * 1.5, j.tip - j.blade * 5.0 + edge * 2.5, j.tip, j.hand0 - edge * 1.5])
	for group: Array in [
			[[j.shoulder, j.elbow1, 3.0, col.leg], [j.elbow1, j.hand1, 2.5, col.trim], [j.hip, j.knee1, 3.5, col.leg], [j.knee1, j.foot1, 3.0, col.leg], [j.foot1, j.foot1 + toe, 2.0, col.leg]],
			[[j.hip, j.knee0, 3.5, col.leg], [j.knee0, j.foot0, 3.0, col.leg], [j.foot0, j.foot0 + toe, 2.0, col.trim], [coat, col.coat], [Transform2D(0.0, j.head) * hood, col.coat]],
			[[j.hand0 - j.blade * 4.0, j.hand0, 2.0, col.leg], [steel, col.blade], [j.shoulder, j.elbow0, 3.0, col.trim], [j.elbow0, j.hand0, 2.5, col.trim]]]:
		for lines: bool in ([false] if tint.a > 0.0 else [true, false]):
			for part: Array in group:
				var colour: Color = col.line if lines else (tint if tint.a > 0.0 else part[-1])
				if part[0] is PackedVector2Array:
					c.draw_colored_polygon(part[0], colour)
					if lines:
						c.draw_polyline(part[0] + PackedVector2Array([part[0][0]]), colour, 2.5)
				else:
					c.draw_line(part[0], part[1], colour, part[2] + 2.0 * float(lines))
					c.draw_circle(part[1], part[2] * 0.5 + float(lines), colour)
	if tint.a <= 0.0:
		c.draw_rect(Rect2(j.head + Vector2(-0.5, -2), Vector2(4.5, 4.5)), col.face)
		c.draw_rect(Rect2(j.head + Vector2(1.5, -1), Vector2(2, 2)), col.eye)


func _draw_ghosts() -> void:
	for g in ghosts:
		behind.draw_set_transform(g.at - global_position, 0.0, Vector2(g.facing, 1))
		_figure(behind, _joints(g.pose), Color(GameData.COLOURS.trim, 0.05 * g.left))


## The way the blade really went, from its own places: thin where it began, wide where it is now, gone soon after.
func _draw_swing() -> void:
	if s.is_empty() or s.attack == "" or s.phase == "startup" or (s.phase == "recovery" and s.t > 0.4):
		return
	var b := _blow()
	var gone: float = s.t / 0.4 if s.phase == "recovery" else 0.0
	var out: float = 1.0 if gone > 0.0 else clampf(s.t * 1.3 - 0.45, 0.0, 1.0)
	var last: Array[Vector2] = []
	swing.draw_set_transform(Vector2.ZERO, 0.0, grow * Vector2(s.facing, 1))
	for i in 15:
		var k := lerpf(0.15 + 0.7 * gone, 1.0, i / 14.0)
		var j := _joints(_mix(b[0], b[1], k * 1.25, true) if k < 0.8 else _mix(b[1], b[2], (k - 0.8) * 5.0 * out, true))
		var now: Array[Vector2] = [j.tip, j.hand0.lerp(j.tip, 1.0 - 0.75 * i / 14.0), j.hand0.lerp(j.tip, 1.0 - 0.3 * i / 14.0)]
		for layer: int in ([1, 2] if i > 0 else []):
			var colour: Color = GameData.COLOURS.trim if layer == 1 else GameData.COLOURS.blade
			swing.draw_primitive([last[0], now[0], now[layer], last[layer]], [Color(colour, (0.45 if layer == 1 else 0.9) * (1.0 - gone))], [])
		last = now
