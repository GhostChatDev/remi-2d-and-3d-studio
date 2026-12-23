extends SceneTree
## Bakes a machine: paints all its pictures, tells its faults in words, and shows it in every state. Needs no screen. From the project folder:
##   godot --headless -s kit/mech/tools/mech.gd -- machine=res://game/crab.json                writes crab.webp and crab_sheet.json beside it
##   out=/tmp/crab.png      where the picture of all its states goes; its boxes are drawn in the first    zoom=3    scale=3: larger, for a painted game
## Then once: godot --headless --import

const SEES: Color = Color("#46587a")


func _init() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var file: String = o.get("machine", "res://kit/mech/machines/kettle_crab.json")
	var data := MchMachine.read(file)
	var faults := MchFaults.of(data)
	for f in faults:
		printerr("MECH: ", f)
	if not faults.is_empty():
		printerr("MECH: %d faults, nothing is painted. next: mend %s and bake again" % [faults.size(), file])
		quit(1)
		return
	var start := Time.get_ticks_msec()
	var s := MchSheet.new()
	s.paint(data, float(o.get("scale", 1.0)))
	var sheet := s.save(data)
	print("MECH: %s, %d pictures, %d x %d px, %d KB, %.1f s" % [sheet, s.pictures.size(), s.image.get_width(), s.image.get_height(), FileAccess.get_file_as_bytes(sheet).size() / 1024, (Time.get_ticks_msec() - start) / 1000.0])
	for f in MchFaults.dull(data, s):
		print("MECH: ", f)
	var out: String = o.get("out", ProjectSettings.globalize_path("user://%s.png" % data.name))
	board(s, data, int(o.get("zoom", 3))).save_png(out)
	print("MECH: all its states: %s. next: look at it, then godot --headless --import" % out)
	quit()


## Whole, every state, the wreck, side by side; then what is left when its parts are off.
static func board(s: MchSheet, data: Dictionary, zoom: int) -> Image:
	var many: int = data.get("states", []).size() + 2
	var pictures: Array[Image] = []
	for i in many:
		pictures.append(s.whole(data, i))
	pictures.append(s.whole(data, many - 2, data.parts.filter(func(p: Dictionary) -> bool: return p.has("hp") and p.has("on")).map(func(p: Dictionary) -> String: return p.id)))
	var used := Rect2i()
	for im in pictures:
		used = im.get_used_rect() if not used.has_area() else used.merge(im.get_used_rect())
	used = used.grow(6).intersection(Rect2i(Vector2i.ZERO, pictures[0].get_size()))
	var out := Image.create_empty(used.size.x * pictures.size(), used.size.y, false, Image.FORMAT_RGBA8)
	out.fill(SEES)
	for i in pictures.size():
		out.blend_rect(pictures[i], used, Vector2i(i * used.size.x, 0))
	out.resize(out.get_width() * zoom, out.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	return out
