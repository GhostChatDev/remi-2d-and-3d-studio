extends SceneTree
## Shows a place with people in it: pictures at some spots, a walk from one end to the other, or a fight. It needs a screen (or xvfb-run).
##   godot --rendering-driver opengl3 --fixed-fps 60 -s res://kit/world/tools/walk.gd -- place=meadow at=600,2700,4900 out=/tmp/shots
##   ... place=meadow walk out=<folder>        the hero runs through; with --write-movie walk.avi before the -s it becomes a film
##   ... place=meadow fight=20                 so many seconds of a fight (needs kit combo)
## More: hour=20 weather=rain wind=0.8 calm smaller=2 contrast (do figures stand out?) nobody (no figures) day=24 (a whole day in so many seconds) seconds=20 name=dusk
## place= takes a name in kit/world/places or a whole res:// folder.

const COMBO: String = "res://kit/combo/cmb_scene.gd"
const PAINT: String = "res://kit/paint/pnt_skin.gd"
const CAST: String = "res://kit/paint/cast/"
const FOES: Dictionary = {"nibbler": "grunt", "lancer": "slinger", "hulk": "plated", "flitter": "flitter"}      # painted figure -> kind of foe

var opt: Dictionary = {"place": "meadow", "out": "user://world", "seconds": "24", "name": ""}
var view: ActPixelView
var place: WldPlace
var fight: RefCounted = null
var hero: ActBody
var bits: int = 0
var foes: Array = []                   # may be freed at any time: a foe can fall into a hole
var stood: Array[float] = []           # x of each, while it was there


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1) if "=" in a else "1"
	_go.call_deferred()


func _go() -> void:
	ActInput.setup()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1920, 1080)
	view = ActPixelView.new(Vector2i(1920, 1080))
	root.add_child(view)
	await process_frame
	var folder: String = opt.place if opt.place.is_absolute_path() else "res://kit/world/places/" + opt.place
	var options := {}
	for word: String in ["hour", "wind"]:
		if opt.has(word):
			options[word] = float(opt[word])
	if opt.has("weather"):
		options.weather = opt.weather
	options.calm = opt.has("calm")
	options.smaller = int(opt.get("smaller", "1"))
	var t := Time.get_ticks_msec()
	place = WldPlace.open(view.world, folder, options)
	print("WORLD: %s ready in %d ms, %.1f MB of pictures" % [opt.place, Time.get_ticks_msec() - t, place.book.bytes / 1048576.0])
	for sentence in place.told:
		print("WORLD: " + sentence)
	if opt.has("day"):
		place.pass_time(float(opt.day))
	_people()
	DirAccess.make_dir_recursive_absolute(opt.out)
	if opt.has("fight"):
		await _fight(float(opt.fight))
	elif opt.has("walk"):
		await _walk(float(opt.seconds))
	elif opt.has("day"):
		await _stay(float(opt.day))
	else:
		await _shots()
	quit()


## One spot for a while, for a film of the day.
func _stay(seconds: float) -> void:
	var x := float(String(opt.get("at", "2700")).get_slice(",", 0))
	hero.place(Vector2(x, place.ground.stands(x, -100000)))
	ActWorld.camera.follow(hero)
	for i in int(seconds * 60):
		await physics_frame


func _people() -> void:
	if ResourceLoader.exists(COMBO):
		fight = load(COMBO).call("make", view.world, place.ground, {})
		hero = fight.hero
		hero.control = func() -> int: return bits
	else:
		var h := ActHero.new()
		view.world.add_child(h)
		h.place(place.ground.spawn("P"))
		hero = h
		var cam := ActCamera.new()
		view.world.add_child(cam)
		cam.follow(h)
	if opt.has("nobody"):
		hero.visible = false
		for word: String in ["mote", "show", "counter"]:
			if fight != null and fight.get(word) is CanvasItem:
				fight.get(word).visible = false
	else:
		_dress(hero, "kesra")
		if fight != null and fight.mote != null:
			_dress(fight.mote, "mote")


func _dress(who: Node2D, name_: String) -> void:
	if ResourceLoader.exists(PAINT) and DirAccess.dir_exists_absolute(CAST + name_):
		load(PAINT).call("wear", who, CAST + name_)


func _foe(which: String, x: float) -> void:
	if fight == null or opt.has("nobody"):
		return
	var f: Node2D = fight.foe(FOES[which], Vector2(x, place.ground.stands(x, -WldGround.NOTHING)))
	foes.append(f)
	stood.append(x)
	_dress(f, which)


func _shots() -> void:
	var n := 0
	for part in String(opt.get("at", "600,2700,4900")).split(","):
		n += 1
		var x := float(part)
		hero.place(Vector2(x, place.ground.stands(x, float(opt.get("from", -100000)))))
		hero.facing = 1
		for f in foes:
			if is_instance_valid(f):
				f.queue_free()
		foes.clear()
		stood.clear()
		_foe("nibbler", x + 420)
		_foe("lancer", x + 640)
		ActWorld.camera.follow(hero)
		RenderingServer.render_loop_enabled = false           # nobody looks while they settle
		for i in 70:
			await physics_frame
		RenderingServer.render_loop_enabled = true
		await physics_frame
		await physics_frame
		await RenderingServer.frame_post_draw
		_save("%s_%s%d" % [opt.place.get_file(), opt.name + "_" if opt.name != "" else "", n])
		if opt.has("contrast"):
			await _contrast(hero, "x %d, the hero" % int(x), x)
			for i in foes.size():
				await _contrast(foes[i], "x %d, a foe" % int(x), stood[i])


## How much a figure stands out from what is behind it: brightness of its px against a ring around it; and is it hidden by what stands before the play? The words are for people.
func _contrast(who: Variant, name_: String, x: float) -> void:
	if opt.has("nobody"):
		return
	var fell := WldSee.gone(who, place.ground, x)
	if fell != "":
		print("WORLD: %s: %s" % [name_, fell])
		return
	paused = true
	var with := await _look()
	who.visible = false
	var bare := await _look()
	for n in _before():
		n.visible = false
	var free_bare := await _look()
	who.visible = true
	var free := await _look()
	for n in _before():
		n.visible = true
	paused = false
	var box := Rect2i(Vector2i(who.position - place.corner) - Vector2i(170, 270), Vector2i(340, 290))
	var part := WldSee.seen(with, bare, free, free_bare, box)
	if part < WldSee.HIDDEN:
		var by := ""
		for f in place.fronts:
			if f.box.grow(60).has_point(who.position - Vector2(0, 40)):
				by = "hidden by %s at %d, move it or put it back" % [f.id, f.x]
		print("WORLD: %s: %s: only %d %% is seen" % [name_, by if by != "" else "hidden by the layer before the eye", int(part * 100)])
		return
	print("WORLD: %s: %s, %d %% is seen" % [name_, WldSee.stands_out(with, bare, box).words, int(part * 100)])


func _look() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return view.small.get_texture().get_image()


## What stands before the play: the front things and the layer before the eye.
func _before() -> Array:
	var out: Array = place.fronts.map(func(f: Dictionary) -> CanvasItem: return f.node)
	for s: Array in place.sheets:
		if s[2] > 1.0:
			out.append(s[0])
	return out


func _save(name_: String) -> void:
	var img := view.small.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var file := String(opt.out).path_join(name_ + ".png")
	img.save_png(file)
	print("WORLD: " + file)


func _walk(seconds: float) -> void:
	var stuck := 0
	for i in int(seconds * 60):
		bits = ActInput.RIGHT
		var x := hero.position.x
		var ahead := place.ground.top(x + hero.size.x + 40)
		if ahead == WldGround.NOTHING or hero.position.y - ahead > 70 or stuck > 3:
			bits |= ActInput.JUMP
		if i % 260 > 200 and i % 20 < 3 and hero.on_floor:
			bits |= ActInput.ATTACK
		await physics_frame
		stuck = stuck + 1 if absf(hero.position.x - x) < 0.5 else 0
		if hero.position.x > place.level.wide - 160:
			break


func _fight(seconds: float) -> void:
	var x := hero.position.x
	if opt.has("at"):
		x = float(opt.at)
		hero.place(Vector2(x, place.ground.stands(x, -100000)))
		ActWorld.camera.follow(hero)
	for i in FOES.size():
		_foe(FOES.keys()[i], x + 480 + i * 190)
	fight.play("mixed")
	for i in int(seconds * 60):
		await physics_frame
		foes = foes.filter(func(f: Variant) -> bool: return is_instance_valid(f))
		if i % 60 == 0 and foes.size() < 2:
			for k in 3:
				_foe(FOES.keys()[k], hero.position.x + (760 if k % 2 == 0 else -760))
		if opt.has("shots") and i % int(opt.shots) == int(opt.shots) - 1:
			await RenderingServer.frame_post_draw
			_save("%s_fight_%d" % [opt.place.get_file(), i])
