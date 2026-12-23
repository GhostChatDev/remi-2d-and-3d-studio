class_name StgBake
extends RefCounted
## Paints a place and keeps it: one PNG of steps for each layer and one JSON. Once, when the game is built; needs no screen:
##   godot --headless -s kit/stage/tools/stage.gd -- place=res://game/hall.gd out=res://art/hall look=hall.png
## A place is a script with `static func place() -> Dictionary`:
##   "size": [2400, 270]        px of the room, the picture that looks into it is "picture": [480, 270]. A room higher than the picture is painted down to its
##                              floor: a layer of depth 1 is as high as the room, a far one less, a near one more, as it is with their width
##   "ramps": {"night": ["#0a0818", ...], "moon": [...]}      dark to light, at most 16 steps each; a step without a name is one of the first ramp
##   "light": {...}             see StgLight
##   "layers": [...]            from the far end to the front. Each has "name", "depth" (0 stands still, 1 goes with the heroes, more: nearer) and one of
##       "strokes": [...]       painted, see StgStrokes. Its picture is picture + (size - picture) * depth px wide and high. More words, if wanted:
##                              "takes": ["glow", "ray"] what the light does to it (all, if left out); "top": 8 the brightest step light can make, "low": -2 what being far from it takes,
##                              "warm": px round the light in which strokes with an "away" show their near tone (its second ring, if left out);
##                              "pool": [x, every, half, spring, base, k, sharp, reach] arches of light on it (StgLight.in_pool);
##                              "drift": px a step, it goes round for ever, "wide": px of one round
##       "strokes" and "light": [left, top, wide, high]       the picture of the light itself round its middle 0, 0; it swings and turns
##       "water": [y, high]     mirrors all that is painted before it; "squeeze": 2.8, "darker": 1, "glitter": "moon" (the ramp of the light on it),
##                              "stroke": 6 px across that are one, "hold": 1 how much it wavers. After "actors" it is wet ground that mirrors them too
##       "hang": [...]          lamps, chains, bells, cloth, see StgHang
##       "dust": 60             motes that shine in the shafts only, see StgDust
##       "actors": true         here the heroes stand; what comes later lies before them

const ZOOM: int = 4                    # the light turns, so its picture is finer
const WORDS: Array[String] = ["name", "depth", "strokes", "light", "water", "hang", "dust", "actors", "takes", "top", "low", "warm", "pool", "drift", "wide", "squeeze", "darker", "glitter", "hold", "stroke", "to"]


## {"json": Dictionary, "images": {layer name: Image}, "problems": Array[String]}
static func bake(place: Dictionary) -> Dictionary:
	var problems: Array[String] = []
	for word: String in ["size", "ramps", "light", "layers"]:
		if not place.has(word):
			problems.append("the place has no '%s'" % word)
	var json := {"picture": place.get("picture", [480, 270]), "size": place.get("size", [480, 270]), "ramps": place.get("ramps", {}), "light": place.get("light", {}), "layers": []}
	var images := {}
	if problems.is_empty():
		var jobs: Array[Dictionary] = []
		for l: Dictionary in place.layers:
			var out := l.duplicate()
			out.erase("strokes")
			out.name = l.get("name", "layer%d" % json.layers.size())
			for word: String in l:
				if not word in WORDS:
					problems.append("layer '%s' knows no word '%s'" % [out.name, word])
			if l.has("strokes"):
				if images.has(out.name):
					problems.append("two layers are called '%s'" % out.name)
				images[out.name] = null
				jobs.append({"name": out.name, "layer": l})
			json.layers.append(out)
		var work := func(i: int) -> void: _paint(jobs[i], json)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, jobs.size(), -1, true))
		for j in jobs:
			images[j.name] = j.image
			for p: String in j.problems:
				problems.append("%s: %s" % [j.name, p])
	return {"json": json, "images": images, "problems": problems}


static func width_of(json: Dictionary, layer: Dictionary) -> int:
	return int(layer.get("wide", ceili(json.picture[0] + (json.size[0] - json.picture[0]) * float(layer.get("depth", 1.0)))))


static func height_of(json: Dictionary, layer: Dictionary) -> int:
	return ceili(json.picture[1] + maxf(json.size[1] - json.picture[1], 0.0) * float(layer.get("depth", 1.0)))


static func _paint(job: Dictionary, json: Dictionary) -> void:
	var l: Dictionary = job.layer
	var box: Array = l.get("light", [0, 0, width_of(json, l), height_of(json, l)])
	var ink := StgInk.new(int(box[2]) * (ZOOM if l.has("light") else 1), int(box[3]) * (ZOOM if l.has("light") else 1))
	if l.has("light"):
		ink.zoom = ZOOM
		ink.at = -Vector2(box[0], box[1]) * ZOOM
	var brush := StgStrokes.new(ink, json.ramps.keys())
	brush.paint(l.strokes)
	job.image = ink.image()
	job.problems = brush.problems


## out: path without an ending. Gives the files back that were written, or nothing if one could not be.
static func save(made: Dictionary, out: String) -> Array[String]:
	var files: Array[String] = []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	for name: String in made.images:
		var file := "%s_%s.png" % [out, name]
		if (made.images[name] as Image).save_png(file) != OK:
			return []
		files.append(file)
	var f := FileAccess.open(out + ".json", FileAccess.WRITE)
	if f == null:
		return []
	f.store_string(JSON.stringify(made.json, "\t", false) + "\n")
	files.append(out + ".json")
	return files
