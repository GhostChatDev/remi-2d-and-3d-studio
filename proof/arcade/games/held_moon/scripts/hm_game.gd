class_name HmGame
extends Node
## The Held Moon: one minute in one room. Each beat has a function that is called in every step of it; t counts them. She can be hit but never beaten, so everybody sees the twelfth blow.
##   black -> free -> first -> silence -> two -> calm -> run -> key -> end, and then once more, or practice: porters without end

signal beat_began(name_: String)

const PICTURE := Vector2i(480, 270)
const START_X: int = 940
const HELD: float = 0.30               # of its swing, where the moon hangs as long as the clock stands still
const BEAT: int = 30                   # steps, 120 a minute
const BAND_AT: int = 80                # step of the black in which the music and the moon begin
const DROP_AT: int = BAND_AT + 85      # she lands on the bar line
const FREE: int = 240                  # steps she has the hall for herself at most
const QUIET: int = 180                 # steps after the twelfth blow until stone moves again
const RISE: int = 14                   # px the picture stands higher in the run, for her jumps
const WADES: int = 90                  # steps in the water until the lake throws her on to the next stone
const SPLASH: String = "thud_4 +3 | foot_water +11 x0.7 | foot_water +8 x0.55 @4 | rubble -2 @2"
const SWING_K: float = 0.000685        # the moon: once to and fro in 240 steps, two bars
const SWING_LOSS: float = 0.0035

var view := ActPixelView.new(PICTURE)
var room := StgRoom.open("res://games/held_moon/art/place")
var niches: HmNiches
var dial: HmDial
var title: HmTitle
var menu := ActMenu.new()
var things := HmThings.new()
var clock := HmClock.new()
var ring := HmRing.new()
var camera := ActCamera.new()
var hero: HmHero
var porters: Array[HmPorter] = []
var source: Callable = ActInput.read   # the buttons: a player's, or a bot's
var beat: String = ""
var t: int = 0                         # steps of this beat
var steps: int = 0                     # steps of the whole minute
var marks: Dictionary = {}             # beat -> step it began at
var beaten: int = 0                    # twelfth blows
var hints: Array[ActHint] = []
var key: HmKey
var swing_v: float = 0.0               # of the moon, a step
var _hung: Dictionary                  # where the moon hangs in the hall
var _wound: int = -1                   # steps of the wind-up of a twelfth blow, -1: none
var _bounds: Rect2i                    # where the picture may be; it goes there step by step, so that it never jumps
var _light: float = 0.0                # where light.power goes
var _rise: int = 0                     # now
var _wet: int = 0                      # steps she has waded since the last stone
var _thrown: float = 0.0               # x where the lake throws her, 0: it does not
var _pressed: int = 0
var _before: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 95          # after the actors and the juice, before the camera
	ActInput.setup()
	FxPieces.warm(SprSheet.open("res://games/held_moon/art/porter").texture)
	view.fills = true                      # 480 x 270 in every window from edge to edge
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	for n: Node in [room, clock, things]:
		view.world.add_child(n)
	_hung = {"pivot": room.light.data.pivot, "home": room.light.data.home, "turn": room.light.data.turn}
	things.paint(room)
	room.level = true
	niches = HmNiches.of(room, camera)
	dial = HmDial.of(room)
	title = HmTitle.of(room)
	clock.camera = camera
	view.hud.add_child(ring)
	ring.clock = clock
	ring.position = Vector2(17, 17)
	clock.struck.connect(_twelfth)
	things.landed.connect(_capital)
	var juice := ActJuice.new()
	juice.numbers = false
	view.world.add_child(juice)
	camera.limits = Rect2i(0, -RISE, HmThings.PLACE.END, PICTURE.y + RISE)
	view.world.add_child(camera)
	menu.file = "user://held_moon.cfg"
	menu.write = func(on: CanvasItem, at: Vector2, text: String, colour: Color) -> void: SprFont.draw(on, text, at, colour, {"align": 0.5, "outline": Color("#0a0818")})
	menu.chosen.connect(_chosen)
	menu.opened.connect(func(is_open: bool) -> void: TchPad.use("menu" if is_open else "play"))
	view.hud.add_child(menu)
	begin()


func _chosen(word: String) -> void:
	match word:
		"START AGAIN", "ONCE MORE": begin()
		"PRACTICE":
			begin()
			_go("practice")
		"LEAVE":
			SndBand.stop()
			get_tree().change_scene_to_file(Launcher.MAIN)


## All from the start.
func begin() -> void:
	for p in porters:
		if is_instance_valid(p):
			p.queue_free()
	porters = []
	for h in hints:
		if is_instance_valid(h):
			h.free()
	hints = []
	if hero != null:
		hero.free()
	hero = HmHero.make()
	hero.control = _buttons
	view.world.add_child(hero)
	hero.moved.connect(_heard)
	room.light_on(hero)
	FxFeel.of(hero).lit.connect(room.answer)
	things.hero = hero
	things.reset()
	clock.watch(hero)
	clock.hours = 0
	niches.empty.clear()
	dial.turned = 0.0
	dial.lit = -1
	title.stand(HmThings.ARENA.get_center().x - 180)
	hero.act = {}
	TchPad.use("play")
	hero.place(Vector2(START_X, -140))
	hero.go("air")
	camera.lock = HmThings.ARENA
	_bounds = HmThings.ARENA
	camera.follow(hero)
	steps = 0
	marks = {}
	beaten = 0
	key = HmKey.new(self)
	room.light.data.merge(_hung, true)
	room.light.power = 0.0
	room.light.swing = HELD
	swing_v = 0.0
	_wound = -1
	_rise = 0
	_wet = 0
	_thrown = 0.0
	SndBand.stop(0.1)
	_go("black")


func _go(to: String) -> void:
	beat = to
	t = -1                                 # its first step is the next one
	marks[to] = steps
	beat_began.emit(to)


func _buttons() -> int:
	if _thrown > 0.0:                      # in the hands of the lake
		return (ActInput.RIGHT if hero.position.x < _thrown - 6.0 else 0) | (ActInput.JUMP if hero.vel.y <= 0.0 else 0)
	return source.call() if beat not in ["black", "key", "end"] and menu.words.is_empty() else 0


func _physics_process(_delta: float) -> void:
	var now: int = source.call()
	_pressed = now & ~_before
	_before = now
	if get_tree().paused:
		return
	call("_" + beat)
	t += 1
	steps += 1
	_moon()
	var l := camera.lock
	var left := l.position.x + clampi(_bounds.position.x - l.position.x, -8, 4)
	_rise = move_toward(_rise, RISE if beat == "run" and hero.position.y < HmThings.WATER - 8 else 0, 1)
	camera.lock = Rect2i(left, -_rise, l.end.x + clampi(_bounds.end.x - l.end.x, -4, 8) - left, l.size.y)
	if beat in ["calm", "run"]:                # in the open she needs no light of the hall to be seen
		var out := clampf((hero.position.x - 1350.0) / 300.0, 0.0, 1.0)
		if out == 1.0:
			hero.look_body().material = null
		elif hero.look_body().material != null:
			hero.look_body().material.set_shader_parameter("far_off", Color(0.52, 0.54, 0.76).lerp(Color.WHITE, out))
	ring.visible = beat not in ["black", "key", "end"]


# --- the beats ---------------------------------------------------------------------------------------------------------------------------

## Black; a tick, and the name stands in dark water; a tick; music and moon; then she drops in, and the name sinks. Any button: she comes at once.
func _black() -> void:
	if t == 0:
		_call(HmNiches.BARE, 0.0, 9999)
	for p in porters:
		p.visible = room.light.power > 0.15            # in the black nothing is seen but the name
	hero.set_physics_process(t >= DROP_AT)
	hero.visible = t >= DROP_AT
	title.visible = t >= 20
	if t in [20, 50]:
		SndLayers.play("tick", {}, null, {"tick": "on_wood_1 +3 x1.5 | on_metal_1 -8 x1.4" if t == 20 else "on_wood_1 +3 x1.25 | on_metal_1 -8 x1.2"})
	if t > 20 and t < DROP_AT and _pressed != 0:
		if t < BAND_AT:
			SndBand.start("held_moon")
		t = DROP_AT
	if t == BAND_AT:
		SndBand.start("held_moon")
	_light = 0.0 if t < BAND_AT else 1.0
	if t > DROP_AT and hero.on_floor:
		title.sinks = true
		room.answer(hero.position, 1.0)
		_go("free")


## The hall is hers. A porter carries its arch, as if nothing was.
func _free() -> void:
	if t == 0:
		porters[0].visible = true
		porters[0].call_out(FREE)
		var from := hero.position.x
		_hint(["act_right"], func() -> bool: return absf(hero.position.x - from) > 40.0 or beat != "free", 70)
	var p := porters[0]
	if absf(hero.position.x - niches.x_of(p.niche)) < 190:
		p.call_out(BEAT)
	if p.awake():
		_go("first")


func _first() -> void:                     # until _twelfth
	if t == 0:
		_hint(["act_attack"], func() -> bool: return clock.hours > 2 or beat != "first", 50)
	if clock.hours >= 6 and not marks.has("lift"):
		marks["lift"] = steps
		_hint(["act_up", "act_attack"], func() -> bool: return hero.attack != null and hero.attack.name == "lift" or clock.hours > 10 or beat != "first", 0)


## The music is gone, the shadows go round. Then stone moves again, on both sides of her.
func _silence() -> void:
	if t == QUIET:
		var other := niches.nearest(hero.position.x)
		var side := signf(HmThings.ARENA.get_center().x - (niches.x_of(other) if other >= 0 else hero.position.x))
		_call(other, HmThings.ARENA.get_center().x - side * 120.0, 0)
		_call(-1, HmThings.ARENA.get_center().x + side * 100.0, BEAT / 2)
	if t > QUIET and porters.all(func(p: HmPorter) -> bool: return p.awake()):
		_go("two")


## The first one breaks at twelve; the hours burn down to six only, and the other one is angry. Who lines them up breaks both with one blow.
func _two() -> void:
	pass


## The way is open.
func _calm() -> void:
	if t == 90:
		_hint(["act_right"], func() -> bool: return hero.position.x > HmThings.ARENA.end.x + 60.0, 60)
		things.open()
		_bounds = HmThings.WHOLE
	if hero.position.x > HmThings.PLACE.GAP.x - 60:
		_go("run")


func _run() -> void:
	_light = 0.75
	if t == 0:
		_hint(["act_jump"], func() -> bool: return not hero.on_floor or beat != "run", 40)
	_wade()
	if camera.corner.x > 2200 and not key.has_moon():
		key.call_moon()
	if hero.position.x > HmThings.KEY_X - 6 and hero.on_floor:
		_go("key")


## Who misses a stone is not punished: the lake throws her on to the next one, at once when she presses any button but the way.
func _wade() -> void:
	if not hero.on_floor:
		return
	_thrown = 0.0
	if hero.position.y < HmThings.WATER - 4:
		_wet = 0
		return
	_wet += 1
	if _wet == 1 and not marks.has("wet"):
		marks["wet"] = steps
		_hint(["act_jump"], func() -> bool: return _wet == 0 or beat != "run", 20)
	if _wet > WADES or (_wet > 6 and _pressed & ~(ActInput.LEFT | ActInput.RIGHT) != 0):
		_thrown = things.next_after(hero.position.x)
		hero.jump(hero.feel.jump_height, "ground")
		_splash(Vector2(hero.position.x, HmThings.SURFACE), 0.6)


## Stone and water: a sheet of it goes up, rings run out, and light goes over all that stands near.
func _splash(at: Vector2, how: float) -> void:
	FxSplash.at(view.world, at, {"wide": 56.0 * how, "high": 92.0 * how, "reach": 150.0 * how, "ramp": ["25586c", "94c5a6", "fff5cc"]})
	room.answer(at, 1.2 * how)
	SndLayers.play("splash", {}, at, {"splash": SPLASH, "db": -8.0 * (1.0 - how), "size": 1.4})


func _key() -> void:
	_light = 0.75 - 0.05 * key.turns       # evening comes while she winds
	if key.step(t, _pressed):
		_go("end")


## The hand stands at twelve, and the moon behind it. She gets up and looks; its gold lies on the lake; the name comes back.
func _end() -> void:
	_light = 0.6                           # now it is night, and only what is lit shines
	dial.lit = maxi(dial.lit, 0)
	if t < 100:
		hero.act = {"clip": "sword_down", "phase": "recovery", "t": minf(0.34, t / 60.0) if t < 60 else lerpf(0.34, 1.0, (t - 60) / 40.0)}
	else:
		hero.act = {}
	if t == 0:
		title.stand(camera.corner.x + 112)
	if t < 150:
		title.position.y = HmTitle.LINE - 29 + maxi(0, HmTitle.DEEP - maxi(0, t - 110))
	if t == 200:
		menu.ask(["ONCE MORE", "PRACTICE", "LEAVE"], 34)


## Porters without end: one, and from the third on two at a time.
func _practice() -> void:
	if t == 0:
		SndBand.start("held_moon")
		title.sinks = true
		niches.empty = [HmNiches.BARE]
		hero.visible = true
		hero.set_physics_process(true)
		_light = 1.0
	if t > 60 and porters.is_empty() and clock.burning == 0:
		if niches.nearest(hero.position.x) < 0:
			niches.empty = [HmNiches.BARE]
		_call(niches.nearest(hero.position.x), 0.0, 0)
		if beaten >= 2:
			_call(-1, 2.0 * HmThings.ARENA.get_center().x - hero.position.x, BEAT * 2)


# --- what happens in them ----------------------------------------------------------------------------------------------------------------

## A porter for this niche, or for the dark above x, that stirs after so many steps.
func _call(niche: int, x: float, after: int) -> void:
	var p := HmPorter.out_of(niches, niche, x, after)
	view.world.add_child(p)
	view.world.move_child(p, hero.get_index())
	p.place(p.position)
	p.woken.connect(room.answer.bind(1.0))
	room.light_on(p)
	porters.append(p)


## A button in a picture over her head, until it is done. She sees it only if she does not find it herself.
func _hint(buttons: Array, done: Callable, after: int) -> void:
	hints.append(ActHint.over(hero, buttons, done, after))


func _heard(what: String, how: Dictionary) -> void:
	match what:
		"wind" when how.move == "final": _breathe_in()
		"hit" when how.result == "hit": swing_v += 0.0010 * how.weight * hero.facing
		"land" when how.weight >= 3: swing_v += 0.002 * how.weight


## Before the twelfth blow music and light draw back, the picture finds its place, and the moon comes behind the foe.
func _breathe_in() -> void:
	_wound = 0
	hero.hurt.safe = hero.attack.startup + 2
	SndBand.duck(-20.0, 16)
	_light = 0.55
	camera.compose(hero.position + Vector2(hero.facing * 60, 0), Vector2(0.5 + 0.13 * hero.facing, 0.82), hero.attack.startup)


func _twelfth(at: Vector2, dir: int) -> void:
	_wound = -1
	beaten += 1
	porters = porters.filter(func(p: HmPorter) -> bool: return is_instance_valid(p) and p.st != "dead")
	SndBand.finale(2.0 if beaten == 1 else 0.6)
	room.light.power = 1.5
	_light = 1.0
	swing_v = 0.026 * dir
	room.answer(at, 1.0)
	var trail := FxFeel.of(hero).trail     # instead of the light of every blow, a whole dial of it
	trail.hide()
	FxCrescent.hang(view.world, hero.position - Vector2(0, 34), {"dir": dir}).tree_exited.connect(trail.show)
	camera.let_go(70)
	for p in porters:                      # all stone hears it
		if p.awake():
			p.stagger(70)
			clock.stays = 6
			clock.burning = 70
	if beat in ["first", "two"] and porters.is_empty():
		_go("silence" if beat == "first" else "calm")


func _capital(n: int, at: Vector2) -> void:
	SndBand.note(n + 1, 3)
	ActJuice.shake(0.4)
	_splash(at, 1.0)


## The moon stands still, tilted, and each blow only makes it tremble; from the first twelfth blow on it is a slow pendulum.
## While she winds up for the twelfth it comes behind the foe, as if it was drawn there.
func _moon() -> void:
	if not ActStep.running():
		return
	var l := room.light
	l.power = move_toward(l.power, _light, 0.1 if _wound >= 0 else 0.02 if beat == "end" else 0.05)
	if _wound >= 0:
		_wound += 1
		var from: float = l.data.pivot[0] + (camera.corner.x - l.data.home) * 0.1
		var goal := asin(clampf((hero.position.x + hero.facing * 62.0 - from) / l.data.long, -0.9, 0.9)) / deg_to_rad(l.data.turn)
		l.swing = lerpf(l.swing, goal, 0.16)
		swing_v = 0.0
		if hero.attack == null or hero.attack.name != "final":       # it met nobody
			_wound = -1
			_light = 1.0
			camera.let_go(20)
		return
	if key.has_moon():                     # the key draws it nearer; then it hangs free
		swing_v -= (l.swing - HmKey.NOTCH[key.turns]) * 0.012 + swing_v * 0.11
	else:
		swing_v -= (l.swing - (HELD if beaten == 0 else 0.0)) * (SWING_K if beaten > 0 else 0.03) + swing_v * (SWING_LOSS if beaten > 0 else 0.08)
	l.swing = clampf(l.swing + swing_v, -1.0, 1.0)


# --- for the viewer (kit look, play.gd) ---------------------------------------------------------------------------------------------------

func look_mark() -> String:
	return beat


func look_over() -> bool:
	return beat == "end" and t > 420
