extends SceneTree
## The small pictures of the heroes for the page, which has no engine to draw them: standing and running, each pixel one number:
## 0 nothing, 1 to 40 a tone of his ramps, from 41 on a colour that never changes. Called by build.js in the project of the web game:
##   godot --headless -s <this file> -- from=<web/remi/heroes> out=<file.json> remi,wanderer

const SHOW: Dictionary = {"idle": ["loop", 6], "run": ["loop", 8]}


var from: String = ""


func _initialize() -> void:
	var out := {}
	var file := ""
	for word in OS.get_cmdline_user_args():
		if word.begins_with("from="):
			from = word.trim_prefix("from=")
		elif word.begins_with("out="):
			file = word.trim_prefix("out=")
		else:
			for look in word.split(","):
				out[look] = _face(look)
	FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(out, "", false))
	quit()


func _face(look: String) -> Dictionary:
	var file := from.path_join(look + ".side-action")
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file + ".json"))
	var im := Image.load_from_file(file + ".png")
	im.convert(Image.FORMAT_RGBA8)
	var frames: Array = []
	var arm: String = JSON.parse_string(FileAccess.get_file_as_string("res://remi/choices.json")).heroes[look].arm
	var sheet := SprSheet.open(file)
	var pictures: Array[Image] = []                  # each with the weapon in his hand
	var clips := {}
	for clip: String in SHOW:
		var all: Array = about.clips[clip][SHOW[clip][0]]
		var n := mini(SHOW[clip][1], all.size())
		clips[clip] = [frames.size(), n]
		for i in n:
			var f: Array = all[i * all.size() / n]
			var p := {}
			var there: Dictionary = sheet.marks[clip][SHOW[clip][0]][i * all.size() / n]
			for name_: String in there:
				p[name_] = Vector2(there[name_][0], there[name_][1])
			var laid := GameArm.stamp(im.get_region(Rect2i(f[0], f[1], f[2], f[3])), Vector2i(f[4], f[5]), p, arm, [], sheet.grain)
			pictures.append(laid.image)
			frames.append([0, 0, laid.image.get_width(), laid.image.get_height(), laid.feet.x, laid.feet.y])
	var box := Rect2i()
	for f: Array in frames:
		var r := Rect2i(-int(f[4]), -int(f[5]), int(f[2]), int(f[3]))
		box = r if box.size == Vector2i.ZERO else box.merge(r)
	var fixed: Array[String] = []
	var cells := PackedByteArray()
	cells.resize(box.get_area() * frames.size())
	for k in frames.size():
		var f: Array = frames[k]
		for y in int(f[3]):
			for x in int(f[2]):
				var c := pictures[k].get_pixel(x, y)
				if c.a < 0.5:
					continue
				var v := (c.r8 - 10) / 6 + 1
				if c.g8 != 254 or c.b8 != 1:
					var word := "#" + c.to_html(false)
					if not word in fixed:
						fixed.append(word)
					v = 41 + fixed.find(word)
				cells[k * box.get_area() + (y - int(f[5]) - box.position.y) * box.size.x + x - int(f[4]) - box.position.x] = v
	return {"w": box.size.x, "h": box.size.y, "feet": -box.position.x, "clips": clips, "fixed": fixed, "cells": Marshalls.raw_to_base64(cells),
		"own": JSON.parse_string(FileAccess.get_file_as_string("res://remi/heroes/%s.ramps.json" % look))}
