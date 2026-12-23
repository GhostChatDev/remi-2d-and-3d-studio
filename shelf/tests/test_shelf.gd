extends TestKit
## The list tells the truth: every item is whole, has its licence and its source, and its lines of code run.

const FIELDS: Array[String] = ["name", "kind", "says", "when", "licence", "credit", "from", "commit", "needs", "files", "size_kb", "use"]
const MOST_MB: float = 40.0
var rules: GDScript = ShfTables.rules()              # tools/shelf.gd: kinds, licences, credits
var sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sources.json"))["sources"]



func run() -> void:
	var items: Array = ShfTables.read()
	var here: Array = items.filter(func(item: Dictionary) -> bool: return not item.kind in ["listed", "addon"])       # add-ons: test_addons.gd
	var names := here.map(func(item: Dictionary) -> String: return item.name)
	names.sort()
	check(names == Array(DirAccess.get_directories_at(ShfTables.ITEMS)), "every folder has its entry, every entry its folder, none two")
	var own: Array = rules.own_files(ShfTables.home())
	check(not own.is_empty() and own.all(func(file: String) -> bool: return JSON.parse_string(FileAccess.get_file_as_string(file)).get("name") == file.get_file().get_basename()), "%d entries are files of their own, each named as its item" % own.size())
	var sum := 0
	for item: Dictionary in here:
		_true(item)
		if item.has("kits"):
			check(FileAccess.file_exists("res://tests/test_%s.gd" % item.name), "%s needs the kits %s: its lines of code are tried in tests/test_%s.gd" % [item.name, item.kits, item.name])
		else:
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
	if not item.kind in rules.KINDS:
		wrong.append("kind " + item.kind)
	var why: String = rules.why_not(item, "res://")
	if why != "":
		wrong.append(why)
	for one: Dictionary in rules.sources(item):
		var known: Dictionary = sources.get(one.from, {"licences": [], "commit": ""})
		if not one.licence in known.licences or known.commit != one.commit or not _whole(one.commit):
			wrong.append("%s at %s under %s is not in sources.json: read its licence there first" % [one.from, (one.commit as String).left(8), one.licence])
	if item.files != ShfTables.files(item.name) or int(item.size_kb) != ShfTables.weight(item.name):
		wrong.append("files or size_kb are old")
	if item.use.size() < 3 or item.use.size() > 8:
		wrong.append("use has %d lines" % item.use.size())
	wrong.append_array(_shown(item))
	for need: String in item.needs:
		if not DirAccess.dir_exists_absolute(ShfTables.ITEMS + need):
			wrong.append("needs %s, which is not here" % need)
	for file: String in item.files:
		if file.get_extension() == "gd" and not file.get_file().begins_with("shf_"):
			wrong.append("%s is no script of ours" % file)
	check(wrong.is_empty(), "%s is whole, %s from %s%s" % [item.name, item.licence, item.from, "" if wrong.is_empty() else ": " + ", ".join(wrong)])


## A picture, made by a script that names the item (the one beside it, or "shown_by", seen from the studio); sounds may be heard instead.
func _shown(item: Dictionary) -> Array[String]:
	var ways := ["look", "hear"].filter(func(way: String) -> bool: return item.has(way))
	if ways.is_empty() or (not item.has("look") and item.kind != "sounds"):
		return ["no look"]
	for way: String in ways:
		if not FileAccess.file_exists("res://" + item[way]):
			return ["%s is not there" % item[way]]
	if item.has("look"):
		var maker: String = ShfTables.home().path_join(item.get("shown_by", "shelf/" + (item.look as String).get_basename() + ".gd"))
		if not FileAccess.file_exists(maker) or not item.name in FileAccess.get_file_as_string(maker):
			return ["%s does not show it" % item.look]
	return []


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
