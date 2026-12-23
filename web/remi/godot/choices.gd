extends RefCounted
## remi.json: everything somebody chose in Remi Studio, in one small text. clean() makes whole and allowed choices of whatever comes in; the others turn
## them into the numbers and colours of the game. The page does the same in choices.js; both read choices.json, so all limits stand only there.
##   const Choices := preload("res://remi/choices.gd")
##   var c := Choices.new(path of choices.json); var mine: Dictionary = c.clean(JSON.parse_string(text)); c.numbers(mine.feel).jump_height

var all: Dictionary                    # choices.json


func _init(path: String = "") -> void:
	if path == "":
		path = (get_script() as Script).resource_path.get_base_dir().path_join("choices.json")
	all = JSON.parse_string(FileAccess.get_file_as_string(path))


## Whatever comes in, whole and allowed choices come out. What is missing or makes no sense becomes the first choice.
func clean(from: Variant) -> Dictionary:
	var c: Dictionary = from if from is Dictionary else {}
	var first: Dictionary = all.first
	var hero := _part(c, "hero")
	var world := _part(c, "world")
	var sound := _part(c, "sound")
	var feel := _part(c, "feel")
	var out := {
		"remi": int(all.version), "name": word(c.get("name")),
		"hero": {"look": _one(hero.get("look"), all.heroes, first.hero.look), "main": _colour(hero.get("main")), "second": _colour(hero.get("second"))},
		"world": {"mood": _one(world.get("mood"), all.moods, first.world.mood), "time": _one(world.get("time"), all.times, first.world.time)},
		"room": room(c.get("room")), "feel": {},
		"sound": {"tune": _one(sound.get("tune"), all.tunes, first.sound.tune), "music": _whole(sound.get("music"), 0, 10, first.sound.music), "loud": _whole(sound.get("loud"), 0, 10, first.sound.loud)},
		"way": way(c.get("way"))}
	for key: String in all.feel:
		out.feel[key] = _whole(feel.get(key), 0, 100, first.feel[key])
	return out


func _part(c: Dictionary, key: String) -> Dictionary:
	return c[key] if c.get(key) is Dictionary else {}


func _one(v: Variant, of: Dictionary, otherwise: String) -> String:
	return v if v is String and of.has(v) else otherwise


func _colour(v: Variant) -> String:
	return v if v is String and (v == "own" or all.colours.has(v)) else "own"


func _whole(v: Variant, low: int, high: int, otherwise: float) -> int:
	return clampi(roundi(v), low, high) if (v is float or v is int) and is_finite(v) else int(otherwise)


## A name in the letters that the game can draw.
func word(v: Variant) -> String:
	var out := ""
	for sign_: String in (v if v is String else ""):
		if sign_.to_upper() in all.name.signs and out.length() < int(all.name.most) and not (sign_ == " " and (out == "" or out.ends_with(" "))):
			out += sign_
	out = out.strip_edges()
	return out if out != "" else all.name.first


## 24 lines of 60 signs with walls all round, one start, one light, and not more coins and foes than the room bears.
func room(v: Variant) -> Array:
	var wide := int(all.room.wide)
	var high := int(all.room.high)
	if not v is Array or v.size() != high or not v.all(func(l: Variant) -> bool: return l is String and l.length() == wide):
		return all.room.first.duplicate()
	var left := {"P": 1, "G": 1, "o": int(all.room.coins), "f": int(all.room.foes)}
	for hidden: String in all.room.hidden:
		left[hidden] = 1 if not hidden in "lw" else 99
	var out: Array = []
	for y in high:
		var line := ""
		for x in wide:
			var c: String = v[y][x]
			if x == 0 or y == 0 or x == wide - 1 or y == high - 1:
				c = "#"
			elif not all.signs.has(c) and not c in all.room.hidden:
				c = "."
			elif left.has(c):
				left[c] -= 1
				if left[c] < 0:
					c = "."
			line += c
		out.append(line)
	for y in high:                         # a lamp and a cloth hang from something
		for x in wide:
			if out[y][x] in ["l", "w"] and not (out[y - 1][x] in ["#", "-"]):
				out[y] = out[y].left(x) + "." + out[y].substr(x + 1)
	return out if left.P <= 0 and left.G <= 0 else all.room.first.duplicate()


## The way that was found through the room (way.js): [[x, y, [[buttons, steps], ...]], ..., [x, y]]. Empty: nobody has found one.
func way(v: Variant) -> Array:
	var out: Array = []
	if not v is Array or v.size() > 80:
		return []
	for leg: Variant in v:
		if not leg is Array or leg.size() < 2 or not leg.slice(0, 2).all(_number) or (leg.size() > 2 and not (leg[2] is Array and leg[2].size() <= 40 and leg[2].all(_press))):
			return []
		out.append([int(leg[0]), int(leg[1])] + ([leg[2].map(func(p: Array) -> Array: return [int(p[0]) & 0x3ff, clampi(int(p[1]), 1, 600)])] if leg.size() > 2 else []))
	return out


func _press(p: Variant) -> bool:
	return p is Array and p.size() == 2 and p.all(_number)


func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v) and absf(v) < 10000.0


# --- what they mean in the game ---------------------------------------------------------------------------------------------------

## The sliders as numbers of ActFeel, and BLOW and SHAKE: how many times the tested weight and shake.
func numbers(feel: Dictionary) -> Dictionary:
	var out := {}
	for key: String in all.feel:
		for number: String in all.feel[key].at:
			var at: Array = all.feel[key].at[number]
			var v := float(feel[key]) / 50.0
			var n: float = lerpf(at[0], at[1], v) if v <= 1.0 else lerpf(at[1], at[2], v - 1.0)
			out[number] = roundi(n) if number == "rise_steps" else snappedf(n, 0.01)
	return out


## The ramps of a hero in the chosen colours.
func hero_ramps(hero: Dictionary, own: Dictionary) -> Dictionary:
	var out := own.duplicate(true)
	var zones: Array = all.heroes[hero.look].zones
	for i in zones.size():
		var chosen: String = [hero.main, hero.second][i]
		if chosen != "own":
			for name: String in zones[i][1]:
				out[name] = all.colours[chosen].ramp.duplicate()
	return out


## The ramps of the place: air, sun, cloth, as in place.gd.
func world_ramps(world: Dictionary) -> Dictionary:
	var w: Dictionary = all.worlds[world.mood][world.time]
	return {"air": w.air, "sun": all.times[world.time].sun, "cloth": w.cloth}


## A room drawn by hand, not the one of the start.
func is_drawn(lines: Array) -> bool:
	return lines != all.room.first
