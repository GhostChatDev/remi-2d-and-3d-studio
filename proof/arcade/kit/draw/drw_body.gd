class_name DrwBody
extends RefCounted
## A drawn body from data: which parts it has, on which bone, in which ramp; and how long its bones are.
##   var body := DrwBody.open("res://kit/draw/bodies/drw_winder.gd")        a script with const BODY; copy one to make your own
##   var ink := body.paint(body.stance({"lean": 20, "hand_n": [0.9, 0.0]}), Vector2i(176, 150), Vector2(80, 120))
## A pose is numbers that fit every body (see DrwPose); stance() makes places in px of it for this body; paint() draws them.
##
## BODY: {"bones", "ramps", "order", "groups", "far", "cloth", "over"}
##   bones    lengths in px, see BONES. The far and the near arm and leg share them.
##   ramps    name -> 3 to 5 colours, dark to light
##   order    names of groups, back to front. A group "leg" is written once: "leg_f" is the far one (darker by `far`), "leg_n" the near one
##   groups   name -> {"on": bone, "parts": [...]}. Points are px on that bone, [x, y], as the body looks right with y down:
##            trunk (from the hip, leans), head (from the middle of the head), hand and foot (from wrist and ankle), weapon (x along it, from
##            the fist), thigh, shin, upper, lower (x along the bone; [part of its length, px more, y] for points near its end),
##            on the trunk [x, y, dx, dy] moves out in the wind (cape points);
##            or a cloth of `cloth`: a chain of points that hangs on the body
##   a part   {"ramp": name, "round": px of its body, and one of
##            "shape": points | "shapes": [points, ... or {"circle": [x, y, radius, narrow]}] | "limb": [width, width, muscle] | "ribbon": [widths]
##            | "stamp": rows of letters with "at" and "colours" (hard pixels, for eyes)},
##            and more words of DrwInk.WORDS. "under": 1 lays a ribbon to the under side of the cloth (a lining); "end": on the last point of it
##   over     groups that lie before live cloth, such as the near arm and the weapon

const BONES: Dictionary = {
	"thigh": 18.0, "shin": 17.5, "ankle": 3.0,            # ankle: height above the sole
	"upper": 10.5, "lower": 10.5,
	"neck": [0.6, -17.0], "shoulder_n": [-1.5, -14.5], "shoulder_f": [2.5, -14.8], "hip_n": [-1.0, 0.0], "hip_f": [1.6, -0.4],      # on the trunk
	"head": 6.0,                                          # from the neck to the middle of the head
	"head_size": 1.0,                                     # of all that is drawn on it
	"heel": -3.4, "ball": 4.6,                            # where the sole rolls, from the ankle
	"reach": 40.0}                                        # of the weapon, from the fist to its tip

## The pose of a body of which nobody says anything: every word of a pose.
const REST: Dictionary = {
	"hip": Vector2(0, -0.97), "lean": 0.0, "curl": 0.0, "twist": 0.0, "stretch": 1.0, "neck": 0.0, "look": 0.0,
	"hand_n": Vector2(0.2, 0.9), "hand_f": Vector2(0.2, 0.9), "bend_n": 1.0, "bend_f": 1.0, "grip": 0.0, "blade": 60.0, "reach": 1.0, "loose": 0.0, "roll": 0.0,
	"foot_n": Vector3(-0.2, 0, 0), "foot_f": Vector3(0.2, 0, 0), "wind": Vector2.ZERO}

var bones: Dictionary
var data: Dictionary
var ramps: Dictionary = {}


static func open(path: String) -> DrwBody:
	return make((load(path) as GDScript).get_script_constant_map().BODY)


static func make(from: Dictionary) -> DrwBody:
	var b := DrwBody.new()
	b.data = from
	b.bones = BONES.merged(from.get("bones", {}), true)
	for name: String in from.ramps:
		b.ramps[name] = DrwInk.ramp(from.ramps[name])
	return b


# --- painting ---------------------------------------------------------------------------------------------------------------------

## Draws a stance (px from the feet, looking right). `which`: "all", "body" (without cloth) or "over" (only what lies before live cloth).
func paint(s: Dictionary, size: Vector2i, feet: Vector2, which: String = "all") -> DrwInk:
	var ink := DrwInk.new(size.x, size.y)
	ink.lamp = Vector3(data.lamp[0], data.lamp[1], data.lamp[2]).normalized() if data.has("lamp") else ink.lamp
	ink.line = Color(data.get("line", "#170b20")).to_abgr32()
	for name: String in data.order:
		var side := name.right(2) if name.right(2) in ["_n", "_f"] else ""
		var group: Dictionary = data.groups.get(name, data.groups.get(name.trim_suffix(side), {}))
		var on: String = group.on
		if which == "over" and not name in data.get("over", []) or which == "body" and data.get("cloth", {}).has(on + side):
			continue
		var dim: float = -float(data.get("far", 0.42)) if side == "_f" else 0.0
		for part: Dictionary in group.parts:
			_part(ink, part, on, side, dim, s, feet)
	ink.outline()
	return ink


func _part(ink: DrwInk, part: Dictionary, on: String, side: String, dim: float, s: Dictionary, feet: Vector2) -> void:
	var cloth: bool = data.get("cloth", {}).has(on + side)
	var put := _onto(on + side, s, feet) if not cloth else Callable()
	if part.has("stamp"):
		ink.stamp(part.stamp, put.call(part.at), part.colours)
		return
	var outlines: Array[PackedVector2Array] = []
	var how := {"lift": float(part.get("lift", 0.0)) + dim * float(part.get("dim", 1.0))}
	for word: String in ["flat", "seam", "need", "steps"]:
		if part.has(word):
			how[word] = part[word]
	var folds := []
	if cloth:
		var line := PackedVector2Array()
		var under: Vector2 = s.under.get(on + side, Vector2.ZERO) * float(part.get("under", 0.0))
		var chain: PackedVector2Array = s.cloth[on + side]
		for i in chain.size():
			line.append(chain[i] + feet + under * i / (chain.size() - 1))
		if part.get("end", false):
			var way := line[-1] - line[-2]
			put = func(p: Array) -> Vector2: return line[-1] + Vector2(p[0], p[1]).rotated(way.angle())
		else:
			outlines.append(DrwInk.ribbon(line, part.ribbon))
			for f: Array in part.get("folds", []):         # along the middle of the cloth
				folds.append([line.slice(1, -1), f[0], f[1]])
	elif part.has("limb"):
		var ends: Array = s.lines[on + side]
		outlines.append(DrwInk.limb(ends[0] + feet, ends[1] + feet, part.limb[0], part.limb[1], part.limb[2] if part.limb.size() > 2 else 0.0))
	if outlines.is_empty():
		for shape: Variant in part.get("shapes", [part.get("shape", [])]):
			outlines.append(_outline(shape, put))
		for f: Array in part.get("folds", []):
			folds.append([_outline(f[0], put), f[1], f[2]])
	var holes := []
	for shape: Variant in part.get("holes", []):
		holes.append(_outline(shape, put))
	how.folds = folds
	how.holes = holes
	ink.part(outlines, ramps[part.ramp], part.get("round", 3.0), how)


func _outline(shape: Variant, put: Callable) -> PackedVector2Array:
	var points: Array = []
	if shape is Dictionary:
		var c: Array = shape.circle
		for p in DrwInk.circle(Vector2(c[0], c[1]), c[2], c[3] if c.size() > 3 else 1.0):
			points.append([p.x, p.y])
	else:
		points = shape
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(put.call(p))
	return out


## The way from a point on a bone to its place in the picture.
func _onto(bone: String, s: Dictionary, feet: Vector2) -> Callable:
	match bone:
		"trunk":
			var flutter: float = s.get("flutter", 0.0)
			return func(p: Array) -> Vector2: return on_trunk(s, Vector2(p[0], p[1]) + (Vector2(p[2], p[3]) * flutter if p.size() > 2 else Vector2.ZERO)) + feet
		"weapon":
			var fist: Vector2 = s.hand_n + feet
			return func(p: Array) -> Vector2:
				var x: float = p[0] * s.reach if p[0] > 0 else float(p[0])
				# In a fast swing the tip hangs back: the blade lies along its arc.
				return fist + Vector2(x, p[1]).rotated(deg_to_rad(s.blade - s.get("bow", 0.0) * maxf(x, 0.0) / float(bones.reach)))
		"head":
			return func(p: Array) -> Vector2: return s.head + feet + (Vector2(p[0], p[1]) * float(bones.head_size)).rotated(deg_to_rad(s.head_deg))
	if s.lines.has(bone):
		var ends: Array = s.lines[bone]
		var way: Vector2 = ends[1] - ends[0]
		return func(p: Array) -> Vector2:
			return ends[0] + feet + (Vector2(p[0], p[1]) if p.size() == 2 else Vector2(way.length() * p[0] + p[1], p[2])).rotated(way.angle())
	var at: Vector2 = s[bone] + feet                         # hand, foot
	return func(p: Array) -> Vector2: return at + Vector2(p[0], p[1]).rotated(deg_to_rad(s[bone + "_deg"]))


## All joints from the places a stance is made of (px from the feet): elbows and knees are found so that the bones keep their length.
func joints(p: Dictionary) -> Dictionary:
	var s := {"lean": 0.0, "curl": 0.0, "twist": 0.0, "blade": 0.0, "reach": 1.0, "head_deg": 0.0, "bend_n": 1.0, "bend_f": 1.0, "knee_n": -1.0, "knee_f": -1.0, "cloth": {}, "under": {}, "lines": {}}
	s.merge(p, true)
	s.neck = on_trunk(s, _v(bones.neck))
	for side: String in ["_n", "_f"]:
		var shoulder := on_trunk(s, _v(bones["shoulder" + side]) + Vector2(s.twist if side == "_n" else -s.twist, 0))
		var hip := on_trunk(s, _v(bones["hip" + side]))
		var hand: Vector2 = s["hand" + side]
		var foot: Vector2 = s["foot" + side]
		var elbow := DrwInk.knee(shoulder, hand, bones.upper, bones.lower, s["bend" + side])
		var knee := DrwInk.knee(hip, foot, bones.thigh, bones.shin, s["knee" + side])
		s["hand" + side + "_deg"] = rad_to_deg((hand - elbow).angle())
		s.lines.merge({"upper" + side: [shoulder, elbow], "lower" + side: [elbow, hand], "thigh" + side: [hip, knee], "shin" + side: [knee, foot]}, true)
	return s


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## A point of the upright trunk in this stance: it leans at the hip and curls more the higher it lies.
func on_trunk(s: Dictionary, p: Vector2) -> Vector2:
	var curl: float = s.get("curl", 0.0)
	if curl == 0.0 or p.y >= 0.0:
		return s.pelvis + p.rotated(deg_to_rad(s.lean))
	var high: float = -float(bones.neck[1])
	var part := minf(-p.y / high, 1.0)
	# The spine is an arc: four short pieces, each turned a little more.
	var at := Vector2.ZERO
	for i in 4:
		at += Vector2(0, p.y / 4.0).rotated(deg_to_rad(s.lean + curl * part * (i + 0.5) / 4.0))
	return s.pelvis + at + Vector2(p.x, 0).rotated(deg_to_rad(s.lean + curl * part))
