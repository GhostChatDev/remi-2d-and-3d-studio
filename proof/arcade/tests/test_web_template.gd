extends TestKit
## Our small web templates (tools/web): a class that a game names and a template lacks is found and said with the way back,
## and all that the kits, the shelf and the games here name is in them.

const ZIP: String = "res://tools/web/web_%s.zip"
const PRESET: String = "[preset.0]\n\nname=\"Linux\"\nplatform=\"Linux\"\n\n[preset.0.options]\n\ncustom_template/release=\"\"\n\n[preset.1]\n\nname=\"Web\"\nplatform=\"Web\"\n\n[preset.1.options]\n\ncustom_template/debug=\"\"\ncustom_template/release=\"\"\n"

var home: String = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
var box: DirAccess = DirAccess.create_temp("web_template_test")
var game: String = box.get_current_dir().path_join("toy")


func run() -> void:
	_toy({"main.gd": "extends Node\n\nfunc _ready() -> void:\n\tadd_child(Label.new())      # not a VisualShader\n\tprint(\"VisualShader\")\n",
		"spare.gd": "extends CSGBox3D\n"})
	check(_web("small") == 0 and _taken() == ZIP % "2d", "a game without 3D takes the 2D template, and only the preset for the web is changed")
	for file in ["web_2d.zip", "web_2d.json", "LICENSE.txt", "COPYRIGHT.txt", "web.gd", ".gdignore"]:
		check(FileAccess.file_exists(game.path_join("tools/web").path_join(file)), "it lies in the game: " + file)
	check(not FileAccess.file_exists(game.path_join("tools/web/web_3d.zip")), "the 3D one stays in the studio")
	check(_faults().is_empty(), "nothing is missing; remarks, texts and files that nobody loads do not count")

	_write("main.gd", "extends Node\n\nfunc _ready() -> void:\n\tvar s := VisualShader.new()\n\tvar c := Crypto.new()\n\tadd_child(load(\"res://room.tscn\").instantiate())\n")
	_write("room.tscn", "[gd_scene format=3]\n\n[node name=\"Room\" type=\"Node3D\"]\n")
	var faults := _faults()
	for line: String in ["main.gd:4  VisualShader", "main.gd:5  Crypto", "room.tscn:3  Node3D"]:
		check(line in faults, "named with file and line: " + line)
	check(faults.size() == 3, "and nothing else %s" % [faults])
	check(_web("") == 1, "asking without a wish says so with exit code 1")
	check(_web("small") == 1 and _taken() == ZIP % "2d", "no small template has a VisualShader: refused, nothing changed")
	check(_web("full") == 0 and _taken() == "" and _faults().is_empty(), "the way back: the official template has all")
	_write("main.gd", "extends Node\n\nfunc _ready() -> void:\n\tadd_child(load(\"res://room.tscn\").instantiate())\n")
	check(_web("small") == 0 and _taken() == ZIP % "3d", "with 3D and nothing strange it takes the 3D template")
	DirAccess.remove_absolute(game.path_join("tools/web/web_3d.zip"))
	check(_faults().size() == 1 and "is missing" in _faults()[0], "a template that was deleted is said before the export fails")

	for folder: String in ["proof/arcade", "proof/relay-yard", "shelf"]:
		_all_there(folder, "3d")
	_all_there("proof/ember-post", "2d")


func _all_there(folder: String, kind: String) -> void:
	var lacks: Array[String] = _tool().missing(home.path_join(folder), JSON.parse_string(FileAccess.get_file_as_string(home.path_join("tools/web/web_%s.json" % kind))))
	check(lacks.is_empty(), "web_%s has everything that %s names %s" % [kind, folder, lacks.slice(0, 8)])


func _toy(files: Dictionary) -> void:
	_write("project.godot", "config_version=5\n\n[application]\n\nrun/main_scene=\"res://main.tscn\"\n")
	_write("export_presets.cfg", PRESET)
	_write("main.tscn", "[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"res://main.gd\" id=\"1\"]\n\n[node name=\"Main\" type=\"Node\"]\nscript = ExtResource(\"1\")\n")
	for file: String in files:
		_write(file, files[file])


func _write(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(game.path_join(file).get_base_dir())
	FileAccess.open(game.path_join(file), FileAccess.WRITE).store_string(text)


func _tool() -> RefCounted:
	return load(home.path_join("tools/web/web.gd")).new()


func _web(wish: String) -> int:
	return _tool().run(home, game, ["web"] if wish == "" else ["web", wish])


func _faults() -> Array[String]:
	return _tool().faults(game)


func _taken() -> String:
	var presets := ConfigFile.new()
	presets.load(game.path_join("export_presets.cfg"))
	return presets.get_value("preset.1.options", "custom_template/release") if presets.get_value("preset.0.options", "custom_template/release") == "" else "the wrong preset"
