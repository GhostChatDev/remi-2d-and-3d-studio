extends TestKit
## Heroes of Comet Kit in our games: a real sheet in side-action, all moves and only three. Each time the game's own tests play it. What is no hero is refused and changes nothing.

var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
var box := DirAccess.create_temp("comet_test")
var from := ProjectSettings.globalize_path("res://tests/comet")


func run() -> void:
	var game := _new("side-action")
	var cast := FileAccess.get_file_as_string(game.path_join("game/cast.json"))
	for wrong: String in ["nobody.json", "LICENSE.txt"]:
		var no := _godot(game, ["-s", "tools/studio.gd", "--", "hero", "sir", "comet=" + from.path_join(wrong)])
		check(no.code != 0 and "no sheet of Comet Kit" in no.says and FileAccess.get_file_as_string(game.path_join("game/cast.json")) == cast, "%s is refused, and nothing changed" % wrong)
	var sheets := box.get_current_dir().path_join("sheets")
	DirAccess.make_dir_absolute(sheets)
	for hero: String in ["knight", "knight_few"]:              # both read the same picture
		DirAccess.copy_absolute(from.path_join(hero + ".json"), sheets.path_join(hero + ".json"))
		DirAccess.copy_absolute(from.path_join("knight.png"), sheets.path_join(hero + ".png"))
		var added := _godot(game, ["-s", "tools/studio.gd", "--", "hero", hero, "comet=" + sheets.path_join(hero + ".json"), "first"])
		check(added.code == 0 and "ADDED" in added.says, "%s is added %s" % [hero, "" if added.code == 0 else added.says])
		check(("others stand in" in added.says) == (hero == "knight_few"), "%s: what he lacks is said" % hero)
		_plays(game, hero, ["test_cast", "test_base", "test_play"])


func _new(kind: String) -> String:
	var game := box.get_current_dir().path_join(kind)
	var made := _godot(home, ["-s", "tools/studio.gd", "--", "new", kind, game, "Comet"])
	check(made.code == 0, "a new %s is made %s" % [kind, "" if made.code == 0 else made.says])
	return game


func _plays(game: String, who: String, tests: Array) -> void:
	for test: String in tests:
		var tried := _godot(game, ["--fixed-fps", "60", "-s", "tests/%s.gd" % test])
		var good: bool = tried.code == 0 and "RESULT: PASS" in tried.says and not "SCRIPT ERROR" in tried.says
		check(good, "%s: %s%s" % [who, test, "" if good else "\n" + tried.says.right(1200)])


func _godot(folder: String, words: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", folder] + words, out, true)
	return {"code": code, "says": "".join(out)}
