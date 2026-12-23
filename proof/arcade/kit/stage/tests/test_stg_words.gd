extends TestKit
## From a sentence to a place: what is heard, what is told as not understood, and that every place and thing there is a word for can be painted.

const MAP: Array = [
	"##############################", "#                            #", "#                            #", "#                            #", "#                            #", "#                            #",
	"#                            #", "#                            #", "#                            #", "#                            #", "#                            #", "#        ,'##',              #",
	"#      ,'######',            #", "#P    #############          #", "##############################", "##############################", "##############################"]


func run() -> void:
	_same_everywhere()
	_heard()
	_of_what()
	_words()
	_paints()
	_changes()
	_beside()
	_lamps()
	_room()
	_kept()


func _heard() -> void:
	var said := StgWords.listen("A flooded library, two tall windows, chandeliers, dust.")
	check(said.place == "library" and said.things.keys() == ["flooded", "window", "chandelier", "dust"] and said.unheard.is_empty(), "the sentence of the contract is understood: %s" % said)
	check(said.things.window.n == 2 and said.things.window.big == 1.35 and said.things.chandelier.n == -1, "two, and tall")
	said = StgWords.listen("a cold crypt with three blue torches, a broken column and no chains, seven elephants")
	check(said.place == "crypt" and said.mood == "cold" and said.things.torch.n == 3 and said.things.torch.flame == "blue" and said.things.column.broken and said.things.chain.n == 0, "how many, what colour, broken, and none: %s" % said.things)
	check(said.unheard == ["seven", "elephants"], "a word it does not know is told: %s" % [said.unheard])


## What is said of a thing is of this thing, what is said of the place is of all; and what can not be done is told.
func _of_what() -> void:
	for c: Array in [
			["a library at night, two golden chandeliers", "library", "night", {"chandelier": [2, "gold"]}, []],
			["a cold crypt, three red banners", "crypt", "cold", {"banner": [3, "red"]}, []],
			["a library full of books", "library", "night", {"shelf": [5, "fire"]}, []],
			["a hall, three red lanterns", "hall", "night", {"lantern": [3, "red"]}, []],
			["a red hall, two torches", "hall", "ember", {"torch": [2, "fire"]}, []],
			["a green hall with blue torches", "hall", "green", {"torch": [-1, "blue"]}, []],
			["a chapel at dusk with a full moon", "hall", "dusk", {"moon": [1, "fire"]}, []],
			["a hall with a red carpet", "hall", "night", {}, ["red", "carpet"]],
			["a cave, three frozen trees", "cave", "cold", {"tree": [3, "fire"]}, ["frozen"]],
			["a hall, dark columns, a pair of burning torches", "hall", "night", {"column": [-1, "fire"], "torch": [2, "fire"]}, ["dark"]],
			["a crypt without windows and chains, one candle", "crypt", "green", {"window": [0, "fire"], "chain": [0, "fire"], "candle": [1, "fire"]}, []],
			["a burning library", "library", "ember", {"fire": [-1, "fire"]}, []],
			["a burning hall, one fire", "hall", "ember", {"fire": [1, "fire"]}, []],
			["a cave under a castle", "cave", "cold", {}, ["castle"]]]:
		var said := StgWords.listen(c[0])
		var place := StgWords.place(c[0])
		var things := {}
		for t: String in said.things:
			things[t] = [said.things[t].n, said.things[t].flame]
		check(said.place == c[1] and place.heard.mood == c[2] and things == c[3] and said.unheard == c[4] and said.power == 1.0, "\"%s\": %s, %s, %s, not heard: %s" % [c[0], said.place, place.heard.mood, things, said.unheard])
	var wet := StgWords.listen("a dark flooded crypt, green torches")
	check(wet.power < 0.7 and wet.things.has("flooded") and wet.unheard.is_empty(), "flooded is said of the place too")
	check(StgWords.listen("a dark crypt").power < 0.7 and StgWords.listen("a hall, bright").power > 1.2, "a dark place is dark, and a word that stands alone is of the place")
	var red := StgBake.bake(StgWords.place("a hall, two red banners"))
	check(red.problems.is_empty() and red.json.ramps.has("red"), "and a red banner has red to be painted with")
	check(StgWords.place("a ruined hall").heard.things.column.broken, "in a ruined hall the columns are broken")


## No word of the list may be a promise that is not kept.
func _words() -> void:
	var known := StgWords.known()
	var bad: Array = []
	for w: String in known.things:
		var said := StgWords.listen("a hall, " + w)
		if said.things.size() != 1 or not said.unheard.is_empty():
			bad.append(w)
	for w: String in known.places:
		var said := StgWords.listen("an old " + w)
		if said.place != StgWords.PLACE_WORDS.get(w, w) or not said.unheard.is_empty():
			bad.append(w)
	for w: String in known.moods:
		if StgWords.listen("a %s hall" % w).mood == "":
			bad.append(w)
	for w: String in known.colours:
		if StgWords.listen("a %s hall" % w).mood == "" or StgWords.listen("a hall, two %s torches" % w).mood != "" or not StgWords.listen("a hall, a %s bell" % w).unheard.is_empty():
			bad.append(w)
	check(bad.is_empty(), "every word of known() does something: %s" % [bad])
	for t: String in StgThings.PAINTED:
		check(StgThings.new().has_method("_" + t) and t in StgThings.ON.wall + StgThings.ON.middle, "%s can be painted" % t)


func _paints() -> void:
	for name: String in StgWords.PLACES:
		var place := StgWords.place("a %s, moon, fog, two torches" % name, {"size": [700, 300], "seed": 4})
		var made := StgBake.bake(place)
		check(made.problems.is_empty() and FileAccess.file_exists(StgGround.PLACE + place.ground + ".json"), "a %s is painted, on %s %s" % [name, place.ground, made.problems])
		check(_plain(place), "and it is only data, to be kept as JSON")
	var all := StgBake.bake(StgWords.place("a hall, " + ", ".join(StgThings.PAINTED + StgThings.HANGS)))
	check(all.problems.is_empty(), "all things in one room %s" % [all.problems])


func _plain(v: Variant) -> bool:
	if v is Dictionary:
		return v.values().all(_plain) and v.keys().all(_plain)
	return v.all(_plain) if v is Array else v is String or v is int or v is float or v is bool


func _open(place: Dictionary) -> int:
	var data: PackedByteArray = StgBake.bake(place).images.wall.get_data()
	var n := 0
	for i in range(0, data.size(), 3):
		n += int(data[i] == StgInk.EMPTY)
	return n


func _changes() -> void:
	var none := _open(StgWords.place("a hall, no windows"))
	var one := _open(StgWords.place("a hall, one window"))
	var two := _open(StgWords.place("a hall, two windows"))
	var tall := _open(StgWords.place("a hall, two huge windows"))
	check(none == 0 and one > 1500 and two > one * 1.8 and tall > two * 1.2, "one, two and two huge windows let see more and more: %s" % [[none, one, two, tall]])
	var a := StgWords.place("a cave", {"seed": 1})
	check(a == StgWords.place("a cave", {"seed": 1}) and a != StgWords.place("a cave", {"seed": 2}), "the same words and seed are the same place, another seed another")
	check(StgWords.place("a hall").ramps.main != StgWords.place("a burning hall").ramps.main, "a mood is other colours")


## Things stand beside each other, not before each other, and nothing dark is near where one fights.
func _beside() -> void:
	var worst := ""
	var seen := 0
	for turn in 12:
		var paint := StgThings.new()
		paint.size = Vector2i(480 if turn % 2 == 0 else 960, 270)
		paint.floor_y = 230
		paint.dice.seed = turn
		paint.things = StgWords.place("a hall, two windows, a statue, a banner, a gear, two columns, two torches").heard.things
		paint.build()
		paint.layers()
		for a in paint._taken:
			for b in paint._taken:
				if a.w == 0.5 and a.z < 100.0 and is_equal_approx(b.w, paint.DEPTH.middle):
					seen += 1
					var camera := clampf(paint_middle(b, paint.size.x) - 240.0, 0.0, paint.size.x - 480.0)
					var into := a.y + b.y - absf(a.x - camera * a.w - b.x + camera * b.w)
					if into > minf(a.y, b.y) * 1.2:
						worst += "%d: %s before %s, " % [turn, b, a]
	check(worst == "" and seen > 100, "no statue, gear or column hides what is on the wall behind it: %s" % worst)
	var paint := StgThings.new()
	paint.size = Vector2i(480, 270)
	paint.floor_y = 230
	paint.things = StgWords.place("a ruin, three trees, an arch, two statues").heard.things
	paint.build()
	paint.layers()
	check(paint._taken.filter(func(t: Vector4) -> bool: return is_equal_approx(t.w, paint.DEPTH.middle)).size() == 5, "what was asked for is there, also where it is crowded")
	var near: Dictionary = StgWords.place("a hall", {"size": [2400, 270]}).layers[-1]
	var middle: Image = StgBake.bake({"size": [2400, 270], "ramps": {"night": StgWords.MOODS.night}, "light": {}, "layers": [near]}).images.near
	var full := 0
	for x in range(100, middle.get_width() - 100):
		full += int(middle.get_pixel(x, 150).r8 != StgInk.EMPTY)
	check(near.name == "near" and full == 0, "nothing close and black stands in the middle of a long room: %d px" % full)


func paint_middle(b: Vector4, wide: int) -> float:
	return b.x if b.x <= 240.0 or wide <= 480 else minf((b.x - 240.0 * (1.0 - b.w)) / b.w, wide)


func _lamps() -> void:
	var map := ActMap.make(MAP)
	var place := StgWords.place("a hall, two torches, one candle, a green lantern", {"map": map, "seed": 3})
	var shows: Array = place.lamps.map(func(l: Dictionary) -> String: return l.shows)
	check(shows == ["torch", "torch", "candle", "lantern"], "as many lamps as were said: %s" % [shows])
	var stands := true
	for l: Dictionary in place.lamps:
		var ground := map.floor_at(l.at[0], l.at[1])
		if l.shows == "torch":
			stands = stands and l.at[1] + l.stand == ground
		elif l.shows == "candle":
			stands = stands and l.at[1] + 7 == ground
		else:
			stands = stands and l.at[1] - 14 - l.long == 16 and l.ramp == "green"
	check(StgWords.place("a cave, two chandeliers", {"map": map}).lamps.filter(func(l: Dictionary) -> bool: return l.shows == "candles").size() == 2, "a chandelier gives light too")
	check(stands, "torches and candles stand on the ground, also on a hill, and the lantern hangs from the ceiling")
	map.free()
	map = ActMap.make(["#".repeat(60), "#".repeat(60)] + range(9).map(func(_i: int) -> String: return " ".repeat(60)) + [" ".repeat(8) + "----   ".repeat(7) + "   "] + range(3).map(func(_i: int) -> String: return " ".repeat(60)) + [" ".repeat(13) + "^^^^          ".repeat(3) + "     ","#".repeat(60)])
	var through := 0
	var lit := 0
	var close := INF
	var spiked := 0
	var inside := true
	for seed_number in 6:
		var before := {"shows": ""}
		for l: Dictionary in StgWords.place("a hall, two torches, two lanterns", {"map": map, "seed": seed_number}).lamps:
			lit += 1
			if l.shows == before.shows:
				close = minf(close, absf(l.at[0] - before.at[0]))
			before = l
			inside = inside and l.at[0] > 12 and l.at[0] < 60 * 16 - 12
			through += int(range(2, 15).any(func(y: int) -> bool: return map.kind(int(l.at[0]) / 16, y) == ActMap.ONE_WAY))
			spiked += int(l.shows == "torch" and map.kind(int(l.at[0]) / 16, 15) == ActMap.SPIKES)
	check(lit > 20 and through == 0, "no lantern hangs through a plank and no torch burns under one where there is a better place: %d of %d" % [through, lit])
	check(spiked == 0, "and no torch stands in spikes: %d" % spiked)
	check(inside, "none hangs in the wall at the end of the room")
	check(close > 120.0, "and two of a kind do not crowd: %d px at least" % close)
	map.free()


func _room() -> void:
	StgGround.folder = "user://test_words"
	var map := ActMap.make(MAP)
	var room := StgWords.room(StgWords.place("a dark forge, two fires, dust", {"map": map}), map)
	root.add_child(room)
	check(room.problems.is_empty() and room.layers.any(func(l: Dictionary) -> bool: return l.name == "ground"), "one call makes the room with its ground %s" % [room.problems])
	check(StgLamps.of(room).lamps.size() == 2 and room.light.power < 0.7, "with its lamps, and dark is dark")
	room.free()
	map.free()
	map = ActMap.make(MAP.slice(0, 13) + MAP.slice(1, 13) + MAP.slice(13))
	room = StgWords.room(StgWords.place("a cave", {"map": map}), map)
	var wall: Dictionary = room.layers.filter(func(l: Dictionary) -> bool: return l.name == "wall")[0]
	check(wall.texture.get_height() >= 270 + (map.rows * 16 - 270) / 2 and room.view.size == StgWords.PICTURE, "a map higher than the picture has walls down to its ground")
	room.free()
	map.free()
	for f in DirAccess.get_files_at(StgGround.folder):
		DirAccess.remove_absolute(StgGround.folder + "/" + f)


## The second start opens what the first one painted; another place is painted anew.
func _kept() -> void:
	StgGround.folder = "user://test_kept"
	var place := StgWords.place("a crypt, two candles", {"seed": 3})
	var first := StgWords.kept(place)
	var files := DirAccess.get_files_at(StgGround.folder)
	check(files.size() == 1 and files[0].begins_with("place_"), "a painted place is kept in one file: %s" % [files])
	var mark: Image = first.images.wall
	mark.set_pixel(3, 3, Color8(77, 77, 77))
	var res := Resource.new()
	res.set_meta("made", first)
	ResourceSaver.save(res, StgGround.folder + "/" + files[0], ResourceSaver.FLAG_COMPRESS)
	res.take_over_path("")
	var again := StgWords.kept(StgWords.place("a crypt, two candles", {"seed": 3}))
	check(again.images.wall.get_pixel(3, 3).r8 == 77 and again.json == first.json and again.images.size() == first.images.size(), "the next start takes it from there, and paints nothing")
	place.ramps.main[3] = "#24405c"
	check(StgWords.kept(place).images.wall.get_pixel(3, 3).r8 != 77, "a place that was changed is painted again")
	for f in DirAccess.get_files_at(StgGround.folder):
		DirAccess.remove_absolute(StgGround.folder + "/" + f)


## A browser reckons a sine a little differently in the last digit: a place that was painted here must be found there under its name.
func _same_everywhere() -> void:
	var place := StgWords.place("a library, dust", {"seed": 2})
	var name_ := StgWords.file_of(place)
	var dust := func(v: Variant, me: Callable) -> Variant:
		if v is float:
			return v * (1.0 + 1e-14)
		if v is Array:
			return v.map(func(w: Variant) -> Variant: return me.call(w, me))
		if v is Dictionary:
			var out := {}
			for k: Variant in v:
				out[k] = me.call(v[k], me)
			return out
		return v
	check(StgWords.file_of(dust.call(place, dust)) == name_, "a place has the same name on every machine")
	var others := {name_: true}
	for change: Callable in [func(p: Dictionary) -> void: p.ramps.main[3] = "#24405c", func(p: Dictionary) -> void: p.layers.pop_back(), func(p: Dictionary) -> void: p.layers[1].strokes[0]["tone"] = 5,
			func(p: Dictionary) -> void: p.layers.reverse(), func(p: Dictionary) -> void: p.light.pivot[0] += 1]:
		var other := place.duplicate(true)
		change.call(other)
		others[StgWords.file_of(other)] = true
	check(others.size() == 6, "and another one when anything in it was changed")
