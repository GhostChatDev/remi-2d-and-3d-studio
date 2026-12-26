class_name MapGame
extends Node
## Remi and the Drowned Map: from the title to the first lamp that burns again. This joins the tale (data/tale) and the beats (data/beats.json) to the painted rooms.
##   ./make.sh dev <folder>, then open that project                 the title is main.tscn
## What is where: MapStage a room to look at and to fight in, MapPlay what happens there, MapMoments the quiet scenes, MapFolk the people, MapScreens title and settings, MapHud, MapWhisper.

const DATA: String = "res://game/data/tale"
const LIES: int = 120                    # steps from the last blow to the door he wakes at
const STROLLS: Vector2 = Vector2(0.68, 0.80)      # a stick pushed less than this: he strolls, until it is pushed more than that
const KEEPS: int = 600                   # steps between two saves on the way
const SCARF: float = 1.35                # so much farther the roll goes with the scarf of reeds
const LEARNS: Dictionary = {"pencil_wheel": "willow_bank", "whirligig": "ditch"}           # a move, and the room that teaches it
const LAMP: float = 4180.0               # x of the lamp at the ferry post
const PASTIME: Array[String] = ["doodle", "doodle", "sit", "doodle", "laugh"]
const TITLE: Dictionary = {"room": "landing", "hour": 20.0, "x": 1010.0}

var tale: TalGame
var screens: MapScreens
var view: ActPixelView
var scaler: ActScaler
var _speed: Label = null
var _set: Array = []                      # what the player has chosen for the picture
var stage: MapStage
var room: MapRoom
var folk: MapFolk
var play: MapPlay
var moments: MapMoments
var whisper: MapWhisper
var layer: MapLayer
var hud: MapHud
var things: MapThings
var quick: bool = false                  # tests: no fading
var _down: int = 0
var _held: int = 0
var _armed: Dictionary = {}
var _keeps: int = 0


func _ready() -> void:
	MapKeys.read()
	MapPads.begin()
	MapPads.one.gone.connect(_pad_gone)
	MapSettings.read()
	MapSounds.ready_all()
	TchPad.begin.call_deferred(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/touch.json")))       # deferred: as the main scene the window takes no more children yet
	(func() -> void:                             # the title opens before the thumb buttons are there: they stay off it
		if screens != null and screens.top != null:
			TchPad.use("tale")).call_deferred()
	get_tree().auto_accept_quit = false
	view = ActPixelView.new(Vector2i(1920, 1080))
	add_child(view)
	scaler = ActScaler.on(view)
	Engine.max_physics_steps_per_frame = 3       # after a hitch the game goes on, it does not run after the lost time
	WldPlace.still_sky = ActScaler.is_phone()       # a phone paints the sky a few times a second, not sixty times
	PntSkin.thrifty = DisplayServer.get_name() != "headless"
	ActStep.sparing = PntSkin.thrifty
	scaler.changed.connect(_drawn)
	_picture()
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	MapThumbs.margins(view)
	tale = TalGame.new(TalBook.open(DATA))
	add_child(tale)
	for sentence in tale.book.told + tale.book.wrong_names:
		push_warning("The tale: " + sentence)
	screens = MapScreens.of(tale, is_fighting)
	(screens as MapScreens).skill_of = func() -> RemiSkill: return stage.remi.skill if stage != null and is_instance_valid(stage.remi) else null
	add_child(screens)
	screens.hud.shows = {"health": false, "level": false, "coins": false, "food": false, "job": false}
	screens.chosen.connect(_chosen)
	screens.opened.connect(func(is_open_: bool) -> void:
		if not is_open_:
			_arm())
	tale.asks.connect(_asked)
	tale.told.connect(_told)
	tale.healed.connect(func(n: int) -> void:
		if stage != null:
			stage.remi.heal(n))
	layer = MapLayer.over(screens, tale)
	layer.quick = quick
	add_child(layer)
	hud = layer.hud
	whisper = layer.whisper
	layer.arrow.guide = func() -> Dictionary: return play.guide.arrow() if play != null and not is_quiet() else {}
	title()
	MapThumbs.dress.call_deferred(screens)


## The picture as the player wants it.
func _picture() -> void:
	var now := [MapSettings.now.graphics, MapSettings.now.fps]
	if now == _set:
		return
	_set = now
	scaler.paces(MapSettings.PACES[now[1]])
	if OS.has_feature("web"):                     # a phone's page draws with 720 dots on its short side unless the player wants more
		JavaScriptBridge.eval("window.__sharp && window.__sharp(%d)" % MapSettings.DOTS[clampi(now[0], 0, MapSettings.DOTS.size() - 1)])
	scaler.choose(MapSettings.PICTURES[now[0]])
	_drawn(scaler.level)


## The speed in a corner, for whoever tries what suits his phone.
func _says_speed() -> void:
	if MapSettings.is_on("speed") != (_speed != null):
		if _speed != null:
			_speed.queue_free()
			_speed = null
			return
		_speed = Label.new()
		_speed.position = Vector2(14, 1040)
		_speed.add_theme_font_size_override("font_size", 24)
		_speed.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
		_speed.add_theme_constant_override("outline_size", 8)
		_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_speed)
	if _speed != null and Engine.get_process_frames() % 20 == 0:
		_speed.text = "%d fps   picture %d %%   reckoning %.1f ms" % [roundi(scaler.fps), roundi(view.part * 100.0), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]


## The smallest pictures: figures are painted smaller too, and who only stands about is drawn every second step.
func _drawn(level: int) -> void:
	PntSkin.weak(level >= 2)


## The batteries are empty or it is out of reach: the game waits.
func _pad_gone() -> void:
	if screens != null and screens.top == null and screens.may_open and tale.now.room != "":
		screens.open("settings")


func _exit_tree() -> void:
	if MapPads.one.gone.is_connected(_pad_gone):
		MapPads.one.gone.disconnect(_pad_gone)
	get_tree().paused = false
	TchPad.finish()
	ActStep.reset()
	CmbGuard.way = "duel"


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		keep()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		keep()


# --- title and saved games -------------------------------------------------------------------------------------------------------------------------

func title() -> void:
	tale.now = TalGame.empty()
	whisper.hush()
	_empty()
	stage = MapStage.make(view.world, TITLE.room, {"hour": TITLE.hour, "calm": ActJuice.calm, "list": MapStage.list(), "bare": true})
	_title_part = "sit"
	_title_t = 0
	_title_bits = 0
	stage.remi.control = func() -> int: return _title_bits
	stage.remi.place(stage.stands(TITLE.x))
	stage.scene.mote.visible = false
	ActWorld.camera.follow(stage.remi)
	ActWorld.camera.target = null
	ActWorld.camera._stand(Vector2(TITLE.x - 520.0, stage.remi.position.y - 760.0))
	tune("title")
	screens.open("title")
	layer.opens()


func _chosen(what: String, _slot: int) -> void:
	match what:
		"new", "load": layer.behind(build)
		"quit": get_tree().quit()
		"leave":
			if tale.now.room != "":
				keep()
				screens.close()
				layer.behind(title)


func _asked(what: String, id: String) -> void:
	if what == "tell" and play != null:
		match id:
			"lamp", "dark", "row_away", "mote_joins": pass            # the beats see it by its flag
			"posted":
				tale.bag.take("old_letter", 1)
				MapSounds.play("post")
			"home": goes.call_deferred("landing", "S")
			"sail": goes.call_deferred("wood_path", "L")


## Words that pop up are ours, few, and never over a fight.
func _told(what: String, how: Dictionary) -> void:
	match what:
		"level":
			if "mote" in tale.now.flags:
				whisper.says("mote", "glad", tale.book.t("map_ui.tree_new"))
		"quest_done", "pattern", "craft": MapSounds.play("done")
		"item": MapSounds.play("get")
		"eat":
			var does := SkillBook.gear(how.id)
			if stage != null and not does.is_empty():
				stage.remi.skill.gain(float(does.get("mana", 0)))
				stage.remi.hot = maxi(stage.remi.hot, int(does.get("hot", 0)))
		"quest_step":                                  # the slip at the top says what is to be done now
			if how.id in MapHud.JOBS:
				screens.toasts.list = screens.toasts.list.filter(func(l: Dictionary) -> bool: return l.what != "quest_step" or l.words != tale.book.t("toast.quest_step", how))
				screens.toasts._fill()
	if what == "craft" and how.get("what", "") != "":
		whisper.says("remi", "glad", tale.book.t("map_ui.scarf"))


## Everything that a saved game needs. Not while he falls or lies there.
func keep() -> bool:
	if stage == null or tale.now.room == "" or _down > 0 or stage.remi.st == "dead":
		return false
	_keeps = 0
	if not screens.before.is_empty():                  # somebody speaks: saved is how it was before that talk
		var live := tale.now
		tale.now = screens.before.duplicate(true)
		var kept := _writes()
		tale.now = live
		return kept
	return _writes()


func _writes() -> bool:
	var at: Vector2 = play.safe if play != null and play.safe != Vector2.INF else stage.remi.position
	return MapSaves.keep(tale, at, stage.remi.facing, maxf(stage.place.hour, play.hour if play != null else 0.0))


# --- a room ----------------------------------------------------------------------------------------------------------------------------------------

func _empty() -> void:
	for n: Node in [moments, play]:
		if is_instance_valid(n):
			n.free()
	if is_instance_valid(nerin):
		tale.now["nerin_meter"] = snappedf(nerin.meter, 0.1)
	nerin = null
	form = null
	SkillBook.who = "remi"
	moments = null
	play = null
	if stage != null:
		stage.clear()
		stage = null
	room = null
	folk = null
	things = null
	_down = 0
	for c in view.world.get_children():
		c.free()
	PntFigure.forget()                                # the paint of people who are not in the next room


func goes(to: String, letter: String) -> void:
	if layer.is_closing():
		return
	MapSounds.play("away")
	layer.behind(func() -> void:
		if stage.row.get("quiet", false):               # nobody goes into the dark with a wound from a bath
			tale.now.health = tale.most_health()
		var hour_ := maxf(stage.place.hour, play.hour)
		tale.enter(to, letter)
		MapSaves.forget_place(tale)
		var row: Dictionary = MapStage.book()[to]
		tale.now["hour"] = float(row.hour) if row.get("sets_hour", false) and letter == "L" else snappedf(hour_, 0.001)          # a new day
		build()
		keep())


## A fight he has won, once more: he stands in the middle of it, and afterwards he is taken back to where he was.
func fights_again(room_: String, flag: String) -> void:
	if layer.is_closing():
		return
	layer.behind(func() -> void:
		if not tale.now.has("again"):
			tale.now["again"] = {"room": tale.now.room, "x": stage.remi.position.x, "hour": tale.now.get("hour", stage.place.hour)}
		else:                                          # straight from one to the next: the one before counts as won
			tale.set_flag(tale.now.again.flag, true)
		tale.now.again["flag"] = flag
		tale.now.flags.erase(flag)
		tale.now["met"] = flag
		tale.now.health = tale.most_health()
		MapSaves.forget_place(tale)
		tale.now["hour"] = float(MapStage.book()[room_].hour)
		tale.enter(room_, "L")
		build()
		keep())


## Back from there.
func returns() -> void:
	if not tale.now.has("again") or layer.is_closing():
		return
	layer.behind(func() -> void:
		var from: Dictionary = tale.now.again
		tale.set_flag(from.flag, true)
		tale.now.erase("again")
		tale.now.erase("met")
		tale.now.health = tale.most_health()
		tale.now["hour"] = float(from.hour)
		tale.enter(from.room, "L")
		tale.now["x"] = float(from.x)
		tale.now["facing"] = 1
		build()
		keep())


func is_dark() -> bool:
	return "dark" in tale.now.flags and not MapStage.book().get(tale.now.room, {}).get("lit", false)


## The room he is in now, everything as it was left.
## No day passes in this story, so what Henna cooks is there again whenever he comes into a room.
func _cooks() -> void:
	for shop: String in tale.now.stock:
		var sells: Dictionary = tale.book.shops[shop].sells
		for item: String in sells:
			if tale.book.items[item].kind == "food":
				tale.now.stock[shop][item] = maxi(int(tale.now.stock[shop].get(item, 0)), int(sells[item]))


func build() -> void:
	_cooks()
	if scaler != null:
		scaler.settles()                        # a room that loads stutters; that says nothing about the phone
	_empty()
	MapHard.begins(tale)
	var n := tale.now
	var row: Dictionary = MapStage.book()[n.room]
	CmbGuard.way = _way()                                                  # more time to repel, and blows that hurt less
	SkillBook.book()
	tale.more = {"health": SkillBook.health(tale)}
	stage = MapStage.make(view.world, n.room, {"hour": MapSaves.hour(tale, row.hour), "lamps": bool(row.get("lamps", true)) and not is_dark(), "calm": ActJuice.calm, "list": _list(), "seed": 7 + int(n.day)})
	var remi := stage.remi
	remi.control = _buttons
	remi.died.connect(_died)
	hears(remi)
	stage.scene.mote.quiet.assign(CmbMote.SAYS.keys())
	things = MapThings.on(stage.place)
	room = MapRoom.of(tale, screens, stage.place.ground, MapStage.TALL)
	room.painter = _paints
	room.hero = func() -> Vector2: return stage.remi.position
	room.may = func() -> bool: return stage.remi.on_floor and stage.remi.st in ["stand", "crouch"] and not is_quiet() and not _is_due()
	room.fights_now = is_fighting
	view.world.add_child(room)
	folk = MapFolk.of(self)
	view.world.add_child(folk)
	view.world.add_child(MapMarks.over(self))
	var p := MapSaves.place(tale)
	remi.place(stage.stands(p.x) if not p.is_empty() else stage.place.ground.spawn(n.letter))
	remi.facing = int(p.get("facing", -1 if n.letter == "R" else 1))
	var beat := MapBeats.of(n.room, tale)
	var again: bool = beat.now().has("lock") and n.get("met", "") == beat.flag(beat.now().id) and not MapWaves.is_inside(beat.now(), remi.position.x)
	if again:                                           # he was in this fight before: he stands inside it, not at the door
		remi.place(stage.stands(MapWaves.wakes_at(beat.now())))
	ActWorld.camera.follow(remi)
	_learned()
	stage.remi.dodged.connect(_dodged)
	stage.remi.repelled.connect(func(_h: Dictionary, _c: int, _a: Vector2) -> void: MapDeeds.counts(tale, "repels"))
	stage.remi.skill.mana = _mana if _mana >= 0.0 else stage.remi.skill.most * float(SkillBook.book().mana.starts)
	_mote()
	_health()
	play = MapPlay.of(self)
	add_child(play)
	if p.is_empty() and not again:
		play.way.comes_in(n.letter)
	MapIce.of(self)
	_nerin()
	moments = MapMoments.of(self)
	moments.over.connect(func(which: String) -> void: play.beats.tell("moment", which))
	add_child(moments)
	stage.place.lamp_changed.connect(func(at: Vector2, on: bool) -> void:
		if not on and moments != null:
			moments.lamp_went(at))
	if "lamp_lit" in n.flags and n.room == "ditch":
		stage.place.lamps_near(lamp_at(), 700.0, true, 0.0)
		MapFlies.rise(stage, lamp_at(), true)
	tune(row.music if not is_dark() or n.room != "landing" else "none")
	layer.opens()


## The same numbers in every room, with what he wears in them.
func _list() -> CmbList:
	_armed = tale.fight()
	_worn = tale.now.wears.hash()
	var list := MapStage.list(_armed, "data/hero.json" if form == null or not form.leads else NerinForm.LIST)
	SkillBook.arms(list, SkillBook.sums(tale))
	return list


## After a screen was shut: other things he wears, other points.
func _arm() -> void:
	CmbGuard.way = _way()
	_slots()
	if stage == null or tale.now.room == "" or stage.remi.st == "dead":
		return
	if tale.fight() != _armed or tale.now.skills.size() != _skilled or tale.now.wears.hash() != _worn:
		var hp := stage.remi.hp
		stage.remi.takes(_list(), MapStage.TALL)
		stage.scene.sparks.learn(stage.remi.list, MapStage.TALL)
		stage.remi.hp = hp
		_learned()
	_health()


func _way() -> String:
	if MapSettings.is_on("easy"):
		return "story"
	return "journey" if MapHard.of(tale) == 1 else "duel"


## Both stories are won: on the third difficulty that opens the fourth, on the fourth the fifth.
var _won_said: bool = false
func _opens_harder() -> void:
	if not "beat.tower_roof.duel" in tale.now.flags:
		_won_said = false
	elif not _won_said:
		_won_said = true
		if MapHard.finished(tale):
			screens.toasts.say(tale.book.t("map_ui.hard_opened", {"what": tale.book.t("map_ui.hard_%d" % MapHard.opened())}))


var _opened: Dictionary = {}                 # chests that were already open when he came
var _opened_in: String = ""
func _chests() -> void:
	if _opened_in != tale.now.room:
		_opened_in = tale.now.room
		_opened = tale.now.opened.duplicate()
		return
	for id: String in tale.now.opened:
		if _opened.has(id):
			continue
		_opened[id] = tale.now.opened[id]
		for t: TalThing in room.things:
			if t.kind == "chest" and t.id == id:
				var coins := 0
				for order: String in t.row.get("does", []):
					coins += int(order.get_slice(" ", 1)) if order.begins_with("coins ") else 0
				MapLoot.burst(stage.scene.world, t.position - Vector2(0, 80), {"coins": coins, "items": t.row.get("items", {})}, tale, t.position.y)


func _health() -> void:
	stage.remi.feel.max_hp = tale.most_health()
	stage.remi.hp = clampi(tale.now.health, 1, stage.remi.feel.max_hp)


## What he has not learned yet he can't do yet; and the scarf of reeds. After each new list, for that one makes his feel anew.
func _learned() -> void:
	_skilled = tale.now.skills.size()
	var sum := SkillBook.sums(tale)
	tale.more = {"health": SkillBook.health(tale)}
	SkillBook.strengthens(stage.remi.feel, sum)
	stage.remi.gifted(sum)
	_slots()
	if tale.now.wears.values().has("reed_scarf"):
		stage.remi.feel.dash_speed *= SCARF
	for move: String in LEARNS:
		if not tale.now.seen.has(LEARNS[move]):
			stage.remi.feel.lock(move)
	if form != null and form.leads:                   # these need a pencil, or a tongue
		for move: String in ["pencil_wheel", "whirligig", "tongue"]:
			stage.remi.feel.lock(move)


var _skilled: int = 0
var _heron: MapHeron = null
var _worn: int = 0
var form: NerinForm = null                 # which of the two is played
var nerin: NerinMate = null                # she is with him
var _mana: float = -1.0                    # from room to room


## What lies on his three buttons: as chosen on Rose's page, else in the order he learned it.
func _slots() -> void:
	if stage == null:
		return
	var all: Array = tale.now.skills.filter(func(id: String) -> bool: return SkillBook.row(id).get("kind", "self") != "self")
	var lie: Array = tale.now.get(SkillBook.slots(), ["", "", ""]).map(func(id: String) -> String: return id if id in all else "")
	for id: String in all:
		if not id in lie and lie.has(""):
			lie[lie.find("")] = id
	tale.now[SkillBook.slots()] = lie
	stage.remi.skill.slots.assign(lie)


## The first one is a present, as soon as Rose flies beside him.
func _gift() -> void:
	if stage == null or not "mote" in tale.now.flags or SkillBook.who != "remi" or SkillBook.has(tale, SkillBook.book().gift) or is_quiet() or is_fighting():
		return
	tale.learn(SkillBook.book().gift)
	_slots()
	_learned_late()
	whisper.says("mote", "glad", tale.book.t("map_ui.tree_gift", {"key": screens.button_name("skill_1")}))


## She comes along from the moment she said yes, and in every room after that.
func _nerin() -> void:
	if nerin != null or stage == null or not "nerin" in tale.now.flags or tale.now.room == "":
		return
	var stood: Vector2 = folk.who["nerin"].position if folk != null and folk.who.has("nerin") else Vector2.INF
	nerin = NerinMate.of(self)
	if stood != Vector2.INF:                             # from where she sat, not from beside him
		nerin.position = stood
		whisper.says("mote", "glad", tale.book.t("map_ui.nerin_joins", {"key": "%s + %s" % [screens.button_name("act_special"), screens.button_name("act_dash")]}))
	stage.remi.skill.mate = nerin
	form = NerinForm.of(self)


func _dodged(_kind: String, _from: CmbFoe) -> void:
	MapDeeds.counts(tale, "dodges")
	if stage.signs != null and stage.signs.numbers != null:
		stage.signs.numbers.say(tale.book.t("map_ui.dodged"), stage.remi.middle() - Vector2(0, 150), 2, Vector2.ZERO, "gift")


func _learned_late() -> void:
	_skilled = tale.now.skills.size()


## Before she comes along she sits in the broken lamp, or is not there at all.
func _mote() -> void:
	var mote := stage.scene.mote
	if "mote" in tale.now.flags:
		return
	mote.process_mode = Node.PROCESS_MODE_DISABLED
	mote.visible = tale.now.room == "broken_lamp"
	stage.mote_skin.process_mode = Node.PROCESS_MODE_ALWAYS if mote.visible else Node.PROCESS_MODE_DISABLED
	var sits: Array = stage.row.get("mote_sits", [0, 0])
	mote.position = stage.floor_at(sits[0]) + Vector2(0, -float(sits[1]))


func lamp_at() -> Vector2:
	return stage.floor_at(LAMP) + Vector2(0, -290)


func hears(who: Node) -> void:
	if who == stage.remi:                                  # a copy of his own: it is written anew when the two change places
		SndLayers.listen(who, MapSounds.style("nerin" if form != null and form.leads else "remi").duplicate())
	else:
		SndLayers.listen(who, MapSounds.style("foe"))


func tune(word: String) -> void:
	MapSounds.tune(word)


# --- every step ------------------------------------------------------------------------------------------------------------------------------------

func is_fighting() -> bool:
	return play != null and play.is_fighting() or _down > 0 or moments != null and moments.runs != ""


## The next step begins a quiet scene, or one is just said to be over: whoever still hammers on the key must not start a talk before it.
func _is_due() -> bool:
	if play == null or "dark" in tale.now.flags and play.beats.runs("steps"):
		return true
	var near := room.nearest(stage.remi.position)
	return play.beats.now().get("do", "") == "moment" or near != null and folk.is_walking(near.what)


## Nobody plays now: a talk, a scene, the dark between two rooms.
func is_quiet() -> bool:
	return screens.top != null or moments == null or moments.runs != "" or layer.is_closing()


## His buttons, without the moves that come later in the story.
## A controller: the guard held and a stroke is the whirl (both held on), and Triangle beside somebody or something talks to it or opens it, and throws no sparks.
var _whirls: bool = false
func _on_a_pad(bits: int) -> int:
	if not screens.by_pad or TchPad.on():
		return bits
	if Input.is_action_just_pressed("act_attack") and bits & CmbGuard.BIT != 0:
		_whirls = true
	_whirls = _whirls and Input.is_action_pressed("act_attack")
	if _whirls:
		bits = (bits | ActInput.SPECIAL) & ~(ActInput.ATTACK | CmbGuard.BIT)
	if bits & ActInput.SHOOT != 0 and room != null and not is_fighting() and room.nearest(stage.remi.position) != null:
		bits &= ~ActInput.SHOOT
	return bits


## A stick that is pushed half way lets him stroll (keys and the cross always push it all the way). Once he strolls it takes a clear push until he runs, or he would change to and fro.
func _strolls() -> bool:
	var push := maxf(Input.get_action_raw_strength("act_left"), Input.get_action_raw_strength("act_right"))
	return push > 0.0 and push < (STROLLS.y if stage.remi.strolls else STROLLS.x)


func _buttons() -> int:
	var bits := screens.buttons()
	stage.remi.strolls = _strolls() and not is_quiet()
	if is_quiet():
		if screens.top != null:
			return folk.aside() if folk != null and screens.top.what == "talk" else 0
		return moments.way if moments != null and moments.runs != "" else 0
	bits = play.way.buttons(bits) if play != null else bits
	bits |= CmbGuard.bit()
	bits = _on_a_pad(bits)
	if not "mote" in tale.now.flags:
		bits &= ~ActInput.SHOOT
	if nerin != null and Input.is_action_just_pressed(MapKeys.NERIN):
		nerin.calls()
	if form != null and Input.is_action_just_pressed(MapKeys.SWAP):
		form.swaps()
	for i in 3:
		if Input.is_action_just_pressed("skill_%d" % (i + 1)):
			stage.remi.skill.wish = i + 1
	_held = _held + 1 if bits & ActInput.ATTACK else 0
	return MapSettings.taps(bits, _held, not stage.remi.on_floor)


func _physics_process(_delta: float) -> void:
	if CmbCounter.current != null and is_instance_valid(CmbCounter.current) and stage != null and CmbCounter.current.count > int(tale.now.get("chain", 0)):
		tale.now["chain"] = CmbCounter.current.count           # the longest of this tale
	_picture()
	_says_speed()
	if stage != null and is_instance_valid(stage.remi):
		_mana = stage.remi.skill.mana
		hud.skill = stage.remi.skill
		if Engine.get_physics_frames() % 30 == 0:
			_gift()
			if tale.now.room != "" and not is_quiet():
				for id: String in MapDeeds.look(tale):
					tale.told.emit("deed", {"what": tale.book.t("deed." + id)})
		if nerin == null and not is_quiet():
			_nerin()
	if stage == null or tale.now.room == "" or room == null:
		_waits()
		return
	_opens_harder()
	_chests()
	if stage.remi.feel.max_hp != tale.most_health():
		stage.remi.feel.max_hp = tale.most_health()
	if stage.remi.st != "dead" and not layer.is_closing():      # what he has now, not what the one had who lies there
		tale.now.health = maxi(stage.remi.hp, 0)
	MapPads.lamp(float(stage.remi.hp) / maxf(stage.remi.feel.max_hp, 1.0))
	screens.may_open = moments.runs == "" and not layer.is_moving() and _down == 0
	if _down > 0:
		_down -= 1
		if _down == LIES - 46:
			whisper.hush()
			whisper.line(tale.book.t("fall.%d" % (1 + int(tale.now.get("falls", 0)) % 5)))
			tale.now["falls"] = int(tale.now.get("falls", 0)) + 1
			tale.now["fell_in_" + str(tale.now.room)] = int(tale.now.get("fell_in_" + str(tale.now.room), 0)) + 1
		if _down == 0:
			_wakes()
		return
	_keeps += 1
	if _keeps >= KEEPS and stage.remi.on_floor and not is_fighting() and screens.top == null:
		keep()
	things.clear()
	for t in room.things:
		_shows(t)


## Behind the title he passes the time.
## On the title he sits at first; then he gets up, strolls along the jetty wheeling his pencil, spins it where he stops, and strolls back to sit again.
const STROLL_TO: float = 1200.0
var _title_part: String = "sit"
var _title_t: int = 0
var _title_bits: int = 0


func _title_life() -> void:
	var r := stage.remi
	var m := stage.skin.moves as PntFrogMoves
	_title_t += 1
	_title_bits = 0
	var next := ""
	match _title_part:
		"sit":
			if _title_t > 2 and _title_t <= 260 and stage.skin.moves.act == "":       # down on the jetty, drawing
				stage.skin.play("doodle")
			if _title_t > 260:
				stage.skin.play("")
				next = "rise"
		"rise":
			if _title_t > 34:
				next = "out"
		"out", "back":
			var way := 1 if _title_part == "out" else -1
			r.strolls = true
			m.struts = true
			m.wheels += 2.0 / 42.0
			_title_bits = ActInput.RIGHT if way > 0 else ActInput.LEFT
			if (r.position.x - (STROLL_TO if way > 0 else TITLE.x)) * way >= 0.0:
				next = "spin" if way > 0 else "turn"
		"spin":
			m.struts = false
			r.facing = 1
			if _title_t in [20, 84, 148]:
				stage.skin.play("staff")
			if _title_t > 220:
				stage.skin.play("")
				next = "back"
		"turn":
			m.struts = false
			r.facing = 1
			if _title_t > 24:
				next = "sit"
	if next != "":
		_title_part = next
		_title_t = 0


func _waits() -> void:
	_keeps += 1
	if stage != null and tale.now.room == "":
		_title_life()
		return
	if stage != null and _keeps % 40 == 20 and stage.skin.moves.act == "":
		stage.skin.play(PASTIME[(_keeps / 40) % PASTIME.size()])


## Kit tale draws nothing itself: people are figures, things come from our sheet.
func _paints(_t: TalThing) -> bool:
	return true


func _shows(t: TalThing) -> void:
	var foot := t.position + Vector2(0, 6)
	match t.kind:
		"chest": things.show_at("chest_open" if t.is_open else "chest", foot)
		"find":
			if t.what == "old_letter":
				things.show_at("nets", foot)
			elif t.what == "river_bottle":               # it swims beside the pier and hums
				things.show_at("bottle", foot + Vector2(0, -8.0 + 7.0 * sin(Engine.get_physics_frames() * 0.045)), 0.12 * sin(Engine.get_physics_frames() * 0.03))
			elif t.what == "little_bell":
				things.show_at("compass", foot + Vector2(0, -30), 0.12 * sin(Engine.get_physics_frames() * 0.06), 0.5)
			elif t.what == "toll_slip":
				things.show_at("slip", foot + Vector2(0, -34), 0.07 * sin(Engine.get_physics_frames() * 0.05))
			elif t.what == "odo_compass":            # it hangs at the broken lamp and swings a little
				things.show_at("compass", foot + Vector2(-34, -246), 0.10 * sin(Engine.get_physics_frames() * 0.035))
		"person":
			if t.what == "post":
				things.show_at("letter_box", foot)
			elif t.what == "heron_letter":
				things.show_at("slip", foot + Vector2(0, -34), 0.07 * sin(Engine.get_physics_frames() * 0.05), 1.4)
			elif t.what == "ardith":
				if not is_instance_valid(_heron):
					_heron = MapHeron.at(self, t.position)
			elif t.what == "note":
				things.show_at("note", foot + Vector2(0, -96), 0.04 * sin(Engine.get_physics_frames() * 0.04))
			elif t.what == "frost":
				things.show_at("frost", foot + Vector2(-20, -60))


# --- he falls --------------------------------------------------------------------------------------------------------------------------------------

func _died() -> void:
	_down = LIES
	MapSounds.tune("none", 1.5)
	MapSounds.play("fallen")


## Little is lost: he wakes at the door of this room, whole, and the fight begins anew.
func _wakes() -> void:
	MapSaves.forget_place(tale)
	layer.behind(func() -> void:
		tale.now.health = tale.most_health()
		build()
		keep())
