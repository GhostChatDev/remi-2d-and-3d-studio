class_name DuelTrial
extends Node
## The trial of the duel, scenes/duel_trial.tscn: the square of the Landing in the evening. On the left stands old Odo with his stick: go to him, press up, and he teaches the repel,
## as often as one likes. On the right waits the toll keeper. Keys, controller and touch; when it is over one press begins again (R or the back button: at any time).

const HOUR: float = 19.4
const PLACES: Dictionary = {"remi": 3940.0, "odo": 3480.0, "toll_keeper": 4560.0}
const HEARS: float = 2.3                   # body heights at which the toll keeper stops him
const LEAVES: Vector2 = Vector2(3780, 2.0)  # who runs back past this place, and is so many body heights ahead, is let go: he watches his bridge, not the square
const ASKS: float = 1.6                    # and so near one can ask Odo
const TOUCH: Dictionary = {"play": {"move": "cross", "beside": 96, "buttons": [["LB", "GUARD"], ["RB", "STRIKE"], ["A", "LEAP"], ["B", "ROLL"], ["Y", "SPARKS"], ["BACK", "AGAIN"]]}}
const BALCONY: int = 4506
const WAITS: int = 70                      # steps after the end until a press counts: nobody begins again by a last stroke

var view: ActPixelView
var stage: MapStage
var hero: CmbHero
var odo: DuelPartner
var keeper: DuelPartner
var hud: DuelHud
var eye: DuelEye
var player: Callable = Callable()          # a bot has the buttons (tests, films)
var seed_: int = 5
var over: String = ""                      # "won" or "lost"
var over_t: int = 0
var _layer: CanvasLayer
var _slip: Label
var _was: int = 0
var _said: Dictionary = {}
var _done: int = 0
var _goes_home: bool = false


func _ready() -> void:
	ActInput.setup()
	CmbGuard.setup()
	MapSounds.ready_all()
	TchPad.begin.call_deferred(TOUCH)
	view = ActPixelView.new(Vector2i(1920, 1080))
	add_child(view)
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_build()
	MapSounds.tune("fight" if player.is_valid() else "landing")


func _exit_tree() -> void:
	TchPad.finish()
	ActStep.reset()
	CmbDuel.forget()


func _build() -> void:
	stage = MapStage.make(view.world, "landing", {"hour": HOUR, "lamps": true, "calm": ActJuice.calm, "seed": seed_})
	var ground := stage.place.ground            # the balcony of the inn carries nobody here: from up there one repels for ever and is never reached
	ground.boards = ground.boards.filter(func(b: Dictionary) -> bool: return b.from != BALCONY)
	ground.level.ledges = ground.level.ledges.filter(func(b: Dictionary) -> bool: return int(b.from) != BALCONY)
	hero = stage.remi
	hero.guards(CmbDuel.learn("res://game/data/duel.json").get("guard", {}))
	hero.guard.wakes = 1
	hero.control = _buttons
	stage.signs.visible = false
	stage.signs.tally.modulate.a = 0.0         # its place is his balance here
	stage.skin.body.fine = true                # the camera goes near
	stage.skin.body.fit()
	CmbCrowd.current = null                    # two who never fight at the same time need no turns
	stage.scene.crowd.process_mode = Node.PROCESS_MODE_DISABLED
	RemiClash.wear(hero, stage.skin)
	RemiDuelSounds.listen(hero)
	SndLayers.listen(hero, MapSounds.style("remi"))
	hud = DuelHud.over(_layer, hero)
	eye = DuelEye.watch(hero)
	eye.calm = ActJuice.calm
	view.world.add_child(eye)
	hero.repelled.connect(_repelled)
	hero.guarded.connect(func(_h: Dictionary) -> void: _teaches("block"))
	hero.was_hurt.connect(func(_d: int) -> void: _teaches("hurt"))
	hero.final_stroke.connect(_tapped)
	hero.died.connect(func() -> void: _ends("lost"))
	_puts()


## Everybody on his place, whole again.
func _puts() -> void:
	for p: DuelPartner in [odo, keeper]:
		if p != null:
			p.gone()
	over = ""
	over_t = 0
	_said.clear()
	hero.place(stage.stands(PLACES.remi))
	hero.facing = 1
	hero.vel = Vector2.ZERO
	hero.hp = hero.feel.max_hp
	hero.hurt.safe = 0
	hero.hurt.on = true
	hero.go("stand")
	hero.guard.balance.mend()
	hero.guard.wakes = 1
	odo = DuelPartner.odo(stage.scene, stage.stands(PLACES.odo), seed_)
	keeper = DuelPartner.toll_keeper(stage.scene, stage.stands(PLACES.toll_keeper), seed_)
	keeper.foe.duel.stop = true
	_goes_home = false
	for p: DuelPartner in [odo, keeper]:
		SndLayers.listen(p.foe, MapSounds.style("foe"))
	odo.foe.duel.taught.connect(func() -> void: odo.talk.says("kneels", 0, 220))
	keeper.foe.lamp_out.connect(func(_f: CmbFoe, left: int) -> void:
		MapSounds.play("lamp_out")
		if left > 0:
			keeper.talk.says("rises"))
	keeper.foe.died.connect(func(_f: ActFoe) -> void: _ends("won"))
	hud.foe = null
	eye.foe = null
	ActWorld.camera.follow(hero)
	if _slip != null:
		_slip.visible = false


func again() -> void:
	seed_ += 1
	if hero.st == "dead" or not is_instance_valid(hero):
		stage.clear()
		for c in view.world.get_children():
			c.free()
		hud.free()
		odo = null
		keeper = null
		ActStep.reset()
		_build()
	else:
		ActStep.reset()
		_puts()


# --- what is said ----------------------------------------------------------------------------------------------------------------------------------

func _practises() -> bool:
	return odo != null and is_instance_valid(odo.foe) and odo.moves.ready_ and odo.is_near(hero, 3.0)


func _teaches(what: String) -> void:
	if _practises() and not odo.foe.duel.stop:
		odo.talk.says(what, 0, 90)


func _repelled(hit: Dictionary, _chain: int, _at: Vector2) -> void:
	if hit.get("from") == odo.foe and not odo.foe.duel.stop:
		odo.talk.says("repel", odo.foe.duel.rung - 1, 80)


func _tapped(who: Variant) -> void:
	if who == odo.foe:
		odo.moves.ready_ = false
		odo.talk.says("done", 0, 200)


func _ends(how: String) -> void:
	if over == "":
		over = how
		over_t = 0


# --- every step ------------------------------------------------------------------------------------------------------------------------------------

func _buttons() -> int:
	if over == "won" and over_t > 30:
		return 0
	return int(player.call()) if player.is_valid() else ActInput.read() | CmbGuard.bit()


func _physics_process(_delta: float) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var held := ActInput.read()
	var pressed := held & ~_was
	_was = held
	if Input.is_physical_key_pressed(KEY_R) or Input.is_joy_button_pressed(0, JOY_BUTTON_BACK):
		_done += 1
		if _done == 1:
			return again()
	else:
		_done = 0
	if over != "":
		over_t += 1
		if over == "won" and over_t == 50:
			keeper.talk.says("done", 0, 110)
		if over == "won" and over_t > 40 and over_t < 70 and hero.on_floor and keeper.is_near(hero, 1.35):
			hero.pushed(Vector2i(roundi(signf(hero.position.x - keeper.foe.position.x) * 4.0), 0))        # a step back from him who kneels
		if over_t == (170 if over == "won" else WAITS):
			_asks_again()
		if over_t > WAITS and pressed & (ActInput.ATTACK | ActInput.JUMP) and not player.is_valid():
			return again()
		return
	_meets_odo(pressed)
	_meets_keeper()


func _meets_odo(pressed: int) -> void:
	if not is_instance_valid(odo.foe):
		return
	var near := odo.is_near(hero, ASKS)
	if near and keeper.foe.duel.stop and not odo.moves.ready_ and odo.foe.st == "move":
		if not odo.talk.left and not _said.has("hello"):
			odo.talk.says("hello", 0, 150)
			_said["hello"] = true
		if pressed & ActInput.UP or player.is_valid() and _said.has("bot"):
			odo.begins()
			odo.talk.says("begins", 0, 150)
			eye.foe = odo.foe
			hud.foe = null
	elif not near:
		_said.erase("hello")
	if odo.moves.ready_ and not odo.is_near(hero, 3.4):
		odo.rests()
		eye.foe = null
	if eye.foe == odo.foe and not odo.moves.ready_ and odo.foe.st == "move" and odo.foe.t > 90:
		eye.foe = null


func _meets_keeper() -> void:
	var f := keeper.foe
	if not is_instance_valid(f) or f.st == "dead":
		return
	if not f.duel.stop and f.st == "move" and hero.position.x < LEAVES.x and not keeper.is_near(hero, LEAVES.y):
		f.duel.stop = true
		f.duel.balance.mend()
		_goes_home = true
		hud.foe = null
		eye.foe = null
		MapSounds.tune("landing")
	if _goes_home:                             # backwards, step by step: he never shows his back
		f.position.x = move_toward(f.position.x, stage.stands(PLACES.toll_keeper).x, 3.0)
		_goes_home = f.duel.stop and not is_equal_approx(f.position.x, stage.stands(PLACES.toll_keeper).x)
	if f.duel.stop and not odo.moves.ready_ and keeper.is_near(hero, HEARS):
		f.duel.stop = false
		f.rest_left = 70
		keeper.talk.says("hello", 0, 130)
		hud.foe = f
		eye.foe = f
		MapSounds.tune("fight")


func _asks_again() -> void:
	if _slip == null:
		_slip = Label.new()
		_slip.add_theme_font_override("font", load(DuelTalk.FONT))
		_slip.add_theme_color_override("font_color", DuelTalk.PAPER)
		_slip.add_theme_color_override("font_outline_color", DuelTalk.INK)
		_slip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_slip.set_anchors_preset(Control.PRESET_FULL_RECT)
		_slip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_layer.add_child(_slip)
	var high := get_viewport().get_visible_rect().size.y
	_slip.add_theme_font_size_override("font_size", roundi(high * 0.052))
	_slip.add_theme_constant_override("outline_size", roundi(high * 0.016))
	_slip.offset_top = high * 0.13
	var key := "STRIKE" if TchPad.fingers else (MapPads.name_of(JOY_BUTTON_RIGHT_SHOULDER) if not Input.get_connected_joypads().is_empty() else "X, J")
	_slip.text = "%s\n%s  [%s]" % [DuelTalk.word("trial", over), DuelTalk.word("trial", "again"), key]
	_slip.visible = true
