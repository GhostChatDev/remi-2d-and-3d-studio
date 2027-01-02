extends SceneTree
## The painted hero of Remi Game Studio for a game that tools/remi.gd has made, in the colours that somebody chose. Run in the folder of that game:
##   godot --headless -s <studio>/web/remi/godot/hero_sheet.gd -- <studio>
## Every hero has the bones of game/hero_body.gd and is painted already (web/remi/heroes, tools/heroes.py). A move that somebody made by hand shows the
## nearest of his painted pictures, as the page does (moves.gd), and the weapon takes the way of the new pose.

const PARTS: Array = preload("moves.gd").PARTS


func _initialize() -> void:
	var web: String = OS.get_cmdline_user_args()[0].path_join("web/remi")
	var limits: RefCounted = load(web.path_join("godot/choices.gd")).new(web.path_join("choices.json"))
	var mine: Dictionary = limits.clean(JSON.parse_string(FileAccess.get_file_as_string("res://remi.json")))
	var kind: String = mine.kind if mine.get("kind", "") in ["run-shoot", "duel"] else "side-action"
	var from := web.path_join("heroes/%s.%s" % [mine.hero.look, kind])
	if not FileAccess.file_exists(from + ".json"):              # nobody has painted him in this way of playing yet
		from = web.path_join("heroes/wanderer." + kind)
	var body := DrwBody.open("res://game/hero_body.gd")
	if not FileAccess.file_exists(from + ".json"):              # a copy of the studio as one file has none of these pictures (.gitattributes): the one of the start stays
		var stays: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/hero.json"))
		stays.body = body.mark()
		FileAccess.open("res://art/hero.json", FileAccess.WRITE).store_string(JSON.stringify(stays) + "\n")
		print("NOTE  this copy of the studio has no pictures of the heroes, so he looks like the Wanderer. A git clone has them all")
		quit()
		return
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + ".json"))
	var moves: Dictionary = mine.get("moves", {})
	_by_hand(json, body, moves)
	for part: String in ["clips", "times", "ways", "points", "steps", "strides"]:      # the sheet holds the dance and more: here only what this body can do
		for clip: String in json[part].keys():
			if not body.moves().has(clip):
				json[part].erase(clip)
	json.erase("posed")
	json.merge({"body": body.mark(), "image": "hero.png"}, true)
	var image := Image.load_from_file(from + ".png")
	image.convert(Image.FORMAT_RGBA8)
	_coloured(image, limits.hero_ramps(mine.hero, JSON.parse_string(FileAccess.get_file_as_string(from.get_basename() + ".ramps.json")))).save_png("res://art/hero.png")
	FileAccess.open("res://art/hero.json", FileAccess.WRITE).store_string(JSON.stringify(json) + "\n")
	print("HERO: %s, %d moves, %d of them by hand" % [from.get_file(), json.clips.size(), moves.size()])
	quit()


func _by_hand(json: Dictionary, body: DrwBody, moves: Dictionary) -> void:
	var poses: Array[Dictionary] = []
	for clip: String in json.posed:
		for phase: String in json.posed[clip]:
			for i in json.posed[clip][phase].size():
				var n: Array = json.posed[clip][phase][i]
				poses.append({"at": range(PARTS.size()).map(func(k: int) -> Vector2: return Vector2(n[k * 2], n[k * 2 + 1])), "frame": json.clips[clip][phase][i], "p": json.points[clip][phase][i]})
	var library := body.moves()
	var all := moves.keys()
	for clip: String in library:                                # those that begin or end in a pose of one of them
		if not clip in all and RegEx.create_from_string('"(\\w+)@[-0-9.]+"').search_all(JSON.stringify(library[clip])).any(func(m: RegExMatch) -> bool: return moves.has(m.get_string(1))):
			all.append(clip)
	for clip: String in all:
		if not library.has(clip):
			continue
		var take := DrwTake.of(body, DrwMove.make(library[clip], body.poses(), library))
		var made: Dictionary = DrwBake.bake(body, {"clips": PackedStringArray([clip]), "moves": library, "paint": false}).json
		var spans := take.spans()
		var frames := {}
		var points := {}
		for phase: String in spans:
			for step: int in take.shown:
				if step >= spans[phase][0] and step < spans[phase][0] + spans[phase][1]:
					var p := body.points(take.stances[step])
					var like: Array = PARTS.map(func(part: String) -> Vector2: return p.get(part, Vector2.ZERO))
					var best := _nearest(poses, like)
					var row: Dictionary = best.p.duplicate(true)
					if row.has("shaft"):              # the pencil turns in the fist now: where it lay in that picture is off its new way
						row.shaft = row.hand
					for end: String in ["tip", "base"]:
						row[end] = [snappedf(row.hand[0] + p[end].x - p.hand.x, 0.1), snappedf(row.hand[1] + p[end].y - p.hand.y, 0.1)]
					(frames.get_or_add(phase, []) as Array).append(best.frame)
					(points.get_or_add(phase, []) as Array).append(row)
		for part: String in ["times", "ways", "steps", "strides"]:
			if part == "strides" and json[part].has(clip):      # his feet go as far as his tested run goes: else they slide
				continue
			json[part].erase(clip)
			json[part].merge(made.get(part, {}))
		json.clips[clip] = frames
		json.points[clip] = points


static func _nearest(poses: Array[Dictionary], like: Array) -> Dictionary:
	var best := poses[0]
	var least := INF
	for pose in poses:
		var far := 0.0
		for i in like.size():
			far += (pose.at[i] as Vector2).distance_squared_to(like[i])
		if far < least:
			least = far
			best = pose
	return best


## The numbers of tones on the sheet (green 254, blue 1: paint.gdshader) become the colours of this hero.
static func _coloured(from: Image, ramps: Dictionary) -> Image:
	var table := PackedInt32Array()
	for name: String in ramps:
		for c: String in ramps[name]:
			table.append(Color(c).to_abgr32())
	var px := from.get_data().to_int32_array()
	var last := 0
	var now := 0
	for i in px.size():
		var c := px[i]
		if c != last:
			last = c
			now = 0 if (c >> 24 & 255) == 0 else table[((c & 255) - 10) / 6] if (c >> 8 & 0xffff) == 0x01fe else c
		px[i] = now
	return Image.create_from_data(from.get_width(), from.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())
