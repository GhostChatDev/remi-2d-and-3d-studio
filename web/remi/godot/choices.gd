extends RefCounted
## remi.json: everything somebody chose in Remi Game Studio, in one small text. clean() makes whole and allowed choices of whatever comes in; the others turn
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
	var kind := _one(c.get("kind"), all.games, "side-action")
	var out := {
		"remi": int(all.games[kind].since), "name": word(c.get("name")),
		"hero": {"look": _one(hero.get("look"), all.heroes, first.hero.look), "main": _colour(hero.get("main")), "second": _colour(hero.get("second"))},
		"world": {"mood": _one(world.get("mood"), all.moods, first.world.mood), "time": _one(world.get("time"), all.times, first.world.time)},
		"room": room(c.get("room"), kind), "feel": {},
		"sound": {"tune": _one(sound.get("tune"), all.tunes, first.sound.tune), "music": _whole(sound.get("music"), 0, 10, first.sound.music), "loud": _whole(sound.get("loud"), 0, 10, first.sound.loud)},
		"noises": noises(c.get("noises")), "moves": moves(c.get("moves"), kind), "way": way(c.get("way"))}
	for key: String in all.feel:
		out.feel[key] = _whole(feel.get(key), 0, 100, first.feel[key])
	if kind != "side-action":                # a game of the first kind stays the same text as ever
		out.kind = kind
	for dials: String in ["road", "gun", "halls", "bout"]:    # only some kinds have them
		if all.games[kind].has(dials):
			out[dials] = {}
			for key: String in all.games[kind][dials]:
				out[dials][key] = _whole(_part(c, dials).get(key), 0, 100, 50)
	for a: Array in [["arm", all.arms], ["gun", all.guns]]:      # only what somebody gave him; an older Remi does not know them
		if hero.get(a[0]) is String and a[1].has(hero[a[0]]):
			out.hero[a[0]] = hero[a[0]]
			out.remi = maxi(out.remi, 7)
	var drawn := things(c.get("things"), rules(kind).wide) if all.games[kind].room else []
	if not drawn.is_empty():                 # an older Remi does not know them, and says so
		out.things = drawn
		out.remi = maxi(out.remi, int(all.things.since))
	return out


## What he holds: his own, or what somebody gave him.
func arm(hero: Dictionary) -> String:
	return hero.arm if hero.get("arm", "own") != "own" else all.heroes[hero.look].arm


func gun_of(hero: Dictionary) -> String:
	return hero.gun if hero.get("gun", "own") != "own" else "pistol"


## The colours of a weapon that is painted like a part of him (the pencil like the apron): [] as it is drawn.
func ink(hero: Dictionary) -> Array:
	if hero.look != "remi" or arm(hero) != "pencil" or hero.second == "own":
		return []
	return Array(all.colours[hero.second].ramp).slice(-5).map(func(c: String) -> String: return c.trim_prefix("#"))


## Drawings that stand in the room, as things() in choices.js: each whole, or not at all.
func things(v: Variant, wide: int) -> Array:
	var out: Array = []
	for t: Variant in v if v is Array else []:
		if out.size() >= int(all.things.most) or not t is Dictionary or not t.get("colours") is Array or not t.get("rows") is Array:
			continue
		var many: int = t.colours.size()
		var high: int = t.rows.size()
		if many < 1 or many > 15 or high < 1 or high > int(all.things.px) or not t.colours.all(func(c: Variant) -> bool: return c is String and c.length() == 6 and _only(c, "0123456789abcdef")):
			continue
		var across: int = t.rows[0].length() if t.rows[0] is String else 0
		var signs := "." + "0123456789abcde".left(many)
		if across < 1 or across > int(all.things.px) or not t.rows.all(func(r: Variant) -> bool: return r is String and r.length() == across and _only(r, signs)):
			continue
		var name_ := ""
		for c: String in (t.name if t.get("name") is String else ""):
			if name_.length() < 20 and _only(c.to_lower(), "abcdefghijklmnopqrstuvwxyz0123456789 -") and c.length() == 1 and c.unicode_at(0) < 128 and not (c == " " and (name_ == "" or name_.ends_with(" "))):
				name_ += c
		name_ = name_.strip_edges()
		out.append({"name": name_ if name_ != "" else "Thing", "x": _whole(t.get("x"), 1, wide - 2, 1), "y": _whole(t.get("y"), 1, int(all.room.high) - 2, 1), "colours": t.colours.duplicate(), "rows": t.rows.duplicate()})
	return out


func _only(text: String, signs: String) -> bool:
	for c in text:
		if not c in signs:
			return false
	return true


## The dials of a road as GameRoad.MANY: 1 is as tested, 0 never, 2 twice as often.
static func many(road: Dictionary) -> Dictionary:
	var out := {}
	for thing: String in road:
		out[thing] = road[thing] / 50.0
	return out


## The dials of a gun as GameKitchen.TIMES, or those of a castle as GameHalls.TIMES: how many times the tested number.
func times(dials: Dictionary, of: Dictionary = all.games["run-shoot"].gun) -> Dictionary:
	var out := {}
	for thing: String in dials:
		out[thing] = snappedf(_between(of[thing][3], dials[thing]), 0.01)
	return out


## A dial between its numbers at 0, 50 and 100.
static func _between(at: Array, dial: float) -> float:
	return lerpf(at[0], at[1], dial / 50.0) if dial <= 50.0 else lerpf(at[1], at[2], dial / 50.0 - 1.0)


## Own sounds: only events and kinds that there are, four dials from 0 to 100. The making: sounds.gd.
func noises(v: Variant) -> Dictionary:
	var out := {}
	for id: String in all.noises:
		var how: Variant = v.get(id) if v is Dictionary else null
		if how is Dictionary and _one(how.get("kind"), all.kinds, "") != "":
			out[id] = {"kind": how.kind}
			for dial: String in all.dials:
				out[id][dial] = _whole(how.get(dial), 0, 100, 50)
	return out


func _part(c: Dictionary, key: String) -> Dictionary:
	return c[key] if c.get(key) is Dictionary else {}


func _one(v: Variant, of: Dictionary, otherwise: String) -> String:
	return v if v is String and of.has(v) else otherwise


func _colour(v: Variant) -> String:
	return v if v is String and (v == "own" or all.colours.has(v)) else "own"


func _whole(v: Variant, low: int, high: int, otherwise: float) -> int:
	return roundi(clampf(v, low, high)) if (v is float or v is int) and is_finite(v) else int(otherwise)


## A name in the letters that the game can draw.
func word(v: Variant) -> String:
	var out := ""
	for sign_: String in (v if v is String else ""):
		if sign_.to_upper() in all.name.signs and out.length() < int(all.name.most) and not (sign_ == " " and (out == "" or out.ends_with(" "))):
			out += sign_
	out = out.strip_edges()
	return out if out != "" else all.name.first


## What may stand in a room of this kind of game, as rules() in choices.js. open: the sky is above it, and where no block lies in the line of the ground there is a gap.
func rules(kind: String) -> Dictionary:
	var game: Dictionary = all.games[kind]
	var own: Dictionary = game.get("signs", {})
	return {"wide": int(game.get("wide", all.room.wide)), "open": game.get("open", false), "signs": all.signs.merged(own, true),
		"most": {"P": 1, "G": 1, "o": int(all.room.coins), "f": int(all.room.foes)}.merged(game.get("most", {}), true),
		"first": game.starts.values()[0].game.room if game.room and game.has("starts") else all.room.first}


## 24 lines of signs with walls all round, one start, one light, and not more coins and foes than the room bears.
func room(v: Variant, kind: String = "side-action") -> Array:
	var of := rules(kind)
	var wide: int = of.wide
	var high := int(all.room.high)
	if not v is Array or v.size() != high or not v.all(func(l: Variant) -> bool: return l is String and l.length() == wide):
		return of.first.duplicate()
	var left: Dictionary = of.most
	for hidden: String in all.room.hidden:
		left[hidden] = 1 if not hidden in "lw" else 99
	var out: Array = []
	for y in high:
		var line := ""
		for x in wide:
			var c: String = v[y][x]
			if x == 0 or x == wide - 1:
				c = "#"
			elif y == 0:
				c = "." if of.open else "#"
			elif y == high - 1:
				c = "#" if not of.open or out[y - 1][x] in ["#", "^"] else "."
			elif not of.signs.has(c) and not c in all.room.hidden:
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
	return out if left.P <= 0 and left.G <= 0 else of.first.duplicate()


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


## Own moves of the hero: {clip: [{"at": step, "pose": {channel: number or numbers}, "ease", "hold"}, ...]}. A clip without a pose is left out.
func moves(v: Variant, kind: String = "") -> Dictionary:
	var out := {}
	var known := table(kind)
	for clip: String in known:
		if v is Dictionary and v.get(clip) is Array:
			var keys := _keys(v[clip], known[clip])
			if not keys.is_empty():
				out[clip] = keys
	return out


## Every move there is, or those of one kind of game: some kinds have more than the others.
func table(kind: String = "") -> Dictionary:
	var out: Dictionary = all.moves.duplicate()
	for id: String in all.games if kind == "" else [kind]:
		out.merge(all.games[id].get("moves", {}))
	return out


func _keys(v: Array, about: Dictionary) -> Array:
	var out: Array = []
	var taken := {}
	for k: Variant in v.slice(0, 64):
		if not k is Dictionary or not _number(k.get("at")) or not k.get("pose") is Dictionary:
			continue
		var at := _tenth(k.at, 0.0 if about.loop else -1.0, about.steps - 1.0)
		var pose := {}
		for name: String in all.pose:
			var c: Variant = _channel(k.pose.get(name), all.pose[name])
			if c != null:
				pose[name] = c
		if taken.has(at) or pose.is_empty() or out.size() >= int(all.keys):
			continue
		taken[at] = true
		out.append({"at": at, "pose": pose, "ease": _one(k.get("ease"), all.eases, "flow" if about.loop else "both"), "hold": _tenth(k.hold, 0.0, about.steps) if _number(k.get("hold")) else 0.0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	for i in out.size():
		out[i].hold = _tenth((out[i + 1].at if i + 1 < out.size() else float(about.steps)) - out[i].at - 0.5, 0.0, out[i].hold)
	return out


func _tenth(v: float, low: float, high: float) -> float:
	return clampf(roundf(v * 10.0) / 10.0, low, high)


func _channel(v: Variant, of: Array) -> Variant:
	var list: Array = v if v is Array else [v]
	if list.size() != of.size() or not list.all(_number):
		return null
	var out := []
	for i in list.size():
		out.append(clampf(roundf(list[i] * 1000.0) / 1000.0, of[i][0], of[i][1]))
	return out if out.size() > 1 else out[0]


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
				if own.has(name):                          # a body that is lent to him has other clothes
					out[name] = dyed(all.colours[chosen].ramp, own[name].size())
	return out


## A colour of the page as cloth or steel of the arcade look: so many tones, and the dark ones darker. The same as Remi.dyed in page/choices.js.
static func dyed(ramp: Array, many: int) -> Array:
	var out := []
	for i in many:
		var at := i * (ramp.size() - 1) / float(many - 1)
		var a := Color(ramp[int(at)])
		var b := Color(ramp[mini(int(at) + 1, ramp.size() - 1)])
		var part := at - int(at)
		var light := 0.62 + 0.38 * i / float(many - 1)
		var c := [[a.r8, b.r8], [a.g8, b.g8], [a.b8, b.b8]].map(func(n: Array) -> int: return int(floorf((n[0] + (n[1] - n[0]) * part) * light + 0.5)))
		out.append("#%02x%02x%02x" % c)
	return out


## An own move in the words of the kit (kit/draw/drw_moves.gd): the length, the phases and the floor stay those of the tested one, so the rules do not change.
func kit_move(clip: String, keys: Array) -> Dictionary:
	var about: Dictionary = table()[clip]
	var out: Dictionary = _steps(about.kit)
	out.keys = keys.map(func(k: Dictionary) -> Array:
		return [float(k.at) / about.steps if about.loop else float(k.at), k.pose, {"ease": k.ease} if k.hold == 0.0 else {"ease": k.ease, "hold": k.hold}])
	return out


## JSON knows no whole numbers, the kit counts steps with them.
static func _steps(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for key: String in v:
			out[key] = _steps(v[key])
		return out
	if v is Array:
		return v.map(_steps)
	return int(v) if v is float and v == floorf(v) else v


## The ramps of the place: air, sun, cloth, as in place.gd.
func world_ramps(world: Dictionary) -> Dictionary:
	var w: Dictionary = all.worlds[world.mood][world.time]
	return {"air": w.air, "sun": all.times[world.time].sun, "cloth": w.cloth}


## A room of one's own, not that of the starter, whose tests know their way through it.
func is_drawn(lines: Array, kind: String = "side-action") -> bool:
	return lines != (all.room.starter if kind == "side-action" else rules(kind).first)
