extends SceneTree
## The film of the first page: five short scenes of real play, recorded by the engine's movie maker with its sound. Run in a laid-out project with a screen:
##   godot --write-movie film.avi --fixed-fps 30 --resolution 1280x720 -s res://game/tools/play/film.gd
## It prints "CUT <name> <first frame> <last frame>" for each scene; film.py cuts them out, puts the name over them and packs the page's film.

var game: MapGame
var bits: int = 0
var _bots: Array = []                  # kept, or their buttons go with them


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	root.size = Vector2i(1280, 720)
	MapKeys.file = "user://film_keys.cfg"
	MapSettings.file = "user://film_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	MapSettings.now["graphics"] = 4
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://film_"
	PntSkin.thrifty = false
	ActStep.sparing = false
	for i in 3:
		await process_frame
	game.screens.start("new", 1)
	for i in 6:
		await process_frame
	_hush()
	await _night_road()
	await _combo()
	await _dodge()
	await _repel()
	await _bodyguard()
	quit()


func _hush() -> void:
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.whisper.visible = false
	game.screens.toasts.visible = false
	if game.hud != null:
		game.hud.shows = 0.0
		game.hud._seen = 0.0
	game.screens.hud.visible = false                  # no words for buttons over a film
	for n: Node in game.view.world.get_children():
		if n is MapMarks:
			(n as MapMarks).visible = false


func _into(room: String, x: float) -> void:
	var done: Array = []
	for b: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://game/data/beats.json")).get(room, []):
		done.append("beat.%s.%s" % [room, b.id])
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote", "lamp_lit", "told", "compass", "home", "to_tower"] + done)
	game.tale.enter(room, "L")
	MapSaves.forget_place(game.tale)
	game.build()
	for i in 3:
		await process_frame
		_hush()
	var r := game.stage.remi
	r.place(game.stage.stands(x))
	r.hurt.safe = 999999
	r.control = func() -> int: return bits
	bits = 0
	for i in 8:
		await process_frame
		_hush()


## So many steps of the game; each: what happens in it.
func _play(steps: int, each: Callable = Callable()) -> void:
	for i in steps:
		if each.is_valid():
			each.call(i)
		await physics_frame
		_hush()
	bits = 0


func _cut(name_: String, from: int) -> void:
	print("CUT %s %d %d" % [name_, from, Engine.get_process_frames()])


func _night_road() -> void:
	await _into("jetties", 4560.0)
	game.tune("title")
	var r := game.stage.remi
	var m := game.stage.skin.moves as PntFrogMoves
	var from := Engine.get_process_frames()
	await _play(200, func(i: int) -> void:
		r.strolls = i < 80
		m.struts = i < 80
		m.wheels += 2.0 / 42.0
		bits = ActInput.RIGHT if i < 80 else 0
		if i == 86 or i == 140:
			game.stage.skin.play("staff")
			r.facing = 1)
	_cut("night", from)


func _foes(names: Array, at: Array) -> Array:
	var out: Array = []
	for k in names.size():
		var f := MapFoe.put(game.stage.scene, names[k], game.stage.stands(at[k]))
		f.go("move")
		f.rest_left = 50 + k * 35
		out.append(f)
	return out


func _nearest(list: Array) -> CmbFoe:
	var r := game.stage.remi
	var best: CmbFoe = null
	for f: Variant in list:
		if is_instance_valid(f) and f.st != "dead" and (best == null or absf(f.position.x - r.position.x) < absf(best.position.x - r.position.x)):
			best = f
	return best


func _combo() -> void:
	await _into("field", 2200.0)
	game.tune("fight")
	var list := _foes(["nibbler", "nibbler_small", "nibbler_long", "nibbler", "cinder"], [2440.0, 2660.0, 2800.0, 1880.0, 3000.0])
	var from := Engine.get_process_frames()
	await _play(380, func(i: int) -> void:
		var r := game.stage.remi
		var f := _nearest(list)
		if f == null:
			return
		var way := signf(f.position.x - r.position.x)
		var far := absf(f.position.x - r.position.x)
		bits = 0
		if far > 200.0:
			bits = ActInput.RIGHT if way > 0 else ActInput.LEFT
		elif i % 11 < 3:
			bits = ActInput.ATTACK | (ActInput.RIGHT if way > 0 else ActInput.LEFT)
		if (i >= 150 and i < 166) or (i >= 300 and i < 314):
			bits |= ActInput.JUMP
		if i >= 215 and i < 218:
			bits = ActInput.DOWN | ActInput.ATTACK)
	_cut("combo", from)


func _dodge() -> void:
	await _into("willow_bank", 2400.0)
	var list := _foes(["nibbler_long"], [2900.0])
	var f: CmbFoe = list[0]
	f.rest_left = 10
	var from := Engine.get_process_frames()
	var rolled := [0]
	await _play(230, func(i: int) -> void:
		var r := game.stage.remi
		bits = 0
		if is_instance_valid(f) and f.st == "attack" and rolled[0] == 0:
			rolled[0] = i
		if rolled[0] > 0 and i >= rolled[0] and i < rolled[0] + 4:
			bits = ActInput.DASH
		if rolled[0] > 0 and i >= rolled[0] + 40 and i < rolled[0] + 60 and is_instance_valid(f):
			bits = (ActInput.RIGHT if f.position.x > r.position.x else ActInput.LEFT) if absf(f.position.x - r.position.x) > 200.0 else ActInput.ATTACK if i % 10 < 3 else 0)
	_cut("dodge", from)


func _duel(who: String, at: float, balance: float) -> DuelPartner:
	var p := DuelPartner.make(game.stage.scene, who, MapFoe.at_home("art/" + who), game.stage.stands(at))
	p.foe.duel.balance.most = balance
	p.foe.duel.stop = false
	p.foe.rest_left = 24
	var bot := CmbDuelBot.new(game.stage.scene, p.foe, "duel", 5)
	bot.slips = 0.0
	_bots.append(bot)
	game.stage.remi.control = bot.bits
	return p


func _repel() -> void:
	await _into("stag_clearing", 2500.0)
	game.tune("fight")
	var p := _duel("huntsman", 2880.0, 55.0)
	var from := Engine.get_process_frames()
	await _play(520)
	_cut("repel", from)
	if is_instance_valid(p.foe):
		p.foe.queue_free()


func _bodyguard() -> void:
	await _into("tower_roof", 2300.0)
	game.tune("fight")
	_duel("rusthull", 2700.0, 70.0)
	var from := Engine.get_process_frames()
	await _play(360)
	_cut("guard", from)
