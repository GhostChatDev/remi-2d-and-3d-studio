extends TestKit
## The buttons for thumbs that the games name in their game.json: right, few in menus, beside the picture on a long phone.

const PHONE := Vector2(844, 390)     # points


func run() -> void:
	for game: String in ["street", "blade", "castle", "rungun", "feel_room", "monsters"]:
		_beside(game)
	for g: String in ["arena", "street", "blade", "castle", "rungun", "warden"]:
		check(JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % g)).touch.has("menu"), "%s: few buttons in its menus" % g)
	for g in DirAccess.get_directories_at("res://games"):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % g))
		var bad: Array[String] = []
		for l: Dictionary in j.get("touch", {}).values():
			bad.append_array(TchLayout.problems(l))
		check(j.get("touch", {}).has("play") and bad.is_empty(), "%s: a layout for thumbs %s" % [g, bad])


## On a long phone (844 x 390 points) the picture of a pixel game leaves black edges: the thumbs stay on them.
func _beside(game: String) -> void:
	var touch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % game)).touch
	var view := PHONE
	for which: String in touch:
		if game == "street" and which == "play":          # the fighters keep their buttons in a square under the thumb
			continue
		var edge := 75.0 if game == "street" else 102.0
		var p := TchLayout.place(touch[which], view, 1.0)
		var all: Array = p.buttons + ([p.pad] if not p.pad.is_empty() else [])
		var free := all.all(func(b: Dictionary) -> bool: return b.at.x + b.r <= edge or b.at.x - b.r >= view.x - edge)
		var apart := true
		for i in all.size():
			for k in i:
				apart = apart and all[i].at.distance_to(all[k].at) >= all[i].r + all[k].r + 1.0
		check(free and apart and all.all(func(b: Dictionary) -> bool: return b.r >= 22.0 and Rect2(Vector2.ZERO, view).has_point(b.at - Vector2.ONE * b.r) and b.at.y + b.r <= view.y), "%s, %s: %d things, all beside the picture, none on another" % [game, which, all.size()])
