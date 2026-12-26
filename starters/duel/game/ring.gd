class_name GameRing
extends GameRoom
## The stage of the duel. In every step the buttons of both go into the rules (kit/fight, numbers in bout.gd); what happened there is shown, told to light
## and sound, and drawn: health, bars, rounds, waves.

const FAR: float = 0.5                 ## the camera: part of the picture that lies left of the middle between the two

var sim: FightSim
var rival: GameRival
var mind: FightCpu                     ## the head of the rival; null: `control_rival` presses for him
var control_rival: Callable = func() -> int: return 0
var figures: Array[GameFigure] = []
var counted: Dictionary = {}           ## what happened how often, "0 hit": of the hero, "1 hit": of the rival
var learned: Dictionary = {}           ## what the hero has done so far: his words and his moves
var waits: bool = false                ## the rival only stands there: somebody turns dials, or reads
var _shown_hp: Array[float] = [1.0, 1.0]
var _ends := Node2D.new()              # a stone lantern where the stage ends, on both sides
var _stale: int = 0                    # buttons that were down before the fight went on: they count when they were let go once
var _held: int = 0
var _blink: int = 0                    # steps that his bar still blinks
var _say: String = ""
var _say_left: int = 0
var _over: bool = false

static var number: int = 0             ## of the duel: the same number and the same buttons are the same duel. 0: a new one each time


func _init() -> void:
	super()
	sim = GameBout.sim(number if number > 0 else randi() % 100000 + 1)
	mind = FightCpu.new(GameBout.RIVAL, sim.rng)
	rival = GameRival.enter()
	add_child(rival)
	move_child(rival, hero.get_index())
	foes.append(rival)
	add_child(_ends)
	move_child(_ends, rival.get_index())
	_ends.draw.connect(_draw_ends)
	hero.feel.max_hp = sim.fighters[0].data.hp
	hero.hp = hero.feel.max_hp
	rival.hp = sim.fighters[1].data.hp
	var middle := map.area().size.x * 0.5
	var floor_y := map.spawn("P").y
	for who in 2:
		figures.append(GameFigure.new([hero, rival][who], sim.fighters[who], sim.fighters[1 - who], middle, floor_y))
		[hero, rival][who].figure = figures[who]


func _who() -> GameHero:
	return GameDuelist.new()


func _ready() -> void:
	super()
	hero.hurt.on = false
	rival.hurt.on = false
	for f in figures:
		f.follow()
	_look(true)


func reached() -> bool:
	goal = hero.position                   # the sparks of the end fly round him
	return sim.phase_id == FightSim.OVER and sim.winner == 0


func says_end(won: bool) -> String:
	return super(won) if won or sim.winner >= 0 else GameData.WORDS.draw


func _physics_process(delta: float) -> void:
	super(delta)
	if teaches and (ActStep.running() or sim.fighters.any(func(b: FightBody) -> bool: return b.pause > 0)):      # the time that stands still after a hit is a rule here
		_step()
	_look(false)
	_say_left = maxi(_say_left - 1, 0)
	for who in 2:
		var part := float(sim.fighters[who].hp) / sim.fighters[who].data.hp
		_shown_hp[who] = maxf(part, _shown_hp[who] - 0.006) if sim.fighters[who].taken == 0 or _shown_hp[who] < part else _shown_hp[who]


func _step() -> void:
	var held: int = hero.control.call()
	if hero._before == 0x3ff:              # just begun, or out of the menu: a button that is still down is no blow. main.gd says it so to every hero
		hero._before = 0
		_stale = held
	_stale &= held
	held &= ~_stale
	_refuse(held)
	var other: int = 0 if waits else mind.think(sim, 1) if mind != null else GameBout.bits(control_rival.call(), sim.fighters[1].meter)
	var before := sim.phase_id
	sim.step(GameBout.bits(held, sim.fighters[0].meter), other)
	for f in figures:
		f.follow()
	hero.hp = sim.fighters[0].hp
	rival.hp = sim.fighters[1].hp
	learned[figures[0].st] = true
	if sim.fighters[0].state == FightBody.State.ATTACK and sim.fighters[0].move().kind != FightMove.Kind.THROW:      # a throw counts when it has hold of somebody
		learned[sim.fighters[0].move().id.trim_suffix("_2")] = true
	for e in sim.events:
		_happened(e)
	if sim.phase_id == FightSim.INTRO and sim.phase_t == 10:
		_call("ROUND %d" % sim.round, 60)
	elif before == FightSim.FIGHT and sim.phase_id == FightSim.KO:
		_call("DRAW" if sim.round_winner < 0 else "TIME" if sim.timer <= 0 else "K.O.", 90)
	if sim.phase_id == FightSim.OVER and sim.winner != 0 and not _over:
		_over = true
		hero.died.emit()


## A wave that his bar can not pay: a dull sound, and the bar blinks.
func _refuse(held: int) -> void:
	if held & ActInput.SHOOT and not _held & ActInput.SHOOT and sim.phase_id == FightSim.FIGHT and sim.fighters[0].meter < int(GameBout.MOVES.wave.cost):
		_blink = 24
		SndBox.play("block", hero.position)
	_held = held
	_blink = maxi(_blink - 1, 0)


func _happened(e: Dictionary) -> void:
	counted["%d %s" % [e.who, e.id]] = counted.get("%d %s" % [e.who, e.id], 0) + 1
	var by := figures[e.who]
	var other := figures[1 - e.who]
	var where := by.at(e.x, e.y)
	var way := Vector2(signf(other.who.position.x - by.who.position.x), 0.0)
	match e.id:
		"hit", "counter", "block":
			var hit: bool = e.id != "block"
			var push := (way + Vector2(0, -0.4 if e.level > 2 else -0.1)).normalized()
			ActStep.freeze(sim.rules.pause_steps[e.level] if hit else mini(sim.rules.pause_steps[e.level], 7))
			ActJuice.hit(where, e.level if hit else 1, push)
			by.who.tell("hit", {"move": by.body.move().id if by.body.state == FightBody.State.ATTACK else "wave", "weight": e.level, "at": where, "push": push, "result": "hit" if hit else "block", "other": other.who, "combo": e.get("combo", 1)})
			if hit:
				other.who.tell("hurt", {"weight": e.level, "at": where, "push": push, "damage": 1})
				if e.who == 0:
					hero.connected_hit.emit(sim.fighters[0].move().id if sim.fighters[0].state == FightBody.State.ATTACK else "wave", "hit")
				else:
					hero.was_hurt.emit(1)
			if e.id == "counter":
				_call("COUNTER", 30)
		"throw":
			SndLayers.play("dash", {}, where)
		"tech":
			_call("BREAK", 30)
			ActJuice.hit(where, 1, Vector2.UP)
			SndLayers.play("hit", {"result": "block", "weight": 2}, where)
		"clash":
			ActJuice.hit(where, 2, Vector2.UP)
			SndLayers.play("hit", {"result": "parry", "weight": 2}, where)
		"shot":
			SndLayers.play("swing", {"weight": 2}, where)
		"super":
			ActJuice.flash(0.35, GameData.COLOURS.light)
			SndBox.play("warn", where)
		"round":
			_call("FIGHT", 40)
			SndBox.play("select")
		"ko":                                  # here `who` is the one who fell
			ActStep.slow(66, 0.35)
			by.who.tell("die", {"at": by.who.middle(), "push": -way, "weight": 4})
			ActJuice.shake(0.7)


func _call(word: String, steps: int) -> void:
	_say = word
	_say_left = steps


## Both stay in the picture: it looks at the middle between them.
func _look(at_once: bool) -> void:
	var middle := (hero.position + rival.position) * 0.5
	camera.compose(Vector2(middle.x, map.spawn("P").y - 58.0), Vector2(FAR, 0.5), 1)
	if at_once:
		camera.follow(hero)


## The buttons of GameData.HINTS one after the other over his head, each until he has done it. "back" is away from the other one, and only shown when
## a blow comes: that is guarding.
func _teach() -> void:
	var next := ""
	for letter: String in GameData.HINTS:
		var hint: Dictionary = GameData.HINTS[letter]
		if teaches and sim.phase_id == FightSim.FIGHT and not learned.has(hint.until):
			if "back" in hint.press:
				if sim.fighters[1].state == FightBody.State.ATTACK or sim.shots.any(func(s: FightShot) -> bool: return s.who == 1):
					next = letter
					break
				continue
			if hint.has("meter") and sim.fighters[0].meter < int(GameBout.MOVES[hint.meter].cost):
				continue
			next = letter
			break
	if next != _shown:
		_shown = next
		if next != "" and not _in_words():
			var away := "act_left" if hero.facing > 0 else "act_right"
			ActHint.over(hero, GameData.HINTS[next].press.map(func(b: String) -> String: return away if b == "back" else b), func() -> bool: return _shown != next, GameData.HINTS[next].get("wait", 0))


## The picture of a button (ActHint) knows only the four round ones: on a controller and for thumbs the throw is said in a word.
func _in_words() -> bool:
	return ActHint.pad and "act_special" in GameData.HINTS.get(_shown, {}).get("press", [])


## The waves in the air. No flame here: the light is won in the ring.
func _draw_front(c: Node2D) -> void:
	if _in_words() and teaches:
		ActText.write(c, hero.position - Vector2(0, 88), "THROW" if TchPad.on() else "LB: THROW", GameData.COLOURS.goal if clock / 20 % 2 == 0 else GameData.COLOURS.ink, true)
	for shot in sim.shots:
		var here := figures[0].at(shot.x, shot.y)
		var way := signf(shot.speed)
		var colours: Array = GameData.FEEL.blade if shot.who == 0 else GameBout.RIVAL_LIGHT
		for i in range(-9, 10):                           # a sickle, row by row
			var round_ := sqrt(1.0 - i * i / 100.0)
			var x := here.x + way * (round_ * 10.0 - 4.0)
			c.draw_rect(Rect2(roundf(x - way * 6.0 * round_ - 3.0), here.y + i * 2, 8, 2), Color(colours[2] as String))
			c.draw_rect(Rect2(roundf(x - 2.0), here.y + i * 2, 4, 2), Color(colours[4] as String))
		for i in 4:
			c.draw_rect(Rect2((here - Vector2(way * (12.0 + i * 7.0), sin(clock * 0.5 + i * 2.0) * 9.0)).round(), Vector2(4 - i / 2, 2)), Color(Color(colours[2] as String), 0.8 - i * 0.18))


## Nobody gets past these: the walls of the rules are where they stand.
func _draw_ends() -> void:
	for side: int in [-1, 1]:
		var x := roundf(map.area().size.x * 0.5 + side * (sim.rules.half_x * GameBout.PX + 26.0))
		var y := map.spawn("P").y
		for part: Array in [[-7, -5, 14, 5, 2], [-3, -26, 6, 21, 3], [-7, -30, 14, 4, 4], [-5, -40, 10, 10, 2], [-3, -38, 6, 6, -1], [-9, -44, 18, 4, 4], [-4, -48, 8, 4, 3]]:
			_ends.draw_rect(Rect2(x + part[0], y + part[1], part[2], part[3]), place.colour(part[4]) if part[4] >= 0 else GameData.COLOURS.goal)


# ---------------------------------------------------------------- health, bars, rounds

func shows_health(hud: GameHud) -> bool:
	if hud.game.mode == GameMain.Mode.PAUSE:           # the menu has the picture for itself
		return true
	var col := GameData.COLOURS
	var picture := hud.get_viewport_rect().size
	var long := floorf(picture.x * 0.5 - 24.0)
	for who in 2:
		var b := sim.fighters[who]
		var way := -1.0 if who == 0 else 1.0                       # both bars empty towards the middle
		var from := picture.x * 0.5 + way * 16.0
		_bar(hud, from, 8.0, way, long, 9.0, 1.0, col.line)
		_bar(hud, from + way, 9.0, way, long - 2.0, 7.0, _shown_hp[who], col.ink)
		_bar(hud, from + way, 9.0, way, long - 2.0, 7.0, float(b.hp) / b.data.hp, col.health if who == 0 else Color(GameBout.RIVAL_LIGHT[2]))
		hud.draw_set_transform(Vector2.ZERO)
		for i in sim.rules.rounds_to_win:
			var at := Vector2(from + way * (6.0 + i * 12.0), 24.0)
			hud.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), col.line)
			if i < sim.wins[who]:
				hud.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), col.goal)
		# the blue bar: waves take a part of it, the great blow most
		var power := float(b.meter) / sim.rules.meter_max
		_bar(hud, picture.x * 0.5 + way * (picture.x * 0.5 - 8.0), picture.y - 12.0, -way, 76.0, 6.0, 1.0, col.line if who == 1 or _blink / 4 % 2 == 0 else col.health)
		_bar(hud, picture.x * 0.5 + way * (picture.x * 0.5 - 9.0), picture.y - 11.0, -way, 74.0, 4.0, 1.0, Color(col.soft, 0.3))
		_bar(hud, picture.x * 0.5 + way * (picture.x * 0.5 - 9.0), picture.y - 11.0, -way, 74.0, 4.0, power, col.goal if b.meter >= int(GameBout.MOVES.super.cost) else col.soft)
	hud._big(Vector2(picture.x * 0.5, 8), str(ceili(sim.timer / 60.0)) if sim.rules.round_steps > 0 else "", 2.0, col.ink)
	if _say_left > 0 and teaches:
		var great := _say != "COUNTER" and _say != "BREAK"         # the small ones only comment, the fight goes on below them
		var part := minf(_say_left / 8.0, 1.0)                     # the band closes at the end
		var high := roundf((38.0 if great else 18.0) * part)
		hud.draw_rect(Rect2(0, 62.0 - high * 0.5, picture.x, high), Color(col.line, 0.72))
		if part == 1.0:
			hud._big(Vector2(picture.x * 0.5, 48 if great else 55), _say, 4.0 if great else 2.0, col.goal)
	return true


func _bar(hud: GameHud, from: float, y: float, way: float, long: float, high: float, part: float, colour: Color) -> void:
	var w := roundf(long * clampf(part, 0.0, 1.0))
	hud.draw_rect(Rect2(from if way > 0.0 else from - w, y, w, high), colour)
