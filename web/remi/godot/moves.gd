class_name RemiMoves
extends Node
## Own moves: key poses out of remi.json (choices.gd, "moves") become pictures here, painted by the same painter that made the tested ones (kit/draw).
## One picture in a frame, and none while somebody plays and the hero is on his way; when a move is whole the hero wears it. The rules never change: length and phases of a
## move are those of the tested one. What was painted once lies in user://moves and is there at once the next time.
## Some moves lean on another one: the start ends in a pose of the run, the turn too. When the run is changed they are painted anew as well, so he still flows from one into the other.
##   moves.wear(look, sheet of bridge.gd, choices.moves)       whenever hero or moves may have changed
##   moves.tell(clip)             all pictures of a move for the page: {"e": "clip"} with the times, then {"e": "cell"} for each, also of one still being painted
##   moves.pose(words)            one pose: where the joints are, and its picture if "paint" is true
## A cell is {w, h, x, y, data}: x, y the feet in it, data its colours as base64; a colour with green 254 and blue 1 is a number of a tone, see paint.gdshader.

const KEPT: String = "user://moves"
const MOST: int = 60                    # moves kept there
const HIGH: int = 4096                  # of the whole sheet: more than that some screens cannot show
const WIDE: int = 1024                  # of the pictures of one move; where no room is left below the tested ones, a second column begins beside them
const FILL_FRAMES: int = 4              # before the first picture: the page lays in music for the time in which nothing is mixed (page/loader.js, supply)
const REST_FRAMES: int = 15             # after a pose was asked for: somebody is pulling at the hero, and he comes first

var limits: RefCounted                  # choices.gd
var say: Callable
var high: int = HIGH
var slow: bool = false                  # somebody plays, and the hero is on his way: nothing is painted, for each picture makes the game stand still for a moment
var _looks: Dictionary = {}             # look -> {sheet, view, paper, image, body, leans: {clip: [other, ...]}, tested: {clip: ...}, own: {clip: {mark, image, json}}}
var _look: String = ""
var _jobs: Array[Dictionary] = []       # {clip, mark, json, stances, places, cells}
var _watched: String = ""
var _letters: Array[Dictionary] = []    # cells on their way to the page
var _round: int = 0
var _wait: int = 0
var _paints: bool = false               # what the page knows about it

const PARTS: Array[String] = ["hand", "hand_l", "head", "neck", "hip", "foot_r", "foot_l"]      # by these two poses are compared, in the order of "posed"

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func wear(look: String, s: Dictionary, moves: Dictionary) -> void:
	if not _looks.has(look):
		var image: Image = (s.paper as Sprite2D).texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		_looks[look] = {"sheet": s.sheet, "view": s.view, "paper": s.paper, "image": image, "poses": [], "body": null, "leans": {}, "tested": {}, "own": {}}
	var now: Dictionary = _looks[look]
	var changed := look != _look
	var laid := false
	_look = look
	var marks := _marks(moves)
	for clip: String in now.own.keys():
		if now.own[clip].mark != marks.get(clip):
			now.own.erase(clip)
			if now.tested.has(clip):            # else it never had room on the sheet
				_put(now.sheet, clip, now.tested[clip])
			laid = true
			changed = changed or clip == _watched
	var jobs: Array[Dictionary] = []
	for clip: String in marks:
		var mark: String = marks[clip]
		if now.own.has(clip):
			continue
		var same := _jobs.filter(func(j: Dictionary) -> bool: return j.clip == clip and j.mark == mark and j.look == look)
		if not same.is_empty():
			jobs.append(same[0])
			continue
		changed = changed or clip == _watched
		var kept := _kept(look, clip, mark)
		if kept.is_empty():
			jobs.append({"look": look, "clip": clip, "mark": mark, "moves": moves})
		else:
			now.own[clip] = kept
			laid = true
	_jobs = jobs
	if laid:
		_lay()
	if changed and _watched != "":
		tell(_watched)


## How many moves are still being painted.
func left() -> int:
	return _jobs.size()


## Every picture of a move as it lies here, its colours as numbers: the sheet, where they are on it, and the numbers of an own move.
func pictures(clip: String) -> Dictionary:
	var now: Dictionary = _looks[_look]
	if now.own.has(clip):
		return {"image": now.own[clip].image, "phases": now.own[clip].json.clips[clip], "json": now.own[clip].json}
	var phases: Variant = now.tested[clip].clips if now.tested.has(clip) else now.sheet.clips.get(clip)
	return {} if phases == null else {"image": now.image, "phases": phases}      # nobody painted him doing this


static func _mark(keys: Array) -> String:
	return JSON.stringify(keys).md5_text().left(12)


## What has to be painted for these own moves: clip -> its mark. First the own ones, then those that lean on them.
func _marks(moves: Dictionary) -> Dictionary:
	var out := {}
	for clip: String in moves:
		out[clip] = _mark(moves[clip])
	if out.is_empty():
		return out
	var leans: Dictionary = _looks[_look].leans
	if leans.is_empty():
		var library := _body().moves()
		var other := RegEx.create_from_string('"(\\w+)@[-0-9.]+"')
		for clip: String in library:
			leans[clip] = other.search_all(JSON.stringify(library[clip])).map(func(m: RegExMatch) -> String: return m.get_string(1))
	for clip: String in leans:
		var on: Array = leans[clip].filter(func(c: String) -> bool: return moves.has(c))
		if not out.has(clip) and not on.is_empty():
			out[clip] = _mark(on.map(func(c: String) -> Array: return moves[c]))
	return out


func _body() -> DrwBody:
	var now: Dictionary = _looks[_look]
	if now.body == null:
		now.body = DrwBody.open("res://remi/heroes/body.gd")
	return now.body


func _process(_delta: float) -> void:
	for i in mini(_letters.size(), 6):
		var next: Dictionary = _letters.pop_front()      # laid together only now: all at once would hold up the music
		say.call(_letter(next.i, next.cell))
	_wait -= 1
	if _paints != (not _jobs.is_empty() and not slow):
		_paints = not _paints
		say.call({"e": "paints", "on": _paints})
		if _paints:
			_wait = maxi(_wait, FILL_FRAMES)
	if _jobs.is_empty() or _wait > 0 or slow:
		return
	var job := _jobs[0]
	if not job.has("json"):
		_begin(job)
		return
	job.cells.append(_paint(job.stances[job.cells.size()]))
	if job.clip == _watched:
		_letters.append({"i": job.cells.size() - 1, "cell": job.cells[-1]})
	if job.cells.size() == job.stances.size():
		_jobs.pop_front()
		_finish(job)


## Which steps get a picture, and all numbers of the sheet: DrwBake's own, without the painting.
func _begin(job: Dictionary) -> void:
	var body := _body()
	var library := body.moves()
	for clip: String in job.moves:
		library = library.merged({clip: limits.kit_move(clip, job.moves[clip])}, true)
	var take := DrwTake.of(body, DrwMove.make(library[job.clip], body.poses(), library))
	var spans := take.spans()
	job.json = DrwBake.bake(body, {"clips": PackedStringArray([job.clip]), "moves": library, "paint": false}).json
	job.merge({"stances": [], "places": [], "cells": []})
	for phase: String in spans:
		for step in take.shown:
			if step >= spans[phase][0] and step < spans[phase][0] + spans[phase][1]:
				job.stances.append(take.stances[step])
				job.places.append(phase)
	if job.clip == _watched:
		_head(job.clip, job.json, true)


## A picture cut to what is drawn, and where the feet are in it.
func _paint(stance: Dictionary) -> Dictionary:
	var body := _body()
	var now: Dictionary = _looks[_look]
	if now.poses.is_empty():
		_learn(now)
	var p := body.points(stance)
	var like: Array = PARTS.map(func(part: String) -> Vector2: return p.get(part, Vector2.ZERO))
	var best: Dictionary = now.poses[0]
	var least := INF
	for pose: Dictionary in now.poses:
		var far := 0.0
		for i in PARTS.size():
			far += (pose.at[i] as Vector2).distance_squared_to(like[i])
			if far >= least:
				break
		if far < least:
			least = far
			best = pose
	var f: Array = best.frame
	var hand: Vector2 = best.p.hand
	return {"image": now.image.get_region(Rect2i(f[0], f[1], f[2], f[3])), "feet": Vector2i(f[4], f[5]), "dots": now.sheet.grain,
		"p": best.p.merged({"tip": hand + p.tip - p.hand, "base": hand + p.base - p.hand, "shaft": hand}, true)}      # the weapon goes where this pose wants it


## Nobody can paint a person of clay in the browser. So a pose that somebody makes by hand shows the nearest of the hundreds that are painted: "posed" in his
## JSON says how the bones lay in each (tools/heroes.py), and the weapon, that is laid in, takes exactly the way of the new pose.
func _learn(now: Dictionary) -> void:
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(now_at(_look) + ".json"))
	for clip: String in json.posed:
		for phase: String in json.posed[clip]:
			for i in json.posed[clip][phase].size():
				var n: Array = json.posed[clip][phase][i]
				now.poses.append({"at": range(PARTS.size()).map(func(k: int) -> Vector2: return Vector2(n[k * 2], n[k * 2 + 1])), "frame": json.clips[clip][phase][i], "p": _points(json.points[clip][phase][i])})


static func now_at(key: String) -> String:
	return load("res://remi/bridge.gd").hero_at(key)


func _finish(job: Dictionary) -> void:
	var images: Array[Image] = []
	images.assign(job.cells.map(func(c: Dictionary) -> Image: return c.image))
	var packed := SprBake.pack(images, WIDE)
	var clip := {}
	for i in images.size():
		var r: Rect2i = packed.rects[i]
		(clip.get_or_add(job.places[i], []) as Array).append([r.position.x, r.position.y, r.size.x, r.size.y, job.cells[i].feet.x, job.cells[i].feet.y])
	job.json.clips = {job.clip: clip}
	var points := {}                                                    # where hand and weapon are in the pictures that are really shown
	for i in images.size():
		var there: Dictionary = job.cells[i].p
		var row := {}
		for name_: String in there:
			row[name_] = [snappedf(there[name_].x, 0.1), snappedf(there[name_].y, 0.1)]
		(points.get_or_add(job.places[i], []) as Array).append(row)
	job.json.points = {job.clip: points}
	_looks[_look].own[job.clip] = {"mark": job.mark, "image": packed.image, "json": job.json}
	_keep(_look, job.clip, job.mark, {"image": packed.image, "json": job.json})
	_lay()
	say.call({"e": "painted", "clip": job.clip, "left": _jobs.size()})


## The sheet of the hero with his own moves below the tested ones, or beside them. The tested pictures stay where they are.
func _lay() -> void:
	var now: Dictionary = _looks[_look]
	var sheet: SprSheet = now.sheet
	var ends: Array[int] = [now.image.get_height(), 0]                 # how far down the two columns are filled
	var size: Vector2i = now.image.get_size()
	var places := {}
	for clip: String in now.own:
		var own: Dictionary = now.own[clip]
		var strip: Vector2i = own.image.get_size()
		var column := 0 if ends[0] + strip.y <= high else 1
		var full := ends[column] + strip.y > high
		if full:
			if not own.get("full", false):
				say.call({"e": "full", "clip": clip})
			if now.tested.has(clip):
				_put(sheet, clip, now.tested[clip])
		else:
			places[clip] = Vector2i(column * maxi(now.image.get_width(), WIDE), ends[column])
			ends[column] += strip.y
			size = size.max(places[clip] + strip)
		own.full = full
	var whole: Image = now.image
	if not places.is_empty():
		whole = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		whole.blit_rect(now.image, Rect2i(Vector2i.ZERO, now.image.get_size()), Vector2i.ZERO)
	for clip: String in places:
		var json: Dictionary = now.own[clip].json
		var strip: Image = now.own[clip].image
		whole.blit_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), places[clip])
		if not now.tested.has(clip):
			now.tested[clip] = _piece(sheet, clip)
		var tested: Dictionary = now.tested[clip]
		var clips := {}                                      # in the order of the tested move: a phase that is missing falls back by it (SprSheet)
		for phase: String in (tested.clips.keys() if tested.clips != null else []) + json.clips[clip].keys():
			if json.clips[clip].has(phase) and not clips.has(phase):
				clips[phase] = json.clips[clip][phase].duplicate(true)
		for phase: String in clips:
			for frame: Array in clips[phase]:
				frame[0] += places[clip].x
				frame[1] += places[clip].y
		_put(sheet, clip, {"clips": clips, "times": json.times[clip], "marks": json.points[clip], "steps": json.steps[clip], "ways": json.ways.get(clip),
			"strides": json.strides.get(clip) if tested.strides == null else tested.strides})      # his feet go as far as his tested run goes: else they slide
	sheet._atlas.clear()
	(now.paper as Sprite2D).texture = ImageTexture.create_from_image(whole)
	(now.view as SubViewport).size = whole.get_size()
	(now.view as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


static func _piece(sheet: SprSheet, clip: String) -> Dictionary:
	return {"clips": sheet.clips.get(clip), "times": sheet.times.get(clip), "marks": sheet.marks.get(clip), "steps": sheet.steps.get(clip), "ways": sheet.ways.get(clip), "strides": sheet.strides.get(clip)}


static func _put(sheet: SprSheet, clip: String, piece: Dictionary) -> void:
	for part: String in piece:
		var table: Dictionary = sheet.get(part)
		if piece[part] == null:
			table.erase(clip)
		else:
			table[clip] = piece[part]


# --- kept for the next time -------------------------------------------------------------------------------------------------------

## A sheet that was baked anew has other numbers in its JSON: then what is kept no longer fits and is painted again.
static func _path(look: String, clip: String, mark: String) -> String:
	return "%s/%s_%s_%s_%s" % [KEPT, look, clip, mark, FileAccess.get_md5(now_at(look) + ".json").left(8)]


func _keep(look: String, clip: String, mark: String, made: Dictionary) -> void:
	SprBake.save(made, ProjectSettings.globalize_path(_path(look, clip, mark)) if not OS.has_feature("web") else _path(look, clip, mark))
	var all := Array(DirAccess.get_files_at(KEPT)).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return KEPT.path_join(f.get_basename()))
	all.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(a + ".json") < FileAccess.get_modified_time(b + ".json"))
	for old: String in all.slice(0, maxi(all.size() - MOST, 0)):
		for end: String in [".json", ".png"]:
			DirAccess.remove_absolute(old + end)


func _kept(look: String, clip: String, mark: String) -> Dictionary:
	var path := _path(look, clip, mark)
	if not FileAccess.file_exists(path + ".json") or not FileAccess.file_exists(path + ".png"):
		return {}
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path + ".png")) != OK or not json is Dictionary or not json.get("clips", {}).has(clip):
		return {}
	image.convert(Image.FORMAT_RGBA8)
	return {"mark": mark, "image": image, "json": json}


# --- what the page sees -----------------------------------------------------------------------------------------------------------

## From now on the page watches this move: it gets every picture of it, and again whenever it changes.
func tell(clip: String) -> void:
	_watched = clip
	_letters.clear()
	if _look == "" or not limits.table().has(clip):
		_watched = ""
		return
	for job in _jobs:
		if job.clip == clip:
			if job.has("json"):
				_head(clip, job.json, true)
				for i in job.cells.size():
					_letters.append({"i": i, "cell": job.cells[i]})
			return                             # else its head comes when it is begun
	var now: Dictionary = _looks[_look]
	var sheet: SprSheet = now.sheet
	var own: bool = now.own.has(clip)
	var from: Image = now.own[clip].image if own else now.image
	var clips: Dictionary = now.own[clip].json.clips[clip] if own else sheet.clips[clip]
	_head(clip, {"times": {clip: sheet.times[clip]}, "steps": {clip: sheet.steps[clip]}}, false)
	var i := 0
	for phase: String in _in_turn(clips):
		for f: Array in clips[phase]:
			var there: Dictionary = (now.own[clip].json.points if own else sheet.marks)[clip][phase][clips[phase].find(f)]
			_letters.append({"i": i, "cell": {"image": from.get_region(Rect2i(f[0], f[1], f[2], f[3])), "feet": Vector2i(f[4], f[5]), "p": _points(there)}})
			i += 1


## The phases of a move in the order in which they happen. A painted hero's JSON lists them by their letters: the blow first, the wind-up last.
static func _in_turn(phases: Dictionary) -> Array:
	var first: Array = ["startup", "active", "recovery"].filter(func(p: String) -> bool: return phases.has(p))
	return first + phases.keys().filter(func(p: String) -> bool: return not p in first)


## At which step each picture begins, over all phases.
func _head(clip: String, json: Dictionary, painting: bool) -> void:
	_round += 1
	var begins := []
	var before := 0
	for phase: String in _in_turn(json.steps[clip]):
		for t: float in json.times[clip].get(phase, []):
			begins.append(snappedf(before + t * json.steps[clip][phase], 0.01))
		before += int(json.steps[clip][phase])
	say.call({"e": "clip", "clip": clip, "look": _look.get_slice(".", 0), "round": _round, "begins": begins, "steps": before, "painting": painting})


func _letter(i: int, cell: Dictionary) -> Dictionary:
	return {"e": "cell", "round": _round, "i": i, "cell": _written(cell)}


static func _points(there: Dictionary) -> Dictionary:
	var out := {}
	for name_: String in there:
		out[name_] = Vector2(there[name_][0], there[name_][1])
	return out


## The page sees him with his weapon; in the sheet of the game his hands are empty.
static func _written(cell: Dictionary) -> Dictionary:
	cell = GameArm.stamp(cell.image, cell.feet, cell.p, GameData.WEAPON, GameData.INK, int(cell.get("dots", 2))) if cell.has("p") else cell
	var image: Image = cell.image
	return {"dots": 2, "w": image.get_width(), "h": image.get_height(), "x": cell.feet.x, "y": cell.feet.y, "data": Marshalls.raw_to_base64(image.get_data())}


## {"pose": {...}} or {"clip": "run", "at": 5}: the pose the move has there. "n" comes back, so that the page knows which answer is the newest.
func pose(words: Dictionary) -> void:
	if _look == "":
		return
	_wait = REST_FRAMES
	var body := _body()
	var out := {"e": "pose", "n": int(words.n) if words.get("n") is float else 0}
	var here: Dictionary = {}
	if limits.table().has(words.get("clip")) and words.get("at") is float:
		var clip: String = words.clip
		var library := body.moves()
		if words.get("keys") is Array:
			var keys: Array = limits.moves({clip: words.keys}).get(clip, [])
			library = library.merged({clip: limits.kit_move(clip, keys)}, true) if not keys.is_empty() else library
		here = whole(DrwMove.make(library[clip], body.poses(), library), clampf(words.at, -1.0, float(limits.table()[clip].steps)))
	elif words.get("pose") is Dictionary:
		here = words.pose
	var clean: Array = limits.moves({"idle": [{"at": 0.0, "pose": here}]}).get("idle", [])
	if clean.is_empty():
		return
	out.pose = clean[0].pose
	var still := DrwTake.of(body, DrwMove.make({"phases": {"active": 1}, "keys": [[0, out.pose]]}, {}))
	var s: Dictionary = still.stances[0]
	out.joints = {"hip": _at(s.pelvis), "neck": _at(s.neck), "head": _at(s.head), "tip": _at(s.hand_n + (s.tip - s.hand_n as Vector2).normalized() * float(GameArm.book().arms.get(GameData.WEAPON, {}).get("reach", 45.0))), "leg": body.leg_px(), "arm": float(body.bones.upper + body.bones.lower)}
	for line: String in s.lines:
		out.joints[line] = [_at(s.lines[line][0]), _at(s.lines[line][1])]
	if bool(words.get("paint", false)):
		out.cell = _written(_paint(s))
	say.call(out)


## Every channel of a move at a step, without the lag that the move adds by itself: so a key gives back exactly what is written in it.
static func whole(move: DrwMove, step: float) -> Dictionary:
	var out := {}
	for channel: String in DrwBody.REST:
		if not move._tracks.has(channel):
			continue
		var v := move._at(channel, step)
		if channel.begins_with("hand"):
			var hand := Vector2.from_angle(v[0]) * v[1]
			v = PackedFloat32Array([hand.x, hand.y])
		elif channel.begins_with("foot"):
			v[0] -= move.gone(step)
		var written := Array(v).map(func(n: float) -> float: return roundf(n * 1000.0) / 1000.0)
		out[channel] = written[0] if written.size() == 1 else written
	return out


static func _at(p: Vector2) -> Array:
	return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
