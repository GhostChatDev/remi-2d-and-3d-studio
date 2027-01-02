class_name RemiBridge
extends GameMain
## The game of the starter with an ear for the page around it. The page sends one line of JSON, {"do": ...}; the game answers with lines, {"e": ...}.
## Everything that comes in goes through choices.gd first: only known words and numbers inside their limits reach the game. No network, no eval.
##   {"do": "choose", "choices": remi.json}   changes the running game, only what is different, without a reload
##   {"do": "draw", "on": true}               the world stands still and the picture goes where {"do": "show", "x": 0, "y": 306} says
##   {"do": "clip", "clip": "run"}            shows the page every picture of a move; {"do": "pose", ...} one pose: both see moves.gd
##   {"do": "hear", "sound": "jump"}          plays one sound by itself and tells the page its line: {"e": "noise", "wave": [...]}
##   {"do": "picture", "id": "p1", "wide": 1280}   the next drawn screen: {"e": "picture", "id": "p1", "w": ..., "h": ..., "data": "<PNG base64>"} or error "none"
##   {"do": "look", "id": "a", ...} {"do": "try", "id": "b", ...} {"do": "unlook"}      a second room behind the scenes, seen and played by a test player, while this one goes on: eyes.gd
##   {"do": "touch", "on": true}              thumbs play: no keys on the title, and instead of a key over his head the page is told which button: {"e": "want", "acts": ["act_jump"]}
##   {"do": "tap"} a finger on the picture: begins, or goes on     {"do": "again"} from the start of the room
##   {"do": "project", "zip": "/remi/project.zip", "choices": {}}      the whole Godot project (project.gd): {"e": "project", "files": {path: base64}}, only what is not as in the zip
##   choices.kind says which game it is: "endless-run", "run-shoot", "castle" and "duel" lie in res://remi/kinds/ and take the place of the room, here and now. {"best": 312} beside the choices: how far
##   somebody came in this one; {"e": "now", "metres": 40, "best": 312} tells the page
##   {"do": "play"} {"do": "title"} {"do": "press", "act": "jump", "down": true} {"do": "way", "way": [...]} {"do": "calm", "on": true}
## On a page: window.RemiPage = {start: "<remi.json>", studio: true, heard: function (line) {}}; the game puts its ear there as RemiPage.tell.
## Pictures and tunes from outside have one door each: wear(sheet), paint(ramps, high), tune(path).

const Choices := preload("res://remi/choices.gd")
const IDLE: int = 300                            # steps without a button: nobody plays
const HEROES: Array[String] = ["res://remi/heroes/", "/remi/heroes/"]      # what came along, and what the page has fetched
const HERO_ART: String = "res://art/hero"       # the sheet that hero.gd asks for
const PAINT: Shader = preload("res://remi/paint.gdshader")
const KINDS: Dictionary = {"endless-run": "res://remi/kinds/endless-run", "run-shoot": "res://remi/kinds/run-shoot", "castle": "res://remi/kinds/castle", "duel": "res://remi/kinds/duel"}      # what tools/build.js laid there; "side-action" is the game itself
const OTHER: int = 60                            # signs that differ: from here on it is another room
const EVERY: int = 6                             # steps between two words about where the hero is
const THUMBS: Dictionary = {"begin": "TAP TO PLAY", "keys": "", "again": "TAP: AGAIN"}      # instead of those in GameData.WORDS
const CALM: int = 30                             # steps after the end in which a tap is still one of the fight
const STILL: int = 30                            # so long he stands before a picture is painted while somebody plays

var limits := Choices.new()
var mine: Dictionary
var studio: bool = true                          # false: the game out of the zip, without tools
var drawing: bool = false
var shown := Vector2.ZERO                        # upper left corner of the picture while somebody draws
var said: Array[Dictionary] = []                 # without a page (tests): the last words of the game
var _page: JavaScriptObject
var _ear: JavaScriptObject
var _sheets: Dictionary = {}                     # look -> {sheet, view, paint, own}
var _painted: Array = JSON.parse_string(FileAccess.get_file_as_string("res://remi/heroes/have.json"))      # each hero in each way of playing that the page can fetch
var _moves := RemiMoves.new()                    # own moves of the hero
var _still: int = 0                              # steps he has been standing, or dancing at the light
var _hints: Dictionary = {}                      # all of the starter
var _guide: RefCounted                           # WayBot or RunBot
var kind: String = "side-action"
var _own: Dictionary = {}                        # what GameData holds for side-action
var _asked_hero: String = ""           # the hero that the page is fetching
var _asked: String = ""                          # the tune that the page was asked for last
var _roads: int = 0                              # steps until a road with other dials is laid
var _was: Dictionary = {}
var _dials: int = 0                              # steps until own sounds are worked out
var thumbs: bool = false                         # played by touch
var _words: Dictionary                           # those of the starter
var _want: Array = []                            # the buttons that the page lights up
var _since: int = 0                              # steps since the last change of mode
var _shot: ShootBot = null                       # he shoots for the guide, where there is a gun
var _big: GameBoiler = null                      # the big one of run-shoot, until he has woken it
var _alone: int = IDLE                           # steps since the last button
var _zip: String = ""                            # somebody waits for the whole project
var _eyes := RemiEyes.new(self)                  # looks at a game behind the scenes


func _ready() -> void:
	var first: Variant = null
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("RemiPage")
	if _page != null:
		first = JSON.parse_string(str(_page.start))
		studio = bool(_page.studio)
		_ear = JavaScriptBridge.create_callback(func(words: Array) -> void: hear(str(words[0]) if not words.is_empty() else ""))
		_page.tell = _ear
	_words = GameData.WORDS
	mine = limits.clean(first)
	settings_file = "user://remi.cfg" if studio else kept_as(mine.name)
	if mine.has("kind"):
		_lay(mine.kind)
	_moves.limits = limits
	_moves.say = _say
	add_child(_moves)
	add_child(_eyes)
	_numbers()
	_look()
	settings.merge({"SOUND": mine.sound.loud, "MUSIC": mine.sound.music}, true)
	_dials = 6 if not mine.noises.is_empty() else 0
	super()
	if studio:
		settings.merge({"SOUND": mine.sound.loud, "MUSIC": mine.sound.music, "LESS MOTION": 0}, true)
		_apply()
	_say({"e": "ready", "choices": mine})


## Packed games of one address share one folder (tools/build.js), so each keeps its settings and its best run under its own name.
static func kept_as(name_: String) -> String:
	var plain := ""
	for c in name_.to_lower():
		plain += c if c in "abcdefghijklmnopqrstuvwxyz0123456789" else "_"
	return "user://game_%s.cfg" % plain


## What somebody sets in the pause menu, the page has to know: its sliders show the same.
func _menu(chosen: bool) -> void:
	super(chosen)
	if studio and (int(settings.SOUND) != int(mine.sound.loud) or int(settings.MUSIC) != int(mine.sound.music)):
		mine.sound.merge({"loud": int(settings.SOUND), "music": int(settings.MUSIC)}, true)
		_say({"e": "loud", "loud": mine.sound.loud, "music": mine.sound.music})


func _say(what: Dictionary) -> void:
	if _page != null:
		_page.heard(JSON.stringify(what))
	else:
		said.append(what)
		if said.size() > 60:
			said.pop_front()


## A line from the page. What nobody knows is left lying.
func hear(line: String) -> void:
	var w: Variant = JSON.parse_string(line)
	if not w is Dictionary or not w.get("do") is String:
		return
	match w.do:
		"choose":
			if w.get("best") is float:
				_best_is(int(_number(w.best)))
			choose(limits.clean(w.get("choices")))
		"draw": draw(bool(w.get("on", false)))
		"show": _show_at(Vector2(_number(w.get("x")), _number(w.get("y"))))
		"hero" when w.get("id") is String and w.id == _asked_hero:
			_asked_hero = ""
			_look()
			_again(false)
		"tune" when w.get("id") is String and w.id == mine.sound.tune and GameData.MUSIC == "":
			GameData.MUSIC = _tune_of(mine.sound.tune)
			tune(GameData.MUSIC)
		"play": play()
		"title": title()
		"touch": touch(bool(w.get("on", false)))
		"tap" when mode != Mode.PLAY and _since > CALM: play()
		"again": again()
		"glad":                              # his dance, there where he stands, until somebody moves him
			play()
			room.hero.glad = true
		"calm":
			settings["LESS MOTION"] = int(bool(w.get("on", false)))
			_apply()
		"press" when w.get("act") is String and ActInput.ACTIONS.has("act_" + w.act):
			if bool(w.get("down", false)):
				Input.action_press("act_" + w.act)
			else:
				Input.action_release("act_" + w.act)
		"pause" when mode == Mode.PLAY or mode == Mode.PAUSE:
			Input.action_press("game_pause")
			Input.action_release.call_deferred("game_pause")
		"way": show_way(limits.way(w.get("way")))
		"hear": _hear(str(w.get("sound")))
		"project":
			choose(limits.clean(w.get("choices")))
			_zip = str(w.get("zip"))
		"clip": _moves.tell(str(w.get("clip")))
		"pose": _moves.pose(w)
		"picture": _picture(w.get("id"), w.get("wide"))
		"look": _eyes.look(w)
		"try": _eyes.attempt(w)
		"unlook": _eyes.stop()


## Read the finished viewport, even when the game is paused or on its title.
func _picture(id: Variant, wide: Variant) -> void:
	var answer := {"e": "picture", "id": id if id is String else "", "error": "none"}
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_say(answer)
		return
	var width := 1280
	if (wide is float or wide is int) and is_finite(wide):
		width = int(clampf(wide, 160.0, 1920.0))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image != null and not image.is_empty():
		if image.get_width() > width:
			var height := maxi(1, roundi(float(image.get_height()) * width / image.get_width()))
			image.resize(width, height, Image.INTERPOLATE_LANCZOS)
		var png := image.save_png_to_buffer()
		if not png.is_empty():
			answer.erase("error")
			answer.merge({"w": image.get_width(), "h": image.get_height(), "data": Marshalls.raw_to_base64(png)})
	_say(answer)


func _number(v: Variant) -> float:
	return clampf(v, -10000.0, 10000.0) if (v is float or v is int) and is_finite(v) else 0.0


# --- what somebody chose ----------------------------------------------------------------------------------------------------------

## Another kind of game: its numbers, words, foe and place go into GameData before its room is built. It has a room of its own class, everything else is shared.
func _lay(id: String) -> void:
	if _own.is_empty():
		_own = {"HERO": GameData.HERO.duplicate(true), "FOE": GameData.FOE, "HINTS": GameData.HINTS.duplicate(), "WORDS": GameData.WORDS, "PLACE": GameData.PLACE, "PICTURE": GameData.PICTURE}
	kind = id
	var d := _own
	if KINDS.has(id):
		d = (load(KINDS[id].path_join("data.gd")) as GDScript).get_script_constant_map().merged({"PLACE": KINDS[id].path_join("place")}, true)
	GameData.HERO = d.HERO.duplicate(true)
	GameData.FOE = d.FOE
	GameData.PLACE = d.PLACE
	GameData.PICTURE = d.PICTURE
	_hints = d.HINTS.duplicate()
	_words = d.WORDS
	touch(thumbs)
	view.size = GameData.PICTURE
	view._wide = view.size.x                          # the view puts this width back whenever the window changes (an upright phone has its own)
	view.small.size = view.size
	if view.is_inside_tree():
		view.fit()


func _room() -> GameRoom:
	match kind:
		"endless-run": return GameRun.new()
		"run-shoot": return GameRoof.new()
		"castle": return GameCastle.new()
		"duel": return GameRing.new()
	return GameRoom.new()


func _runs() -> bool:
	return room is GameRun


## A road or a stage: nobody has drawn it, and nobody can.
func _bare() -> bool:
	return room is GameRun or room is GameRing


## How far somebody came in this game before: the page keeps it, for each game its own.
func _best_is(metres: int) -> void:
	if metres == GameRun.best:
		return
	GameRun.best = metres
	if room is GameRun:
		(room as GameRun)._flag = metres


## Only what differs from now is touched, and only as much of the game as it needs.
func choose(new: Dictionary) -> void:
	var old := mine
	mine = new
	var other: bool = new.get("kind", "side-action") != kind
	if other:
		draw(false)
		_lay(new.get("kind", "side-action"))
	var anew: bool = other or new.get("things") != old.get("things") or (new.room != old.room and not _bare()) or new.get("gun") != old.get("gun") or new.get("halls") != old.get("halls") or new.get("bout") != old.get("bout") or (kind == "duel" and new.feel != old.feel) or new.hero.look != old.hero.look or new.hero.get("arm") != old.hero.get("arm") or new.hero.get("gun") != old.hero.get("gun")
	_numbers()
	var dressed_anew: bool = other and _hero_of(new.hero.look, new.get("kind", "side-action")) != _hero_of(old.hero.look, old.get("kind", "side-action"))
	if new.hero != old.hero or new.moves != old.moves or dressed_anew:      # a duel and a roof have pictures of their own, also for the same hero
		_look()
	if other:                                        # the new game stands there and waits, or runs if the old one did
		get_tree().paused = false
		var played := mode == Mode.PLAY
		build()
		mode = Mode.TITLE
		if played:
			start()
	elif anew:
		_again(_much_new(old.room, new.room))
	elif not other and new.get("road") != old.get("road"):
		_roads = 15                                  # a dial that is still being turned lays no road yet
	if not anew and new.hero != old.hero:
		_glow()
	if new.noises != old.noises:
		_dials = 6
	if new.feel != old.feel and not anew:
		var hp := room.hero.hp
		room.hero.set_feel(GameData.feel())
		room.hero.hp = hp
	if new.world != old.world or other:
		_paint_place()
	if new.sound != old.sound:
		settings.merge({"SOUND": new.sound.loud, "MUSIC": new.sound.music}, true)
		_apply()
	if new.sound.tune != old.sound.tune:
		tune(GameData.MUSIC)
	hud.queue_redraw()


## A dial that is still being turned makes no sound yet: a sound a frame, once the hand rests.
func _tune_noises() -> void:
	_dials -= 1
	if _dials > 0:
		return
	for event: String in GameSounds.EVENTS:
		if GameSounds.wear_one(event, mine.noises.get(event)):
			_dials = 1
			return


## Somebody wants to hear one sound now. The page draws the line of it.
func _hear(event: String) -> void:
	if not GameSounds.EVENTS.has(event):
		return
	var how: Variant = mine.noises.get(event)
	GameSounds.wear_one(event, how)
	GameSounds.hear(event)
	var wave := []
	if how != null:                                # its line is read from the sound that is worn: to work it out again takes too long on a phone
		var s: PackedByteArray = (SndBox._stream(GameSounds.FLAT[event]) if GameSounds.FLAT.has(event) else SndLayers._streams("own_" + event)[0]).data
		var n := s.size() / 2
		for i in 72:
			var top := 0
			for k in range(i * n / 72, (i + 1) * n / 72, 3):
				top = maxi(top, absi(s.decode_s16(k * 2)))
			wave.append(roundi(top / 327.67))
	_say({"e": "noise", "sound": event, "own": how != null, "wave": wave})


## The numbers of GameData, which are changeable here (see tools/build.js).
func _numbers() -> void:
	var n: Dictionary = limits.numbers(mine.feel)
	for key: String in n:
		if key in ["BLOW", "SHAKE"]:
			continue
		GameData.HERO[key] = n[key]
	GameData.BLOW = n.BLOW
	GameData.SHAKE = n.SHAKE
	if mine.has("gun"):
		GameKitchen.TIMES = limits.times(mine.gun)
	if mine.has("halls"):
		GameHalls.TIMES = limits.times(mine.halls, limits.all.games.castle.halls)
	if mine.has("road"):
		GameRoad.MANY = limits.many(mine.road)
	elif mine.has("bout"):
		_bout(mine)
	else:
		GameData.ROOM = [] as Array[String]
		GameData.ROOM.assign(mine.room)
	var whole := "".join(mine.room)
	if _hints.is_empty():
		_hints = GameData.HINTS.duplicate()
	GameData.HINTS = {}
	for letter: String in _hints:                # a hint whose place somebody drew over is not given
		if letter in whole or _hints[letter].has("when") or mine.has("road") or mine.has("bout"):
			GameData.HINTS[letter] = _hints[letter]
	GameData.THINGS = mine.get("things", [])
	GameData.MUSIC = _tune_of(mine.sound.tune)
	ProjectSettings.set_setting("application/config/name", mine.name)
	get_window().title = mine.name + (" · Remi Game Studio" if studio else "")


## A duel: its dials, and the stage it stands on. The words for thumbs stay those of the page.
func _bout(c: Dictionary) -> void:
	var t: Dictionary = limits.times(c.bout, limits.all.games.duel.bout)
	GameBout.RIVAL = roundi(t.rival)
	GameBout.TIMES = {"health": t.health, "harm": t.harm, "clock": t.clock, "stage": t.stage}
	GameData.ROOM.assign((load(KINDS.duel.path_join("data.gd")) as GDScript).get_script_constant_map().ROOM)


func _project() -> void:
	var p := RemiProject.new()
	var key := _hero_of(mine.hero.look, mine.get("kind", "side-action"))
	if not _sheets.has(key):                          # still on its way when the kind was changed a moment ago
		_sheets[key] = _open(key)
	p.make(_zip, mine, _moves.pictures, _tones(_sheets[key]), hero_at(key))
	_zip = ""
	var files := {}
	for file: String in p.files:
		files[file] = Marshalls.raw_to_base64(p.files[file])
	_say({"e": "project", "files": files, "problems": p.problems, "notes": p.notes})


func _tones(s: Dictionary) -> PackedColorArray:
	var ramps: Dictionary = limits.hero_ramps(mine.hero, s.own)
	var tones := PackedColorArray()
	for name: String in s.own:
		for c: String in ramps[name]:
			tones.append(Color(c))
	tones.resize(40)
	return tones


func _look() -> void:
	var hero: Dictionary = limits.all.heroes[mine.hero.look]
	var key := _hero_of(mine.hero.look, mine.get("kind", "side-action"))
	GameData.WEAPON = limits.arm(mine.hero)
	GameKitchen.ARM = limits.gun_of(mine.hero)
	GameData.INK = limits.ink(mine.hero)
	GameData.FEEL = {"blade": hero.blade, "ghost": hero.ghost, "signature": GameData.FEEL.signature}
	if not _sheets.has(key):
		_sheets[key] = _open(key)
	var s: Dictionary = _sheets[key]
	(s.paint as ShaderMaterial).set_shader_parameter("tones", _tones(s))
	(s.view as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	wear(s.sheet)
	_moves.wear(key, s, mine.moves)


## A hero has a sheet for each way of playing, 1 to 1.5 MB (heroes/, tools/heroes.py). The page is asked for one that is not here and says {"do": "hero"} when
## it lies there; until then he wears the nearest that is here. One comes along with the game itself.
func _hero_of(look: String, kind_: String) -> String:
	var want := "%s.%s" % [look, kind_ if kind_ in ["run-shoot", "duel"] else "side-action"]
	if not want in _painted:                          # nobody has painted him in this way of playing yet: the wanderer lends his body
		want = "wanderer." + want.get_slice(".", 1)
	if hero_at(want) != "":
		return want
	if _asked_hero != want:
		_asked_hero = want
		_say({"e": "hero", "id": want})
	for key: String in _painted:                       # until it is there: anybody who can play this
		if key.ends_with("." + want.get_slice(".", 1)) and hero_at(key) != "":
			return key
	return "remi.side-action"


## Its file without an ending, or "".
static func hero_at(key: String) -> String:
	for from: String in HEROES:
		if FileAccess.file_exists(from + key + ".json") and (FileAccess.file_exists(from + key + ".png") or ResourceLoader.exists(from + key + ".png")):
			return from + key
	return ""


## A sheet whose colours are only numbers of tones (tools/build.js), painted once on the graphics card whenever somebody picks a colour.
func _open(key: String) -> Dictionary:
	var sheet := SprSheet.open(hero_at(key))
	var view_ := SubViewport.new()
	view_.size = Vector2i(sheet.texture.get_size())
	view_.transparent_bg = true
	view_.set("disable_3d", true)                    # by its word: the small engine for 2D games has no 3D and no such switch
	view_.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var paper := Sprite2D.new()
	paper.centered = false
	paper.texture = sheet.texture
	paper.material = ShaderMaterial.new()
	paper.material.shader = PAINT
	view_.add_child(paper)
	add_child(view_)
	sheet.texture = view_.get_texture()
	return {"sheet": sheet, "view": view_, "paper": paper, "paint": paper.material, "own": JSON.parse_string(FileAccess.get_file_as_string("res://remi/heroes/%s.ramps.json" % key.get_slice(".", 0)))}


## From the next build() on the hero wears this sheet.
func wear(sheet: SprSheet) -> void:
	SprSheet._open[HERO_ART] = sheet


func _glow() -> void:
	var feels := FxFeel.of(room.hero)
	if feels != null:
		feels.style = FxStyle.from(GameData.FEEL)
		feels.trail.colours = feels.style.blade


## Its file, or "" when there is none or it is still on its way: the page is asked for it once, and says {"do": "tune"} when it lies there.
func _tune_of(id: String) -> String:
	var path := "" if id == "none" else RemiProject.tune_at(id)
	if id != "none" and path == "" and _asked != id:
		_say({"e": "tune", "id": id})
	_asked = id
	return path


func tune(path: String) -> void:
	if path == "":
		SndBand.stop()
	else:
		SndBand.start(path)


func _paint_place() -> void:
	paint(limits.world_ramps(mine.world), int(limits.all.times[mine.world.time].high))


## Other colours for the place, at once: its pictures hold only numbers of tones. high: how high the light stands, as in place.gd.
func paint(ramps: Dictionary, high: int) -> void:
	var place := room.place
	var im := Image.create_empty(16, ramps.size(), false, Image.FORMAT_RGB8)
	var i := 0
	for name: String in place.data.ramps:
		var row := PackedColorArray(Array(ramps[name]).map(func(c: String) -> Color: return Color(c)))
		place.ramps[i] = row
		for x in 16:
			im.set_pixel(x, i, row[mini(x, row.size() - 1)])
		i += 1
	place.colours.update(im)
	var floor_y := room.map.area().size.y - GameData.PICTURE.y
	place.light.data.pivot[1] = floor_y * 0.12 + GameData.PICTURE.y - high
	place.light.swing = place.light.swing
	room.map.colours.merge({"wood": place.colour(8), "spike": place.colour(7)}, true)
	for map: ActMap in (room as GameRun).parts if _runs() else [room.map] as Array[ActMap]:
		for part in map.get_children():
			if part is Node2D:
				part.queue_redraw()


# --- the room ---------------------------------------------------------------------------------------------------------------------

func build() -> void:
	super()
	_guide = null
	_shot = null
	_alone = IDLE
	_was = {}
	_big = null
	_paint_place()
	for l: Dictionary in room.place.layers if not _bare() else []:          # what hangs, hangs only where its beam still is
		if l.has("hang"):
			l.node.things.assign(l.node.things.filter(_holds))
	room.hero.moved.connect(_moved)
	room.hero.was_hurt.connect(func(_n: int) -> void: _say({"e": "hurt", "hp": room.hero.hp}))
	if room is GameCastle:
		(room as GameCastle).found.connect(func(letter: String) -> void: _say({"e": "skill", "sign": letter, "left": (room as GameCastle).lies.size()}))
		(room as GameCastle).rested.connect(func() -> void: _say({"e": "seat"}))
	for f: GameFoe in room.foes if not _runs() else []:
		f.died.connect(func(_f: ActFoe) -> void: _say({"e": "foe", "left": room.foes_left()}))
	if room is GameRoof and (room as GameRoof).boss != null:
		var big := (room as GameRoof).boss
		big.phase_changed.connect(func(_i: int) -> void: _say({"e": "big", "how": "changes"}))
		big.died.connect(func(_f: ActFoe) -> void: _say({"e": "big", "how": "down"}))
		_big = big


func _holds(thing: Dictionary) -> bool:
	return room.map.kind(int(thing.x.x) / GameData.TILE, (int(thing.x.y) - 5) / GameData.TILE) in [ActMap.SOLID, ActMap.ONE_WAY]


## Another room, and not the same one with a few signs drawn in it.
func _much_new(old: Array, new: Array) -> bool:
	var others := 0
	for y in mini(old.size(), new.size()):
		if old[y] != new[y]:
			for x in mini(old[y].length(), new[y].length()):
				others += int(old[y][x] != new[y][x])
	return others > OTHER


## Everyone new, he himself where he was if there is still room for him: not in another room, and not before the spout of a kettle. Then he begins at the start.
func _again(elsewhere: bool = false) -> void:
	var at := room.hero.position
	var faces := room.hero.facing
	var was := mode
	get_tree().paused = false                        # out of the pause menu too: a paused room is never drawn
	if room is GameCastle and was != Mode.WON and not elsewhere:       # a wall more, or a dial: what he has found is still his, if it lies in this castle too
		var keeps := (room as GameCastle).keeps()
		keeps.skills = keeps.skills.filter(func(letter: String) -> bool: return GameData.ROOM.any(func(line: String) -> bool: return letter in line))
		GameCastle.again = keeps.merged({"room": GameData.ROOM}, true)
	build()
	if was == Mode.PLAY:
		_go_on()
		var crowded: bool = room is GameRoof and room.foes.any(func(f: ActFoe) -> bool: return absf(f.position.x - at.x) < GameData.TILE * 3.5 and absf(f.position.y - at.y) < GameData.TILE * 4.0)
		if not _bare() and not elsewhere and not crowded and not ActWorld.solid(Rect2i(Vector2i(at) - Vector2i(14, 72), Vector2i(28, 72))):
			room.hero.place(at)
			room.hero.facing = faces
			room.camera.follow(room.hero)
	else:
		mode = Mode.TITLE
	if drawing:
		_freeze()


## Into the game, from wherever it is. Has Remi the buttons, because he shows the way, it begins anew with those of the person.
func play() -> void:
	draw(false)
	if mode == Mode.PAUSE:
		_go_on()
	elif mode != Mode.PLAY or _guide != null:
		start()


## From the start of the room, whatever is going on.
func again() -> void:
	draw(false)
	start()


## Thumbs or keys: the game speaks of what was used last.
func touch(on: bool) -> void:
	thumbs = on
	GameData.WORDS = _words.merged(THUMBS, true) if on else _words
	_want = []


## The key signs over his head (kit/action/act_hint.gd) are for whoever has keys. For thumbs the page lights up its own button.
func _signs() -> void:
	var acts := []
	for sign_: Node in room.get_children():
		if sign_ is ActHint:
			sign_.modulate.a = 0.0 if thumbs else 1.0
			if sign_.visible and not sign_.is_queued_for_deletion():
				acts = sign_.actions
	if not thumbs or mode != Mode.PLAY or drawing:
		acts = []
	if acts != _want:
		_want = acts
		_say({"e": "want", "acts": acts})


func title() -> void:
	draw(false)
	if mode != Mode.TITLE:
		get_tree().paused = false
		build()
		mode = Mode.TITLE


func draw(on: bool) -> void:
	if on == drawing or (on and _bare()):
		return
	drawing = on
	if on:
		if mode != Mode.PLAY:
			start()
		shown = Vector2(room.camera.corner)
		_freeze()
	else:
		room.place._by_hand = false
		_go_on()
		room.camera.follow(room.hero)


func _freeze() -> void:
	get_tree().paused = true
	room.teaches = false
	if room.hero.st == "air" and room.hero._floor_below():      # new in this room: he has not come down yet, and in a world that stands still he never would
		room.hero.on_floor = true
		room.hero.go("stand")
	room.hero.show_picture()
	for f in room.foes + ([(room as GameRoof).boss] if room is GameRoof and is_instance_valid((room as GameRoof).boss) else []):
		f.show_picture()
	_show_at(shown)


func _show_at(at: Vector2) -> void:
	if not drawing:
		return
	shown = at.round().clamp(Vector2.ZERO, Vector2(room.map.area().size - GameData.PICTURE))
	room.camera._stand(shown)
	room.camera._show()
	room.place.at_camera(Rect2(shown, GameData.PICTURE))
	room.coins.queue_redraw()
	room.front.queue_redraw()


## Remi takes the buttons and goes the way that the page has found.
func show_way(way: Array) -> void:
	draw(false)
	mode = Mode.WON
	GameRing.level = 1                       # in a duel he shows how it goes, not how one beats a master
	start()
	GameRing.level = 0
	if _runs():
		_guide = RunBot.new(room)
		room.hero.control = (_guide as RunBot).think
		return
	if room is GameRing:
		_guide = DuelBot.new(room, 3)
		room.hero.control = (_guide as DuelBot).think
		return
	var guide := WayBot.new(room, way)
	guide.fights = false
	_guide = guide
	room.hero.control = guide.think
	for f in room.foes:                       # he only shows the way: whoever stands there sees nobody and hurts nobody
		f.data = f.data.merged({"sight": -1}, true)
	if room is GameRoof:
		(room as GameRoof).quiet = true
		_shot = ShootBot.new(room)
		room.hero.control = _shows


## With a gun he shows that too: from where the way leads him he points at whoever he can meet, and shoots. The big ones he shows with a big shot.
func _shows() -> int:
	var guide := _guide as WayBot
	var hero := room.hero as GameGunner
	_shot.steps += 1
	if hero == null or guide._playing or not hero.on_floor or not hero.st in ["stand", "crouch"] or not ActStep.running():
		return guide.think()
	var foe := _shot._foe_near(hero)
	if foe == null or foe is ActBoss or not ShootBot.WAYS.slice(0, 3).any(func(w: Vector2i) -> bool: return _shot._meets(hero, foe, Vector2i(w.x * (1 if foe.position.x >= hero.position.x else -1), w.y))):
		return guide.think()
	var bits := _shot._fight(hero, foe)
	var side := int(bits & ActInput.RIGHT != 0) - int(bits & ActInput.LEFT != 0)
	if not hero.ground_ahead(-hero.facing, int(hero.size.y * 0.5)) or side != 0 and not hero.ground_ahead(side, int(hero.size.y * 0.5)):
		return guide.think()          # each shot kicks him back, and aiming across walks him: at an edge he goes on instead, or he drops off his way
	if foe.hp > GameData.FOE.hp and hero.charge < int(hero.feel.gun.charge) + 6 and _shot.steps % 120 < 90:
		return bits | ActInput.ATTACK
	return bits


# --- what the game tells ----------------------------------------------------------------------------------------------------------

func _moved(what: String, how: Dictionary) -> void:
	if what in ["jump", "land", "dash", "swing", "hit"]:
		_say({"e": what, "weight": int(how.get("weight", 0))})


func _physics_process(delta: float) -> void:
	_alone = 0 if ActInput.read() != 0 or _guide != null else _alone + 1
	if studio and _alone >= IDLE and (room is GameRoof or room is GameCastle):      # somebody turns dials or reads: nobody shoots him down meanwhile
		for f: Variant in room.foes:
			if is_instance_valid(f):
				f.rest_left = maxi(f.rest_left, 40)
	if room is GameRing:
		(room as GameRing).waits = studio and _alone >= IDLE
	if mode == Mode.PLAY and room.hero.glad and (absf(room.hero.vel.x) > 0.3 or room.hero.vel.y < 0.0):
		room.hero.glad = false
	if _dials > 0:
		_tune_noises()
	if _roads > 0:
		_roads -= 1
		if _roads == 0 and _runs():
			_again()
	var stands: bool = mode == Mode.PLAY and room.hero.state().clip in ["idle", "on_guard", "cheer"] and not ActInput.ACTIONS.keys().any(func(act: String) -> bool: return Input.is_action_pressed(act))
	_still = _still + 1 if drawing or stands else 0
	_moves.slow = mode == Mode.PLAY and _still < STILL and _zip == ""
	if not drawing:
		super(delta)
	_signs()
	if is_instance_valid(_big) and _big.awake():
		_big = null
		_say({"e": "big", "how": "wakes"})
	_since += 1
	if _zip != "" and _moves.left() == 0:              # his own moves have to be painted first
		_project()
	var now := {"mode": Mode.find_key(mode).to_lower() if not drawing else "draw", "coins": room.coins.has()}
	if Engine.get_physics_frames() % EVERY == 0:
		var c := room.camera.corner
		now.merge({"x": int(room.hero.position.x), "y": int(room.hero.position.y), "cx": c.x, "cy": c.y, "face": room.hero.facing})
		if _runs():
			now.merge({"metres": (room as GameRun).far, "best": GameRun.best})
	if room is GameRing:
		now.rounds = Array((room as GameRing).sim.wins)
	var news := {}
	for key: String in now:
		if _was.get(key) != now[key]:
			news[key] = now[key]
			_was[key] = now[key]
	if not news.is_empty():
		if news.has("mode"):
			_since = 0
			news["time"] = snappedf(clock / 60.0, 0.1)
			news["all"] = room.coins.all
			if _runs():
				news.merge({"metres": (room as GameRun).far, "best": GameRun.best}, true)
		_say(news.merged({"e": "now"}))
