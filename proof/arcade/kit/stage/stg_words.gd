class_name StgWords
extends RefCounted
## From a sentence to a place: a good first room in one call, as data that is then changed by hand.
##   var place := StgWords.place("a flooded library at night, two tall windows, chandeliers, dust", {"map": map, "seed": 7})
##   place.ramps.main[3] = "#24405c"                      # a Dictionary for StgRoom.make() and tools/stage.gd: change what you like
##   var room := StgWords.room(place, map)                # the room with the ground of the map and its lamps. Or room.wear() and StgLamps by hand
## place.ground: the ground that fits; place.lamps: for StgLamps.add_all(); place.heard: what it understood; place.unheard: words it does not know
## how: "map", or "size" [wide, high] and "floor" y. A number is how many are seen at once: "two windows" are two in every picture.
## Words it knows, StgWords.known(): places, things, how many and how big, moods. New ones: a line in PLACES or a thing in stg_things.gd.

const BROKEN: Array[String] = ["broken", "ruined", "torn", "tattered", "cracked", "shattered"]
const PICTURE: Vector2i = Vector2i(480, 270)
const VERSION: int = 1                 # one more when painting changes: what was kept is painted again
const NUMBERS: Dictionary = {"no": 0, "without": 0, "one": 1, "a": 1, "an": 1, "single": 1, "two": 2, "pair": 2, "three": 3, "four": 4, "five": 5, "six": 6, "few": 2, "some": 3, "many": 5, "full": 5, "row": 4, "rows": 5}
const BIG: Dictionary = {"tall": 1.35, "high": 1.35, "huge": 1.6, "great": 1.4, "big": 1.3, "wide": 1.2, "small": 0.7, "tiny": 0.55, "low": 0.75}
const FLAMES: Dictionary = {
	"fire": ["#4a1c38", "#93404a", "#d27e4e", "#f0b868", "#fbe2a4", "#fffbe8"], "blue": ["#1c2060", "#3048a0", "#4c86d8", "#80c0f4", "#c4ecff", "#ffffff"],
	"green": ["#0e3a3a", "#1c6a50", "#44a45c", "#8cd470", "#d4f4a4", "#fbffe8"], "violet": ["#34165c", "#64309c", "#9c5ad4", "#cc94f0", "#ecccff", "#ffffff"],
	"red": ["#3c0c20", "#861a30", "#c83838", "#ee7850", "#fcbc88", "#fff0dc"], "gold": ["#46280e", "#865216", "#c48628", "#eebc4c", "#fbe694", "#fffbe4"],
	"white": ["#242c48", "#50628a", "#889ebc", "#bed0de", "#e6f2f4", "#ffffff"]}
const MOODS: Dictionary = {
	"night": ["#0a0a18", "#12142e", "#1a2348", "#20385c", "#28546e", "#3a7480", "#609a90", "#98c4a2", "#d2e0b2", "#fff6d2"],
	"dusk": ["#0e0816", "#1b1030", "#2d1a48", "#45275c", "#643a6c", "#8a5276", "#b2727c", "#d89a86", "#f2c89c", "#fff0cc"],
	"cold": ["#060a18", "#0c1632", "#13284e", "#1c406c", "#2c608a", "#4684a6", "#6eaac0", "#9ecdd6", "#d0e9ea", "#ffffff"],
	"green": ["#060c12", "#0c1a20", "#122e32", "#1a4844", "#2a6652", "#46885e", "#72aa68", "#a6ca80", "#dae8a8", "#fbffdc"],
	"ember": ["#0c0710", "#1e0f1c", "#33182a", "#4e2632", "#703838", "#985440", "#c07a4e", "#e2a668", "#f6d496", "#fff6da"],
	"dawn": ["#100c1c", "#1f1a38", "#322c54", "#4a456e", "#6a6484", "#908896", "#b8aca4", "#dccdb0", "#f4e8c4", "#fffbe8"]}
const MOOD_WORDS: Dictionary = {"moonlit": "night", "evening": "dusk", "sunset": "dusk", "frozen": "cold", "icy": "cold", "winter": "cold", "poisoned": "green", "mossy": "green", "overgrown": "green", "burning": "ember", "hot": "ember", "morning": "dawn", "misty": "dawn"}
## Colours: of a thing (a ramp of FLAMES), and the mood if it is said of the whole place
const HUES: Dictionary = {"blue": ["blue", "cold"], "green": ["green", "green"], "violet": ["violet", "dusk"], "purple": ["violet", "dusk"], "red": ["red", "ember"], "orange": ["fire", "ember"],
	"gold": ["gold", "dawn"], "golden": ["gold", "dawn"], "yellow": ["gold", "dawn"], "white": ["white", "cold"], "silver": ["white", "cold"]}
## wall: how the far wall is made; ground: of StgGround; has: what stands there when the sentence does not say how much of it
const PLACES: Dictionary = {
	"hall": {"wall": "stone", "ground": "mossy_brick", "mood": "night", "has": {"window": 2, "column": 3, "banner": 2}},
	"library": {"wall": "stone", "ground": "gilded_marble", "mood": "night", "has": {"window": 2, "shelf": 3, "column": 2, "chandelier": 1}},
	"crypt": {"wall": "stone", "ground": "bone_gravel", "mood": "green", "has": {"niche": 4, "column": 2, "chain": 3, "candle": 3}},
	"cave": {"wall": "rock", "ground": "rough_rock", "mood": "cold", "has": {"spire": 6, "crystal": 2, "vine": 2}},
	"forge": {"wall": "iron", "ground": "iron_plates", "mood": "ember", "has": {"furnace": 1, "gear": 2, "chain": 4, "pipe": 3}},
	"garden": {"wall": "open", "ground": "root_earth", "mood": "dusk", "has": {"tree": 3, "arch": 1, "vine": 2}},
	"mill": {"wall": "wood", "ground": "old_planks", "mood": "ember", "has": {"window": 2, "gear": 2, "beam": 3, "lantern": 2}},
	"glacier": {"wall": "rock", "ground": "blue_ice", "mood": "cold", "has": {"spire": 7, "crystal": 3}}}
const PLACE_WORDS: Dictionary = {"castle": "hall", "chapel": "hall", "temple": "hall", "tower": "hall", "archive": "library", "tomb": "crypt", "dungeon": "crypt", "catacomb": "crypt", "cavern": "cave", "mine": "cave", "foundry": "forge", "factory": "forge", "wood": "garden", "forest": "garden", "ruin": "garden", "graveyard": "garden", "attic": "mill", "barn": "mill", "harbour": "mill"}
const THING_WORDS: Dictionary = {"pillar": "column", "bookshelf": "shelf", "books": "shelf", "torches": "torch", "flag": "banner", "curtain": "banner", "skull": "niche", "coffin": "niche", "icicle": "spire", "stalactite": "spire", "cog": "gear", "wheel": "gear", "root": "vine", "ivy": "vine", "mist": "fog", "water": "flooded", "drowned": "flooded", "lake": "flooded", "sunlit": "sun", "campfire": "fire", "motes": "dust", "branch": "tree", "bells": "bell", "rope": "chain", "gate": "arch"}
const QUIET: Array[String] = ["the", "of", "in", "at", "with", "and", "under", "by", "from", "on", "its", "is", "are", "where", "old", "lit", "light", "very", "through", "behind", "stone", "flames", "flame", "room", "place", "hanging", "all"]


static func known() -> Dictionary:
	return {"places": PLACES.keys() + PLACE_WORDS.keys(), "things": StgThings.PAINTED + StgThings.HANGS + StgThings.LAMPS + ["moon", "sun", "fog", "dust", "flooded"] + THING_WORDS.keys(),
		"numbers": NUMBERS.keys(), "sizes": BIG.keys() + ["broken"], "moods": MOODS.keys() + MOOD_WORDS.keys(), "colours": HUES.keys(), "light": ["dark", "bright"]}


## What a sentence says: {"place", "mood", "power", "broken", "things": {name: {"n", "big", "broken", "flame"}}, "unheard"}
## What stands before a thing is said of this thing, what stands before the place or alone ("at night") of the whole room.
static func listen(sentence: String) -> Dictionary:
	var out := {"place": "", "mood": "", "power": 1.0, "broken": false, "things": {}, "unheard": []}
	var said := _nothing()
	for sign_: String in [",", ".", ";", ":", "!"]:
		sentence = sentence.replace(sign_, " , ")
	for w in (sentence.to_lower().replace("-", " ") + " ,").split(" ", false):
		var one := _one(w)
		if w in [",", "and", "with"]:
			_of_all(said, out)
			said = _nothing(0 if said.n == 0 and w == "and" else -1)      # "no windows and chains" is no chains
		elif NUMBERS.has(w):
			said.n = NUMBERS[w]
		elif BIG.has(w):
			said.big = BIG[w]
		elif w in BROKEN:
			said.broken = true
		elif HUES.has(w):
			said.hue = w
		elif w in ["dark", "bright"]:
			said.power = w
		elif MOODS.has(w) or MOOD_WORDS.has(w):
			said.mood = w
		elif one != "" and PLACES.has(one):
			if out.place != "" and out.place != one:
				out.unheard.append(w)
			else:
				out.place = one
				_of_all(said, out)
			said = _nothing()
		elif w in ["flooded", "drowned", "sunlit"]:
			out.things[one] = {"n": 1, "big": 1.0, "broken": false, "flame": "fire"}
		elif one != "":
			out.things[one] = {"n": 1 if one in ["moon", "sun"] else said.n, "big": said.big, "broken": said.broken, "flame": HUES[said.hue][0] if said.hue != "" else "fire", "said": true}
			if said.power != "" and one in StgThings.LAMPS:
				out.things[one].big *= 1.3 if said.power == "bright" else 0.75
			elif said.power != "":
				out.unheard.append(said.power)
			if said.mood != "" and not one in StgThings.LAMPS + ["furnace"]:                       # burning torches are torches
				out.unheard.append(said.mood)
			if said.hue != "" and one in ["dust"]:
				out.unheard.append(said.hue)
			said = _nothing(0 if said.n == 0 else -1)
		elif not w in QUIET:
			out.unheard.append_array([said.hue, w] if said.hue != "" else [w])
			said.hue = ""
	if out.place == "":
		out.place = "hall"
	return out


static func _nothing(n: int = -1) -> Dictionary:
	return {"n": n, "big": 1.0, "broken": false, "hue": "", "power": "", "mood": ""}


static func _of_all(said: Dictionary, out: Dictionary) -> void:
	if said.mood != "" or said.hue != "":
		out.mood = MOOD_WORDS.get(said.mood, said.mood) if said.mood != "" else HUES[said.hue][1]
	if said.mood == "burning" and not out.things.has("fire"):
		out.things.fire = {"n": -1, "big": 1.0, "broken": false, "flame": "fire", "said": true}
	if said.power != "":
		out.power = 0.66 if said.power == "dark" else 1.25
	out.broken = out.broken or said.broken


## The name of a place or thing for a word, one or many of it.
static func _one(w: String) -> String:
	var all: Array = PLACES.keys() + StgThings.PAINTED + StgThings.HANGS + StgThings.LAMPS + ["moon", "sun", "fog", "dust", "flooded"]
	for form: String in [w, w.trim_suffix("s"), w.trim_suffix("es"), w.trim_suffix("ves") + "f"]:
		if form in all:
			return form
		if PLACE_WORDS.has(form) or THING_WORDS.has(form):
			return PLACE_WORDS.get(form, THING_WORDS.get(form))
	return ""


static func place(sentence: String, how: Dictionary = {}) -> Dictionary:
	var said := listen(sentence)
	var about: Dictionary = PLACES[said.place]
	var map: ActMap = how.get("map")
	var size: Array = [map.cols * map.tile, map.rows * map.tile] if map != null else how.get("size", [PICTURE.x, PICTURE.y])
	var things: Dictionary = {}
	for t: String in about.has:
		if not (t == "banner" and said.things.has("chandelier")):
			things[t] = {"n": about.has[t], "big": 1.0, "broken": said.broken, "flame": "fire"}
	for t: String in said.things:
		var usual: int = things[t].n if things.has(t) else 3 if t in StgThings.LAMPS or t in StgThings.HANGS else 2
		things[t] = said.things[t]
		things[t].n = usual if things[t].n < 0 else things[t].n
	var mood: String = said.mood if said.mood != "" else about.mood
	var ramps := {"main": MOODS[mood].duplicate(), "fire": FLAMES.fire.duplicate()}
	for t: String in things:
		if t in StgThings.LAMPS or things[t].flame != "fire":
			ramps[things[t].flame] = FLAMES[things[t].flame].duplicate()
	var paint := StgThings.new()
	paint.size = Vector2i(size[0], size[1])
	paint.floor_y = how.get("floor", size[1] - 40)
	paint.dice.seed = int(how.get("seed", 1)) * 311 + 7
	paint.wall = about.wall
	paint.things = things
	paint.map = map
	paint.by_day = 0.6 if mood == "dawn" else 1.0
	paint.build()
	var out := {"size": size, "picture": [PICTURE.x, PICTURE.y], "ramps": ramps, "level": paint.level, "light": paint.light(), "layers": paint.layers(),
		"ground": about.ground, "power": said.power, "lamps": paint.lamps(), "heard": {"place": said.place, "mood": mood, "things": things}, "unheard": said.unheard}
	return out


## The whole room of a place: painted, with the ground of the map and its lamps. Add it to the world, then the map, then the heroes.
## It is painted once and kept beside the grounds, in StgGround.folder: the next start only opens it.
static func room(place_: Dictionary, map: ActMap, seed_number: int = 1, with_wall: bool = false) -> StgRoom:
	var made := kept(place_)
	var r := StgRoom.new()
	r.problems.assign(made.problems)
	for p: String in made.problems:
		push_warning("StgWords: " + p)
	r._build(made.json, func(name: String) -> Texture2D: return ImageTexture.create_from_image(made.images[name]))
	r.level = place_.get("level", false)
	r.at_camera(Rect2(r.view))
	r._by_hand = false
	r.wear(StgGround.make(map, place_.ground, seed_number, with_wall))
	StgLamps.of(r).add_all(place_.lamps)
	r.light.power = place_.power
	return r


## Where a painted place is kept. Numbers count in hundredths: a browser reckons a sine a little differently, and must find what was painted at home.
static func file_of(place_: Dictionary) -> String:
	return "%s/place_%x.res" % [StgGround.folder, _mark([VERSION, place_.size, place_.ramps, place_.light, place_.layers, place_.get("level", false)])]


static func _mark(v: Variant) -> int:
	if v is float or v is int:
		return roundi(v * 100.0) & 0xffffffff
	if not (v is Array or v is Dictionary):
		return hash(v)
	var out := hash(typeof(v))
	for one: Variant in v:
		out = (out * 33 + _mark(one)) & 0xffffffff
		if v is Dictionary:
			out = (out * 33 + _mark(v[one])) & 0xffffffff
	return out


## As StgBake.bake(), from the file if this very place was painted before.
static func kept(place_: Dictionary) -> Dictionary:
	var file := file_of(place_)
	if ResourceLoader.exists(file):
		return (load(file) as Resource).get_meta("made")
	var made := bake(place_)
	if made.problems.is_empty():
		var res := Resource.new()
		res.set_meta("made", made)
		StgGround.keep(res, file)
	return made


## Of a house with more than one floor every layer is as high as the house, because near and far go up and down together.
static func bake(place_: Dictionary) -> Dictionary:
	if not place_.get("level", false):
		return StgBake.bake(place_)
	var tall := place_.duplicate()
	tall.layers = place_.layers.map(func(l: Dictionary) -> Dictionary:
		return l.merged({"depth": 1.0, "wide": StgBake.width_of(place_, l)}, true) if l.has("strokes") and not l.has("light") else l)
	var made := StgBake.bake(tall)
	for i in made.json.layers.size():
		made.json.layers[i].depth = place_.layers[i].get("depth", 1.0)
	return made
