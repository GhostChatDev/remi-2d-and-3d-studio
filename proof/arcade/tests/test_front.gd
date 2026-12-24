extends TestKit
## The front page: complete words and pictures, the keys before the first time, and what it remembers.

const FILE: String = "user://test_front.json"


func run() -> void:
	root.size = Vector2i(1280, 720)
	Launcher._asked = true
	FrontSave.path = FILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	for g in Launcher.games():
		var keys: Array = g.get("keys", [])
		check(g.get("kind", "") != "" and g.get("players", "") != "" and g.get("tip", "") != "" and keys.size() >= 4 and keys.all(func(k: Array) -> bool: return k.size() == 3 and not "" in k), "%s: kind, players, a tip and keys for both hands" % g.folder)
		check(ResourceLoader.exists("res://front/%s.jpg" % g.folder), "%s has a picture" % g.folder)

	check(Launcher.game_in("?x=1&game=blade") == "blade" and Launcher.game_in("?game=feel%5Froom") == "feel_room" and Launcher.game_in("") == "" and Launcher.game_in("?nogame=blade") == "", "a link can name a game")
	for at: String in ["res://launcher.gd", "res://kit/touch/tch_pad.gd"]:
		check(not "JavaScriptBridge.eval(" in FileAccess.get_file_as_string(at), "%s also runs on a page that forbids eval" % at.get_file())

	var f := await _open()
	check(f.at == 0 and f.cards[0].has_focus() and not f.cards.any(func(c: FrontCard) -> bool: return c.last), "nothing played yet: the first game is chosen")
	await key(KEY_RIGHT)
	check(f.at == 1 and f._title.text == f.list[1].title, "right: the next game")
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	check(f.at == f.list.size() - 1, "left of the first is the last")
	await key(KEY_ENTER)
	check(f.sheet != null and current_scene == f, "the first time: the keys, not yet the game")
	await key(KEY_ESCAPE)
	check(f.sheet == null and f.cards[f.at].has_focus(), "Escape: back to the same game")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	await frames(4)
	var folder: String = "feel_room"
	check(current_scene.scene_file_path == "res://games/%s/main.tscn" % folder, "Enter once more: the game runs")
	check(is_instance_valid(TchPad._one), "with buttons for thumbs ready")

	FrontSave.last = ""
	FrontSave.seen.clear()
	f = await _open()
	check(f.list[f.at].folder == folder and f.cards[f.at].last, "back again, read from the file: the last game is chosen and marked")
	check(not is_instance_valid(TchPad._one), "and the thumb buttons are gone")
	await key(KEY_ENTER)
	await frames(4)
	check(current_scene.scene_file_path.contains(folder), "the second time it starts at once")

	f = await _open()
	TchPad.fingers = true
	for g in f.list:
		var rows := FrontSheet.thumb_rows(g)
		var said := "".join(rows.map(func(r: Array) -> String: return r[1]))
		var mute: Array = (g.touch.play.buttons as Array).filter(func(b: Array) -> bool: return not b[1] in said)
		check(mute.is_empty() and rows.size() >= 3 and "Left thumb" in said, "%s: every thumb button is explained before the first time %s" % [g.folder, mute])
		var pads: Array = rows.filter(func(r: Array) -> bool: return RegEx.create_from_string("\\+ (A|B|X|Y)\\b").search(r[1]) != null)
		check(pads.is_empty(), "%s: two buttons together are called by the words on them, too %s" % [g.folder, pads])
	f._open(FrontSheet.keys(f.list.filter(func(g: Dictionary) -> bool: return g.folder == "arena")[0], true))
	var told := " ".join(f.sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check("HAND L" in told and not "KEYBOARD" in told, "with fingers the sheet speaks of thumb buttons")
	TchPad.fingers = false
	f._open(FrontSheet.keys(f.list.filter(func(g: Dictionary) -> bool: return g.folder == "arena")[0], true))
	told = " ".join(f.sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check("KEYBOARD" in told, "with keys of keys")
	var maker: GDScript = load("res://tools/make_front.gd")
	check(maker.marks() == JSON.parse_string(FileAccess.get_file_as_string(maker.MADE)), "the pictures are made from the shots of today (if not: godot --headless -s tools/make_front.gd)")
	f._open(FrontSheet.about())
	await frames(2)
	var words := ""
	for l: Label in f.sheet.find_children("*", "Label", true, false):
		words += l.text
	check("MIT" in words and "Permission is hereby granted" in words and "FreeType" in words, "what is this: with the licence of the engine and its parts")
	f._shut()
	root.size = Vector2i(390, 844)
	await frames(3)
	check(f._grid.columns == 2 and f.size.x < f.size.y, "a phone held upright: two columns")
	check(f.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).all(func(b: Button) -> bool: return b.get_global_rect().position.x >= 0 and b.get_global_rect().end.x <= f.size.x + 1), "and nothing beside the edge")
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	FrontSave.read()
	check(FrontSave.last == "" and FrontSave.sound, "a broken file is a fresh start")
	f.free()
	check(root.content_scale_size == Vector2i(1280, 720), "the games get the window as it was: %s" % root.content_scale_size)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _open() -> Launcher:
	change_scene_to_file(Launcher.MAIN)
	await frames(4)
	return current_scene


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await frames(2)
