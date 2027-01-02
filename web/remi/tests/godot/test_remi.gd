extends TestKit
## The game of Remi Game Studio with its ear for the page: what comes in is cleaned, what changes, changes in the running game. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const HERE: String = "res://remi_tests/"

var game: RemiBridge
var limits := Choices.new()


func run() -> void:
	await _same_as_the_page()
	await _numbers_are_the_starters()
	await _starts()
	await _name_and_sound()
	await _things()
	await _feel()
	await _hero()
	await _world()
	await _room()
	await _drawing()
	await _nonsense()
	await _light_and_way()
	await _presses()
	await _thumbs()
	await _paused()
	await _kept()
	await _kinds()
	await _roof()


func _load(name_: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(HERE + name_))


func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a)), "", true) == JSON.stringify(b, "", true)


func _same_as_the_page() -> void:
	var same: Dictionary = _load("same.json")
	var wrong := PackedStringArray()
	for pair: Array in same.clean:
		if not _same(limits.clean(pair[0]), pair[1]):
			wrong.append(JSON.stringify(pair[0]).left(80))
	check(same.clean.size() > 25 and wrong.is_empty(), "%d texts, whole and broken, become the same here as in the page %s" % [same.clean.size(), wrong])
	var off := 0
	for pair: Array in same.numbers:
		var mine: Dictionary = limits.numbers(pair[0])
		for key: String in pair[1]:
			off += int(not is_equal_approx(mine[key], pair[1][key]))
	check(off == 0, "every slider gives the same numbers here as in the page")


func _numbers_are_the_starters() -> void:
	var tested: Dictionary = limits.numbers(limits.all.first.feel)
	var other := PackedStringArray()
	for key: String in tested:
		if GameData.HERO.has(key) and not is_equal_approx(GameData.HERO[key], tested[key]):
			other.append(key)
	check(other.is_empty(), "the middle of every slider is what the start game was tested with %s" % other)
	var f := GameData.feel()
	var b: Dictionary = limits.all.body
	var off := PackedStringArray()
	for key: String in b:
		if key in f and not is_equal_approx(float(f.get(key)), float(b[key])):
			off.append("%s %s, the page has %s" % [key, f.get(key), b[key]])
	check(off.is_empty(), "the way finder of the page knows the same body %s" % off)


func _open() -> void:
	game = load("res://game/main.tscn").instantiate()
	get_root().add_child(game)
	await steps(3)


func _tell(what: Dictionary, wait: int = 3) -> void:
	game.hear(JSON.stringify(what))
	await steps(wait)


func _put(part: String, key: String, v: Variant) -> void:
	var c: Dictionary = game.mine.duplicate(true)
	if key == "":
		c[part] = v
	else:
		c[part][key] = v
	await _tell({"do": "choose", "choices": c})


func _heard(e: String) -> Array:
	return game.said.filter(func(w: Dictionary) -> bool: return w.e == e)


func _starts() -> void:
	await _open()
	check(_heard("ready").size() == 1 and game.mode == GameMain.Mode.TITLE, "it says that it is ready, on its title")
	await _tell({"do": "play"})
	check(game.mode == GameMain.Mode.PLAY and not get_root().get_tree().paused, "play goes into the game")


## A drawing stands on its tile, behind the hero, and is gone when it is taken away.
func _things() -> void:
	var lamp := {"name": "Lamp", "x": 9, "y": 21, "colours": ["10142a", "ffd15c"], "rows": [".00.", "0110", "0110"]}
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({"things": [lamp]})}))
	await frames(3)
	var there: Array = game.room.things
	check(there.size() == 1 and there[0].position == Vector2(9 * 24 + 12 - 2, 22 * 24 - 3) and there[0].get_index() < game.room.hero.get_index(), "a drawing stands on its tile, behind him")
	var im: Image = there[0].texture.get_image()
	check(im.get_pixel(0, 0).a == 0.0 and im.get_pixel(1, 1).to_html(false) == "ffd15c" and im.get_pixel(0, 1).to_html(false) == "10142a", "px for px as it is written")
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({})}))
	await frames(3)
	check(game.room.things.is_empty(), "and it is gone when somebody takes it away")


func _name_and_sound() -> void:
	await _put("name", "", "Moss Bell")
	check(ProjectSettings.get_setting("application/config/name") == "Moss Bell", "the name is the name of the game")
	await _put("sound", "loud", 3)
	await _put("sound", "music", 0)
	check(int(game.settings.SOUND) == 3 and int(game.settings.MUSIC) == 0, "loudness goes into the settings of the game")
	await _put("sound", "tune", "clock")
	check(GameData.MUSIC.ends_with("clock.res") and ResourceLoader.exists(GameData.MUSIC), "another tune plays")
	await _put("sound", "tune", "none")
	check(GameData.MUSIC == "", "and none, if one likes")
	var lent := RemiProject.lent.duplicate()          # in a browser a tune comes later than the game
	var away := DirAccess.create_temp("remi_tunes")
	RemiProject.lent = [away.get_current_dir() + "/"]
	await _put("sound", "tune", "pond")
	await _put("sound", "tune", "pond")
	check(GameData.MUSIC == "" and _heard("tune").map(func(w: Dictionary) -> String: return w.id) == ["pond"], "a tune that is not here is asked for, once")
	away.copy("res://remi/tunes/pond.res", away.get_current_dir().path_join("pond.res"))
	game.hear('{"do": "tune", "id": "clock"}')
	check(GameData.MUSIC == "", "another one that comes late is not played")
	game.hear('{"do": "tune", "id": "pond"}')
	await frames(2)
	check(GameData.MUSIC.ends_with("pond.res") and SndBand._me != null and SndBand._me.tune.layers.size() > 0, "and it plays when it is there")
	RemiProject.lent.assign(lent)
	await _put("sound", "tune", "none")


func _jump() -> float:
	var h := game.room.hero
	await steps(30)
	var from := h.position.y
	var top := from
	Input.action_press("act_jump")
	for i in 80:
		await steps(1)
		top = minf(top, h.position.y)
		if i == 40:
			Input.action_release("act_jump")
	Input.action_release("act_jump")
	return from - top


func _feel() -> void:
	var before := await _jump()
	var hero := game.room.hero
	await _put("feel", "jump", 100)
	var after := await _jump()
	check(after > before + 15.0, "he jumps higher at once: %.0f, then %.0f" % [before, after])
	check(hero == game.room.hero, "and it is still the same game, nothing began anew")
	await _put("feel", "jump", 50)


func _hero() -> void:
	var at := game.room.hero.position
	await _put("hero", "look", "tin")
	check(game.room.hero.position.distance_to(at) < 30.0 and game.mode == GameMain.Mode.PLAY, "another hero stands where the old one stood")
	var s: Dictionary = game._sheets["tin.side-action"]
	await _put("hero", "main", "rose")
	var tones: PackedColorArray = (s.paint as ShaderMaterial).get_shader_parameter("tones")
	var want: Array = Choices.dyed(limits.all.colours.rose.ramp, s.own.steel.size())      # the tapped colour as steel: so many tones, the dark ones darker
	check(range(want.size()).all(func(i: int) -> bool: return tones[i].is_equal_approx(Color(want[i]))), "his armour has the colour that was tapped")


func _world() -> void:
	var before := game.room.place.colour(4)
	await _put("world", "time", "night")
	var night := game.room.place.colour(4)
	check(not night.is_equal_approx(before) and night.get_luminance() < before.get_luminance(), "night comes at once")
	await _put("world", "mood", "ember")
	check(not game.room.place.colour(4).is_equal_approx(night), "another mood has other colours")


func _room() -> void:
	var lines: Array = game.mine.room.duplicate()
	var foes: int = game.room.foes_left()
	for y in lines.size():
		lines[y] = (lines[y] as String).replace("f", ".")
	lines[10] = (lines[10] as String).left(30) + "o" + (lines[10] as String).substr(31)
	await _put("room", "", lines)
	check(foes > 0 and game.room.foes_left() == 0, "%d foes are gone out of the running room" % foes)
	check(game.room.map.kind(0, 5) == ActMap.SOLID and game.mode == GameMain.Mode.PLAY, "the room stands and is played on")


func _drawing() -> void:
	await _tell({"do": "draw", "on": true})
	var at := game.room.hero.position
	Input.action_press("act_right")
	await steps(20)
	Input.action_release("act_right")
	check(game.room.hero.position == at and game.mode == GameMain.Mode.PLAY, "while somebody draws the world stands still")
	await _tell({"do": "show", "x": 99999, "y": -5})
	check(game.shown == Vector2(60 * 24 - 480, 0), "the picture never leaves the room: %s" % game.shown)
	game.room.hero.facing = -1
	var lines: Array = game.mine.room.duplicate()
	lines[4] = (lines[4] as String).left(40) + "#" + (lines[4] as String).substr(41)
	await _put("room", "", lines)
	check(game.drawing and game.room.hero.state().clip == "idle" and game.room.hero.facing == -1 and game.room.hero.position == at, "after a stroke he stands where he stood and looks the same way: %s, %d" % [game.room.hero.state().clip, game.room.hero.facing])
	await _tell({"do": "draw", "on": false})
	Input.action_press("act_right")
	await steps(30)
	Input.action_release("act_right")
	check(game.room.hero.position.x > at.x + 20.0, "then it goes on")


func _nonsense() -> void:
	var before := JSON.stringify(game.mine)
	for line: String in ["", "{", "[]", "{\"do\": 5}", "{\"do\": \"quit\"}", "{\"do\": \"press\", \"act\": \"ui_accept\", \"down\": true}", "{\"do\": \"show\", \"x\": \"a\"}", "{\"do\": \"way\", \"way\": 7}"]:
		game.hear(line)
	await steps(2)
	check(JSON.stringify(game.mine) == before, "nonsense changes nothing")
	check(not Input.is_action_pressed("ui_accept"), "and only the buttons of the game can be pressed")
	await _tell({"do": "choose", "choices": "x"})
	check(game.mine.hero.look == limits.all.first.hero.look, "choices that are none become the first ones")


## The rooms that tests/make_same.js drew, each with the way that the page found: the real hero has to get through every one of them.
func _light_and_way() -> void:
	var ways: Array = _load("ways.json")
	var lost := PackedStringArray()
	for i in ways.size():
		await _tell({"do": "choose", "choices": {"remi": 1, "room": ways[i].room, "feel": ways[i].feel}})
		await _tell({"do": "way", "way": ways[i].way})
		var n := 0
		while game.mode == GameMain.Mode.PLAY and n < 2400:
			await steps(5)
			n += 5
		if game.mode != GameMain.Mode.WON:
			lost.append("%d: %s at %s after %d steps" % [i, GameMain.Mode.find_key(game.mode), game.room.hero.position, n])
	check(ways.size() >= 20 and lost.is_empty(), "%d of %d drawn rooms are won on the way that the page found %s" % [ways.size() - lost.size(), ways.size(), lost])


func _presses() -> void:
	await _tell({"do": "choose", "choices": {}})
	await _tell({"do": "title"})
	await _tell({"do": "play"}, 30)
	var x := game.room.hero.position.x
	await _tell({"do": "press", "act": "right", "down": true}, 30)
	await _tell({"do": "press", "act": "right", "down": false})
	check(game.room.hero.position.x > x + 30.0, "the thumb buttons of the page walk")


func _thumbs() -> void:
	await _tell({"do": "choose", "choices": {}})
	await _tell({"do": "title"})
	check("Z" in GameData.WORDS.begin and GameData.WORDS.keys != "", "with keys the title speaks of keys")
	await _tell({"do": "touch", "on": true})
	check(GameData.WORDS.begin == "TAP TO PLAY" and GameData.WORDS.keys == "" and not "JUMP" in GameData.WORDS.again, "with thumbs of a tap, and of no key")
	await steps(40)
	await _tell({"do": "tap"}, 3)
	var up := game.room.hero.vel.y
	check(game.mode == GameMain.Mode.PLAY and up >= 0.0 and game.room.hero.st != "jump", "a tap begins, and is not the first jump")
	await steps(150)
	var wants := _heard("want")
	var signs := game.room.get_children().filter(func(n: Node) -> bool: return n is ActHint)
	check(not wants.is_empty() and wants.back().acts == ["act_right"], "the page hears which button is wanted: %s" % [wants])
	check(not signs.is_empty() and signs.all(func(n: Node) -> bool: return n.modulate.a == 0.0), "and no key hangs over his head")
	await _tell({"do": "press", "act": "right", "down": true}, 60)
	await _tell({"do": "press", "act": "right", "down": false})
	check(not "act_right" in _heard("want").back().acts, "done: that button goes out, the next one comes: %s" % [_heard("want").back().acts])
	var far := game.room.hero.position.x
	await _tell({"do": "tap"}, 3)
	check(absf(game.room.hero.position.x - far) < 12.0, "a tap on the picture while one plays does nothing")
	await _tell({"do": "again"}, 2)
	check(game.mode == GameMain.Mode.PLAY and game.clock < 6 and absf(game.room.hero.position.x - game.room.map.spawn("P").x) < 2.0, "Again: from the start, the clock too")
	game.room.hero.place(Vector2(game.room.goal))
	await steps(6)
	await _tell({"do": "tap"}, 3)
	check(game.mode == GameMain.Mode.WON, "a tap right at the light is still one of the fight")
	await steps(40)
	await _tell({"do": "tap"}, 3)
	check(game.mode == GameMain.Mode.PLAY, "a later one plays again")
	await _tell({"do": "touch", "on": false}, 120)
	signs = game.room.get_children().filter(func(n: Node) -> bool: return n is ActHint)
	check("Z" in GameData.WORDS.begin and not signs.is_empty() and signs.all(func(n: Node) -> bool: return n.modulate.a == 1.0) and _heard("want").back().acts == [], "keys again: the signs are back, no button is lit")


## Somebody pauses and then wishes something: what is new must not stand there gray. And the pause menu and the sliders of the page speak of the same loudness.
func _paused() -> void:
	await _tell({"do": "choose", "choices": {}})
	await _tell({"do": "title"})
	await _tell({"do": "play"}, 10)
	await _tell({"do": "pause"}, 10)
	check(game.mode == GameMain.Mode.PAUSE and game.get_tree().paused, "it pauses")
	await _put("hero", "look", "tin")
	check(not game.get_tree().paused and game.mode != GameMain.Mode.PAUSE, "another hero out of the pause menu: nothing stands still any more")
	await _tell({"do": "play"}, 10)
	await _tell({"do": "pause"}, 10)
	await _put("room", "", (limits.all.starts.climb.game as Dictionary).room)
	check(not game.get_tree().paused, "nor after another room")
	await _tell({"do": "play"}, 10)
	await _tell({"do": "pause"}, 10)
	game.said.clear()
	game.menu_at = game.menu.find("MUSIC")
	await _tap("act_left")
	check(_heard("loud").size() == 1 and _heard("loud")[0].music == int(game.settings.MUSIC) and int(game.mine.sound.music) == int(game.settings.MUSIC), "music turned down in the pause menu: the page hears it %s" % [_heard("loud")])
	var low := int(game.settings.MUSIC)
	await _put("sound", "loud", 3)
	check(int(game.settings.SOUND) == 3 and int(game.settings.MUSIC) == low, "and the next choice of the page does not turn it up again")
	await _put("sound", "music", 0)
	await _tell({"do": "pause"}, 10)


func _tap(act: String) -> void:
	Input.action_press(act)
	await steps(2)
	Input.action_release(act)
	await steps(2)


## What the game keeps lies in a folder that is always the same, or a game with another name keeps nothing at all. Packed games have a file each.
func _kept() -> void:
	var at := OS.get_user_data_dir()
	await _put("name", "", "Quite Another Name")
	check(OS.get_user_data_dir() == at and DirAccess.dir_exists_absolute(OS.get_user_data_dir()), "another name keeps its things in the same folder: %s" % OS.get_user_data_dir())
	check(RemiBridge.kept_as("Moss Bell") != RemiBridge.kept_as("Far Lamps") and RemiBridge.kept_as("Zoe's \"Old\" Hall!") == "user://game_zoe_s__old__hall_.cfg", "packed games have a file each, with a name that any disk takes")


func steps(n: int) -> void:
	for i in n:
		await physics_frame


func _numbers_now() -> String:
	return var_to_str([GameData.HERO, GameData.FOE, GameData.HINTS, GameData.WORDS, GameData.PLACE, GameData.PICTURE, GameData.ROOM, GameData.MUSIC, game.view.size, game.view.small.size])


## Another kind of game while this one runs, and back again: nothing of the one stays in the other.
func _kinds() -> void:
	var room_ := limits.clean({"hero": {"look": "tin"}})
	var run_ := limits.clean({"hero": {"look": "tin"}, "kind": "endless-run"})
	await _tell({"do": "choose", "choices": room_})
	await _tell({"do": "play"})
	var before := _numbers_now()
	var nodes := game.view.world.get_child_count()
	var other := 0
	for i in 10:
		await _tell({"do": "choose", "choices": run_, "best": 40.0})
		other += int(not (game.room is GameRun) or game.view.size != Vector2i(640, 360) or game.mode != GameMain.Mode.PLAY)
		await _tell({"do": "choose", "choices": room_})
		other += int(game.room is GameRun or _numbers_now() != before or game.view.world.get_child_count() != nodes)
	check(other == 0, "ten times to the endless run and back: every number, the picture and the room are as before")
	await _tell({"do": "choose", "choices": run_, "best": 40.0})
	check((game.room as GameRun)._flag == 40, "his flag stands where he came at his best in this very game")
	await _tell({"do": "draw", "on": true})
	check(not game.drawing and not game.get_tree().paused, "there is no room to draw in, and the game does not stand still for it")
	await _tell({"do": "way", "way": []})
	await frames(600)
	check((game.room as GameRun).far > 60 and game.mode == GameMain.Mode.PLAY, "Show me: he runs %d metres in ten seconds" % (game.room as GameRun).far)
	game.said.clear()
	await frames(12)
	check(game.said.any(func(w: Dictionary) -> bool: return w.get("metres", 0) > 60), "and the page hears how far")
	await _tell({"do": "choose", "choices": limits.clean(run_.merged({"road": {"foes": 0, "boxes": 0, "spikes": 0, "holes": 0, "coins": 100}}, true))})
	await frames(30)
	var way := game.room as GameRun
	check(way.far < 20 and way.parts.all(func(p: ActMap) -> bool: return not p.spawns.has("f")) and way.coins.all > 40, "another road is laid once the dial rests: nobody on it, %d coins" % way.coins.all)
	await _tell({"do": "choose", "choices": limits.clean(run_.merged({"world": {"mood": "ember", "time": "night"}, "hero": {"look": "nettle"}}, true))})
	check(game.room is GameRun and game.mode == GameMain.Mode.PLAY, "another hero in another world begins the run anew")
	game.room.hero.take({"name": "x", "damage": 99, "dir": 1, "knock": 0.0})
	await frames(3)
	check(game.mode == GameMain.Mode.LOST, "without a heart the run is over")
	await _tell({"do": "choose", "choices": room_})


## Run and shoot: there and back leaves nothing behind, its dials reach the gun, the big one is told, and whoever only shows the way finds it asleep.
func _roof() -> void:
	var room_ := limits.clean({"hero": {"look": "tin"}})
	var roof := limits.clean({"hero": {"look": "tin"}, "kind": "run-shoot"})
	await _tell({"do": "choose", "choices": room_})
	await _tell({"do": "play"})
	var before := _numbers_now()
	var nodes := game.view.world.get_child_count()
	var other := 0
	for i in 5:
		await _tell({"do": "choose", "choices": roof})
		other += int(not (game.room is GameRoof) or game.mode != GameMain.Mode.PLAY or (game.room as GameRoof).boss == null)
		await _tell({"do": "choose", "choices": room_})
		other += int(game.room is GameRoof or _numbers_now() != before or game.view.world.get_child_count() != nodes)
	check(other == 0, "five times to the roofs and back: every number and the room are as before")
	await _tell({"do": "choose", "choices": roof})
	var hero := game.room.hero as GameGunner
	var damage: int = hero.feel.gun.damage
	var health: int = (game.room as GameRoof).boss.data.hp
	await frames(20)
	await _tell({"do": "press", "act": "attack", "down": true}, 3)
	await _tell({"do": "press", "act": "attack", "down": false}, 3)
	check(hero.did.get("shoot", 0) == 1 and hero.state().clip == "aim_f", "the big button shoots, and every hero has his pictures for it: %s" % hero.state().clip)
	for look: String in limits.all.heroes:
		check(GameAims.ALL.keys().all(func(c: String) -> bool: return SprSheet.open("res://remi/heroes/%s.run-shoot" % look).has(c)), "%s can point eight ways" % look)
	await _tell({"do": "choose", "choices": limits.clean(roof.merged({"gun": {"power": 100, "rate": 100, "kick": 0, "sparks": 0, "boss": 100}}, true))})
	hero = game.room.hero
	check(hero.feel.gun.damage > damage and (game.room as GameRoof).boss.data.hp > health, "its dials: a shot takes %d instead of %d, the big one has %d instead of %d" % [hero.feel.gun.damage, damage, (game.room as GameRoof).boss.data.hp, health])
	await _tell({"do": "choose", "choices": limits.clean(roof.merged({"gun": {"kick": 100}}, true))})
	hero = game.room.hero
	hero.god = true
	var top := INF
	for i in 4:
		await _tell({"do": "press", "act": "attack", "down": true}, 70)
		await _tell({"do": "press", "act": "jump", "down": true}, 12)
		await _tell({"do": "press", "act": "down", "down": true}, 3)
		await _tell({"do": "press", "act": "attack", "down": false}, 0)
		for k in 60:
			await physics_frame
			top = minf(top, hero.position.y)
		await _tell({"do": "press", "act": "jump", "down": false}, 1)
		await _tell({"do": "press", "act": "down", "down": false}, 1)
	check(hero.did.get("big", 0) >= 3 and top >= 70.0, "the hardest kick throws him, but not out of the picture: highest at %.0f px, %d big shots" % [top, hero.did.get("big", 0)])
	await _tell({"do": "choose", "choices": limits.clean(roof.merged({"gun": {"power": 100, "rate": 100, "kick": 0, "sparks": 0, "boss": 100}}, true))})
	hero = game.room.hero
	game.said.clear()
	hero.god = true
	var big := (game.room as GameRoof).boss
	hero.place(big.position - Vector2(150, 0))
	await frames(40)
	check(_heard("big").any(func(w: Dictionary) -> bool: return w.how == "wakes"), "the page hears that it wakes")
	big.take({"name": "x", "damage": 9999, "dir": 1, "knock": 0.0, "break": true})
	await frames(200)
	check(_heard("big").any(func(w: Dictionary) -> bool: return w.how == "down") or big.awake(), "and that it is down %s" % [_heard("big")])
	await _kept_place(roof)
	await _tell({"do": "again"})
	game.studio = true
	await frames(900)
	check(game.room.hero.hp == game.room.hero.feel.max_hp and game.mode == GameMain.Mode.PLAY, "while one turns dials for a quarter of a minute nobody shoots him down")
	await _tell({"do": "press", "act": "down", "down": true}, 4)
	await _tell({"do": "press", "act": "down", "down": false}, 4)
	hero = game.room.hero
	for i in 290:
		await frames(1)
	check(hero.hp < hero.feel.max_hp, "but whoever plays has to look out")
	game.studio = false
	await _tell({"do": "way", "way": []})
	check((game.room as GameRoof).quiet and (game.room as GameRoof).burns(), "Show me: the light burns, and the big one sleeps on")
	await _tell({"do": "draw", "on": true})
	check(game.drawing, "the roof can be drawn")
	await _tell({"do": "draw", "on": false})
	game.queue_free()


## A dial or a drawn coin leaves him where he is. Another beginning, or a kettle right there, and he begins at the start, whole, with time to look round.
func _kept_place(roof: Dictionary) -> void:
	await _tell({"do": "choose", "choices": roof})
	await _tell({"do": "again"})
	var room := game.room as GameRoof
	room.hero.place(Vector2(24 * 12.5, room.hero.position.y))
	await frames(3)
	var at := game.room.hero.position
	var lines: Array = roof.room.duplicate()
	lines[21] = lines[21].substr(0, 3) + "o" + lines[21].substr(4)
	await _tell({"do": "choose", "choices": limits.clean(roof.merged({"room": lines}, true))}, 2)
	check(game.room.hero.position.distance_to(at) < 4.0 and game.room.coins.all > 0, "a coin is drawn: he stays where he is")
	game.room.hero.place(Vector2(532, game.room.hero.position.y))
	game.room.hero.hp = 3
	var yard := limits.clean((limits.all.games["run-shoot"].starts.yard.game as Dictionary).merged({"kind": "run-shoot"}))
	await _tell({"do": "choose", "choices": yard}, 2)
	room = game.room
	check(room.hero.position.distance_to(room.map.spawn("P")) < 30.0 and room.hero.hp == room.hero.feel.max_hp, "another beginning: he stands at its start, whole: %s" % room.hero.position)
	var foe := room.foes[0]
	room.hero.place(foe.position - Vector2(40, 0))
	await _tell({"do": "choose", "choices": limits.clean(yard.merged({"hero": {"look": "remi"}}, true))}, 2)
	room = game.room
	check(room.hero.position.distance_to(room.map.spawn("P")) < 30.0, "another hero, and somebody waited right there: he begins at the start")
	await _tell({"do": "choose", "choices": roof})
