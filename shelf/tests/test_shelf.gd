extends TestKit
## The list tells the truth: every item is whole, has its licence and its source, and its lines of code run.

const FIELDS: Array[String] = ["name", "kind", "says", "when", "look", "licence", "credit", "from", "commit", "needs", "files", "size_kb", "use"]
const KINDS: Array[String] = ["body", "moves", "props", "shader", "texture"]
const MOST_MB: float = 40.0
## Whose work may lie here, and under what. gdquest's pictures and models are not free for us: only its shader text is.
const SOURCES: Dictionary = {
	"KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0": ["CC0-1.0", "Creative Commons Zero, CC0"],
	"KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0": ["CC0-1.0", "Creative Commons Zero, CC0"],
	"KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0": ["CC0-1.0", "Creative Commons Zero, CC0"],
	"RPicster/Godot-particle-and-vfx-textures": ["CC0-1.0", "CC0 1.0 Universal"],
	"gdquest-demos/godot-shaders": ["MIT", "Permission is hereby granted, free of charge"],
}


func run() -> void:
	var items: Array = ShfTables.read()["items"]
	var here: Array = items.filter(func(item: Dictionary) -> bool: return not item.kind in ["listed", "addon"])       # add-ons: test_addons.gd
	var names := here.map(func(item: Dictionary) -> String: return item.name)
	names.sort()
	check(names == Array(DirAccess.get_directories_at(ShfTables.ITEMS)), "every folder has its entry, every entry its folder")
	var sum := 0
	for item: Dictionary in here:
		_true(item)
		await _used(item)
		sum += int(item.size_kb)
	for item: Dictionary in items:
		if item.kind == "listed":
			check(["name", "says", "when", "licence", "from", "tag"].all(func(field: String) -> bool: return str(item.get(field, "")) != "") and _whole(item.commit)
				and "Read its licence first; ask the person before you download it." in item.note and not DirAccess.dir_exists_absolute(ShfTables.ITEMS + item.name), "%s is only named, with tag, commit, licence and the warning" % item.name)
	check(sum / 1024.0 <= MOST_MB, "the shelf weighs %.1f MB of %.0f" % [sum / 1024.0, MOST_MB])
	check(FileAccess.get_file_as_string(ShfTables.README) == ShfTables.readme(), "README.md is made from shelf.json (else: godot --headless --path shelf -s tools/tables.gd)")
	var kit := "res://../proof/arcade/kit/test/test_kit.gd"
	check(FileAccess.get_file_as_string(ProjectSettings.globalize_path(kit).simplify_path()) == FileAccess.get_file_as_string("res://kit/test/test_kit.gd"), "the test kit is the one of the studio")


func _whole(commit: String) -> bool:
	return RegEx.create_from_string("^[0-9a-f]{40}$").search(commit) != null


func _true(item: Dictionary) -> void:
	var wrong: Array[String] = []
	for field in FIELDS:
		if not item.has(field) or (str(item[field]).strip_edges() == "" and field != "needs"):
			wrong.append("no " + field)
	if not wrong.is_empty():
		check(false, "%s: %s" % [item.get("name", "?"), wrong])
		return
	var folder: String = ShfTables.ITEMS + item.name + "/"
	if not item.kind in KINDS:
		wrong.append("kind " + item.kind)
	if not _whole(item.commit):
		wrong.append("the commit is not whole")
	if not SOURCES.has(item.from) or SOURCES[item.from][0] != item.licence:
		wrong.append("%s under %s is not cleared" % [item.from, item.licence])
	elif not SOURCES[item.from][1] in FileAccess.get_file_as_string(folder + "LICENSE.txt"):
		wrong.append("LICENSE.txt does not hold the licence")
	if item.files != ShfTables.files(item.name) or int(item.size_kb) != ShfTables.weight(item.name):
		wrong.append("files or size_kb are old")
	if item.use.size() < 3 or item.use.size() > 8:
		wrong.append("use has %d lines" % item.use.size())
	var demo := FileAccess.get_file_as_string("res://" + (item.look as String).get_basename() + ".gd")
	if not FileAccess.file_exists("res://" + item.look) or not item.name in demo:
		wrong.append("%s does not show it" % item.look)
	for need: String in item.needs:
		if not DirAccess.dir_exists_absolute(ShfTables.ITEMS + need):
			wrong.append("needs %s, which is not here" % need)
	for file: String in item.files:
		if file.get_extension() == "gd" and not file.begins_with("shf_"):
			wrong.append("%s is no script of ours" % file)
	check(wrong.is_empty(), "%s is whole, %s from %s%s" % [item.name, item.licence, item.from, "" if wrong.is_empty() else ": " + ", ".join(wrong)])


## The lines of "use" inside a node of a scene, for a moment. 2D things also in a 2D scene: a pane that hangs there wrongly has no size and shows nothing.
func _used(item: Dictionary) -> void:
	for kind: String in ["Node3D", "Node2D"]:
		var code := GDScript.new()
		code.source_code = "extends %s\nfunc _ready() -> void:\n\t" % kind + "\n\t".join(item.use) + "\n"
		if code.reload() != OK:
			check(false, "%s: its lines of code can be read" % item.name)
			return
		var node: Node = code.new()
		root.add_child(node)
		await frames(5)
		var flat := node.find_children("*", "ColorRect", true, false).filter(func(pane: ColorRect) -> bool: return pane.size.x < 1.0 or pane.size.y < 1.0)
		node.free()
		check(flat.is_empty(), "%s: its lines of code run in a %s%s" % [item.name, kind, "" if flat.is_empty() else ", but its pane is 0 x 0 large"])
