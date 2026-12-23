class_name MchFaults
extends RefCounted
## Reads the data of a machine and says in words what is wrong with it, before anybody waits for its pictures.

const PART: Array[String] = ["id", "on", "joint", "hp", "shape", "aims", "breaks", "leaves"]
const LEAST: Dictionary = {"tube": 6, "ball": 3, "wheel": 3, "lamp": 3, "slit": 4, "grille": 5, "track": 4, "leg": 10}          # numbers of a stroke


static func of(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for word: String in ["name", "ramps", "parts"]:
		if not data.has(word):
			out.append("it has no \"%s\"" % word)
		elif word != "name" and (not data[word] is Array or data[word].is_empty()):
			out.append("\"%s\" is a list [ ... ] with something in it" % word)
	if not out.is_empty():
		return out
	for i: int in data.ramps.size():
		if not data.ramps[i] is Array or data.ramps[i].size() < 4 or not data.ramps[i].all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)):
			out.append("ramp %d needs four or five colours from dark to light, such as \"#3a4a66\"" % i)
	for i: int in data.parts.size():
		if not data.parts[i] is Dictionary or not data.parts[i].get("id") is String or data.parts[i].id == "":
			out.append("part %d is no { ... } with an \"id\"" % i)
	if not out.is_empty():
		return out
	var ids: Array = data.parts.map(func(p: Dictionary) -> String: return p.id)
	var mains: Array = data.parts.filter(func(p: Dictionary) -> bool: return not p.has("on"))
	if mains.size() != 1:
		out.append("%d parts have no \"on\": exactly one, the hull, sits on nothing" % mains.size())
	elif not mains[0].has("hp"):
		out.append("the hull '%s' has no \"hp\": the machine could not be beaten" % mains[0].id)
	for p: Dictionary in data.parts:
		out.append_array(_part(p, data, ids))
	out.append_array(_ends(data))
	return out


static func _part(p: Dictionary, data: Dictionary, ids: Array) -> Array[String]:
	var out: Array[String] = []
	if ids.count(p.id) > 1:
		out.append("every part needs an id of its own, '%s' is there %d times" % [p.id, ids.count(p.id)])
	if p.has("on") and not p.on in ids:
		out.append("%s sits on '%s', and there is no such part" % [p.id, p.on])
	elif _ring(p, data):
		out.append("%s sits on '%s', and that sits on it again: they go round in a ring. One of them sits on the hull" % [p.id, p.on])
	if not _number(p.get("hp", 1)):
		out.append("%s: \"hp\" is a number such as 18, without quotes" % p.id)
	if p.has("joint") and not _numbers(p.joint, 2, 2):
		out.append("%s: \"joint\" is two numbers [x, y]" % p.id)
	if p.has("aims") and (not _numbers(p.aims, 2, 2) or p.aims[0] >= p.aims[1]):
		out.append("%s: \"aims\" is two angles, lowest first, such as [-60, 30]; -90 is up" % p.id)
	if not p.get("breaks", "flies") in ["flies", "falls", "hangs"]:
		out.append("%s breaks as '%s': only flies, falls, hangs" % [p.id, p.breaks])
	if not p.get("shape") is Array or p.shape.is_empty():
		out.append("%s: \"shape\" is a list of strokes, and it is not there" % p.id)
		return out
	for s: Variant in p.shape:
		if not s is Array or s.size() < 3 or not s[0] is String or not _number(s[1]):
			out.append("%s: a stroke is [word, number of the ramp, [numbers]], this one is %s" % [p.id, s])
		elif not s[0] in MchPaint.WORDS:
			out.append("%s: there is no stroke '%s', only %s" % [p.id, s[0], ", ".join(MchPaint.WORDS)])
		elif s[1] < 0 or s[1] >= data.ramps.size():
			out.append("%s: '%s' asks for ramp %d, there are 0 to %d" % [p.id, s[0], s[1], data.ramps.size() - 1])
		elif not _numbers(s[2]):
			out.append("%s: '%s' has something in its list that is no number: %s" % [p.id, s[0], s[2]])
		elif s[0] in MchPaint.PAIRS and s[2].size() % 2 == 1 or s[0] == "tube" and s[2].size() % 3 != 0 or s[2].size() < LEAST.get(s[0], 2):
			out.append("%s: '%s' has %d numbers. See the head of kit/mech/mch_paint.gd" % [p.id, s[0], s[2].size()])
		elif s[0] in ["poly", "soft"] and s.size() > 3 and not _number(s[3]):
			out.append("%s: '%s' ends with a number, how round it is, not with %s" % [p.id, s[0], s[3]])
	return out


## Its states, its wreck, its seat.
static func _ends(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var states: Variant = data.get("states", [])
	if not states is Array or not states.all(func(s: Variant) -> bool: return s is Dictionary):
		out.append("\"states\" is a list of { ... }")
		states = []
	var last := 1.0
	for s: Dictionary in states:
		for word: String in ["dents", "smoke", "fire", "tilt"]:
			if not _number(s.get(word, 0)):
				out.append("states: \"%s\" is a number, without quotes" % word)
		if not _number(s.get("below")) or s.below >= last or s.below <= 0.0:
			out.append("states go down: each \"below\" is a number smaller than the one before, between 1 and 0")
			break
		last = s.below
	for word: String in ["wreck", "ride"]:
		if not data.get(word, {}) is Dictionary:
			out.append("\"%s\" is { ... }" % word)
			return out
	var wreck: Dictionary = data.get("wreck", {})
	if not wreck.get("blast", "fuel") in BngStorm.BURSTS:
		out.append("wreck: there is no blast '%s', only %s" % [wreck.blast, ", ".join(BngStorm.BURSTS.keys())])
	var keeps: Variant = wreck.get("keeps", [])
	if not keeps is Array:
		out.append("wreck: \"keeps\" is a list of parts that stay with it, [\"far_legs\"]")
	else:
		for id: Variant in keeps:
			if not data.parts.any(func(p: Dictionary) -> bool: return p.get("id") == id):
				out.append("wreck: it keeps '%s', and there is no such part" % id)
	for word: String in ["burns", "tilt", "dents"]:
		if not _number(wreck.get(word, 0)):
			out.append("wreck: \"%s\" is a number, without quotes" % word)
	if data.has("ride") and (not _numbers(data.ride.get("seat"), 2, 2) or not _number(data.ride.get("enter", 1))):
		out.append("ride: \"seat\" is two numbers [x, y] from the feet, \"enter\" is steps")
	return out


## Does it sit on itself, over others?
static func _ring(p: Dictionary, data: Dictionary) -> bool:
	var at := p
	for i: int in data.parts.size():
		var under: Array = data.parts.filter(func(other: Dictionary) -> bool: return other.id == at.get("on"))
		if under.is_empty():
			return false
		at = under[0]
		if at.id == p.id:
			return true
	return false


static func _number(v: Variant) -> bool:
	return v is float or v is int


static func _numbers(v: Variant, least: int = 0, most: int = 9999) -> bool:
	return v is Array and v.size() >= least and v.size() <= most and v.all(_number)


## Not wrong, but not good: a state nobody would notice, a sheet that a phone can not load.
static func dull(data: Dictionary, sheet: MchSheet) -> Array[String]:
	var out: Array[String] = []
	var size := sheet.image.get_size() if sheet.image != null else Vector2i(sheet.texture.get_size())
	if maxi(size.x, size.y) > MchSheet.MOST:
		out.append("its sheet has %d x %d px, many phones load no more than %d. next: a smaller scale=, or fewer parts with \"aims\"" % [size.x, size.y, MchSheet.MOST])
	for p: Dictionary in data.parts:
		for word: String in p.keys().filter(func(w: String) -> bool: return not w in PART):
			out.append("%s has the word '%s', and nobody reads it. The words of a part: %s" % [p.id, word, ", ".join(PART)])
	for i: int in data.get("states", []).size():
		var other := MchWound.changed(sheet.whole(data, i), sheet.whole(data, i + 1))
		if other < 0.06:
			out.append("state %d changes only %d %% of the outline, a player may miss it. next: more \"dents\" or \"tilt\"" % [i + 1, int(other * 100)])
	return out
