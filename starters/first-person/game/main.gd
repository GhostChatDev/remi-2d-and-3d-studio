class_name GameMain
extends Node3D
## The match: title, rounds, money, who has won. The rules of a round stand in _round_step(); every number in GameData.MATCH.

signal round_over(winner: String, why: String)

static var you: GameSoldier                # the one of the player
static var eyes: GameSoldier               # with whose eyes we see now
static var all: Array[GameSoldier] = []
static var playing: bool = false           # somebody may move: buying, round, and the moment after it
static var town: GameTown
static var charge: GameCharge
static var _me: GameMain
static var comfort_file: String = "user://comfort.cfg"      # a test uses its own

var mode: String = "title"                 # title, buy, round, over, end
var left: float = 0.0                      # seconds of this part
var wins: Dictionary = {"raider": 0, "warden": 0}
var number: int = 0                        # of the round
var losses: Dictionary = {"raider": 0, "warden": 0}      # in a row
var minds: Dictionary = {}                 # soldier -> GameMind
var player := GamePlayer.new()
var hud := GameHud.new()
var news: Array[Dictionary] = []           # who has fallen to whom: for the corner
var said: String = ""                      # the great word
var said_small: String = ""
var last_winner: String = ""
var last_why: String = ""
var comfort := GameComfort.new()
var colours: int = 0
var first_side: String = "raider"
var _t: float = 0.0
var _sun := DirectionalLight3D.new()
var _sky := WorldEnvironment.new()
var _lamps := Node3D.new()
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_me = self
	ActInput.setup()
	TchPad.begin({"play": {"move": "stick", "look": true, "buttons": GameData.THUMBS}, "menu": {"move": "stick", "buttons": [["A", "OK"]]}})
	TchPad.use("off")
	TchPad.turns = false
	GameNoises.make()
	_dice.randomize()
	add_child(_sun)
	add_child(_sky)
	add_child(_lamps)
	var s: Dictionary = GameData.SKIES[GameData.SKY]
	_sun.rotation_degrees = Vector3(s.down, s.round, 0)
	_sun.light_color = s.sun
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 48.0
	_sky.environment = GameFinish.light(_sun, s, _lamps)
	var kept := ConfigFile.new()
	kept.load(comfort_file)
	GameComfort.easy = kept.get_value("comfort", "easy", false)
	colours = kept.get_value("comfort", "colours", 0)
	comfort.colours(colours)
	add_child(comfort)
	town = GameTown.new()
	add_child(town)
	var over := CanvasLayer.new()
	add_child(over)
	hud.game = self
	over.add_child(hud)
	_people()
	add_child(player)


func _exit_tree() -> void:
	TchPad.finish()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	playing = false
	you = null
	eyes = null
	all = []


## Four and four. The first of the player's side is the player.
func _people() -> void:
	for s in all:
		s.queue_free()
	all = []
	minds = {}
	if charge != null and is_instance_valid(charge):
		charge.queue_free()
	charge = GameCharge.new()
	add_child(charge)
	var other := "warden" if first_side == "raider" else "raider"
	for i in GameData.MATCH.side * 2:
		var side: String = first_side if i < GameData.MATCH.side else other
		var s := GameSoldier.new(side, "You" if i == 0 else GameData.NAMES[i % GameData.NAMES.size()])
		all.append(s)
		add_child(s)
		if i > 0:
			minds[s] = GameMind.new(s, 11 * i + 5)
		s.shot.connect(func(gun: String, _from: Vector3, hits: Array) -> void: _shot(s, gun, hits))
		s.fell.connect(func(by: GameSoldier, with: String, head: bool) -> void: _fell(s, by, with, head))
		s.struck.connect(func(from: Vector3, much: int) -> void:
			if s == you:
				hud.hurt_from(from, much)
				player.shake(0.02))
	you = all[0]
	_places()


func _places() -> void:
	var at := {"raider": town.cells.R.duplicate(), "warden": town.cells.W.duplicate()}
	for s in all:
		var free: Array = at[s.side]
		var c: Vector2i = free.pop_at(_dice.randi() % free.size())
		s.ready_for(GameTown.middle(c) + Vector3(0, 0.05, 0), 0.0 if s.side == "raider" else PI, s.alive() and number > 1)


func start(side: String = "") -> void:
	if side != "":
		first_side = side
	wins = {"raider": 0, "warden": 0}
	losses = {"raider": 0, "warden": 0}
	number = 0
	news.clear()
	_people()
	SndBox.play("select")
	_new_round()


func _new_round() -> void:
	number += 1
	if number == GameData.MATCH.half + 1:                              # the sides change, and everybody begins poor again
		var were := wins.duplicate()
		wins = {"raider": were.warden, "warden": were.raider}
		losses = {"raider": 0, "warden": 0}
		for s in all:
			s.side = "warden" if s.side == "raider" else "raider"
			s.money = GameData.MONEY.start
			s.health = 0
			s.body.queue_free()
			s.body = GameBody.new(s)
			s.add_child(s.body)
		eyes = null
	_places()
	var with := all.filter(func(s: GameSoldier) -> bool: return s.side == "raider")
	charge.carried_by(with[_dice.randi() % with.size()])
	var to := "a" if _dice.randf() < 0.5 else "b"
	var n := 0
	for s: GameSoldier in minds:
		if s.side == "raider":
			minds[s].plan(to)
		else:
			minds[s].plan("a" if n % 2 == 0 else "b")
			n += 1
		_shop(s)
	mode = "buy"
	left = GameData.MATCH.buy
	playing = true
	said = ""
	player.new_round()
	player.shop = not player.control.is_valid()
	TchPad.use("play" if TchPad.on_a_phone() else "off")
	for s in all:
		s.held = true


func may_buy_now(s: GameSoldier) -> bool:
	return mode == "buy" and s.alive()


static func may_buy(s: GameSoldier) -> bool:
	return _me != null and _me.may_buy_now(s)


static func buy(s: GameSoldier, n: int) -> bool:
	if not may_buy(s) or n < 0 or n >= GameData.SHOP.size():
		return false
	var what: String = GameData.SHOP[n]
	var price: int = GameData.ARMOUR_PRICE if what == "armour" else GameData.GUNS[what].price
	if s.money < price or what == "armour" and s.armour >= 100 or what in s.guns:
		if s == you:
			SndBox.play("empty")
		return false
	s.money -= price
	if what == "armour":
		s.armour = 100
	else:
		s.give(what)
	if s == you:
		SndBox.play("loaded")
	return true


## What the others buy: armour and the best they can pay, now and then something else, and with little money nothing, to have more in the next round.
func _shop(s: GameSoldier) -> void:
	if number != 1 and number != GameData.MATCH.half + 1 and s.money < 1900 and s.guns[0] == "":
		return
	if s.guns[0] == "":
		var wish: Array[String] = ["kestrel", "hornet", "bramble"]
		if s.money > 5600 and _dice.randf() < 0.35:
			wish.push_front("heron")
		elif _dice.randf() < 0.2:
			wish.push_front("bramble" if _dice.randf() < 0.5 else "hornet")
		for w in wish:
			if s.money >= GameData.GUNS[w].price and s.money - GameData.GUNS[w].price >= (0 if number == 1 else 100) and GameData.GUNS[w].price > 0 and s.money > 1200:
				s.money -= GameData.GUNS[w].price
				s.give(w)
				break
	if s.money >= GameData.ARMOUR_PRICE and s.armour < 60:
		s.money -= GameData.ARMOUR_PRICE
		s.armour = 100


## Something was to be heard here; how: 1 a shot, less a step.
static func heard(who: GameSoldier, how: float) -> void:
	if _me == null or not is_instance_valid(_me):
		return
	for s: GameSoldier in _me.minds:
		if s.side != who.side and s.global_position.distance_to(who.global_position) < GameData.MIND.hears * how:
			_me.minds[s].hears(who.global_position)


## One of them has seen somebody: the mates near by know it too.
static func call_out(who: GameSoldier, where: Vector3) -> void:
	for s: GameSoldier in _me.minds:
		if s != who and s.side == who.side and s.global_position.distance_to(who.global_position) < 18.0:
			_me.minds[s].hears(where)


func _shot(who: GameSoldier, gun: String, hits: Array) -> void:
	player.seen(who, gun, hits)
	if who == you:
		for h: Dictionary in hits:
			if h.who != null and h.who.side != you.side:
				hud.marked(h.head, not h.who.alive())
				SndBox.play("mark_head" if h.head else "mark", null, 0.0)
				break


func _fell(who: GameSoldier, by: GameSoldier, with: String, head: bool) -> void:
	news.append({"who": who, "by": by, "with": with, "head": head, "t": 6.0})
	if news.size() > 5:
		news.pop_front()
	if charge.carrier == who:
		charge.dropped()


func _alive(side: String) -> int:
	return all.filter(func(s: GameSoldier) -> bool: return s.side == side and s.alive()).size()


func _physics_process(delta: float) -> void:
	_t += delta
	_lamps.rotation.y = eyes.yaw if eyes != null else 0.0
	for n in news:
		n.t -= delta
	news = news.filter(func(n: Dictionary) -> bool: return n.t > 0.0)
	for s: GameSoldier in minds:
		minds[s].think(delta)
	match mode:
		"title", "end":
			if _t > 0.6:
				if Input.is_action_just_pressed("act_jump"):
					start()
				elif mode == "title":
					_title_keys()
		"buy":
			left -= delta
			if left <= 0.0:
				mode = "round"
				left = GameData.MATCH.round
				player.shop = false
				for s in all:
					s.held = false
		"round": _round_step(delta)
		"over":
			left -= delta
			if left <= 0.0:
				_after()
	hud.queue_redraw()


func _title_keys() -> void:
	if Input.is_action_just_pressed("act_left") or Input.is_action_just_pressed("act_right"):
		choose("warden" if first_side == "raider" else "raider")
	elif Input.is_action_just_pressed("act_down"):
		set_comfort(not GameComfort.easy, colours)
	elif Input.is_action_just_pressed("act_up"):
		set_comfort(GameComfort.easy, (colours + 1) % GameComfort.COLOURS.size())


func choose(side: String) -> void:
	first_side = side
	eyes = null
	_people()
	SndBox.play("menu")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION) or not event.pressed:
		return
	if mode == "title" and _t > 0.6:
		match hud.what_is_at(event.position):
			"easy": set_comfort(not GameComfort.easy, colours)
			"colours": set_comfort(GameComfort.easy, (colours + 1) % GameComfort.COLOURS.size())
			"raider": choose("raider")
			"warden": choose("warden")
			_: start()
	elif mode == "end" and _t > 0.6:
		start()
	elif player.shop:
		var what := hud.what_is_at(event.position)
		if what.is_valid_int():
			buy(you, what.to_int())
		elif what == "close":
			player.shop = false


func _round_step(delta: float) -> void:
	left -= delta
	var m: Dictionary = GameData.MATCH
	for s in all:
		if not s.alive():
			continue
		var can := ""
		if s.charge and GameTown.site(s.global_position) != "" and s.is_on_floor():
			can = "plant"
		elif s.side == "warden" and charge.state == "set" and s.global_position.distance_to(charge.place) < 1.7:
			can = "defuse"
		if can != "" and s.want.use:
			s.busy += delta
			if s.busy >= m[can]:
				s.busy = 0.0
				if can == "plant":
					charge.set_down()
					s.money = mini(s.money + GameData.MONEY.plant, GameData.MONEY.most)
					said = GameData.WORDS.planted
					said_small = ""
					_t = 0.0
				else:
					charge.state = "stopped"
					_won("warden", "defused")
					return
		else:
			s.busy = 0.0
		if charge.state == "lies" and s.side == "raider" and s.global_position.distance_to(charge.place) < 1.0:
			charge.carried_by(s)
			if s == you:
				SndBox.play("equip")
	if charge.state == "set":
		if charge.left <= 0.0:
			_blast()
			_won("raider", "blast")
		elif _alive("warden") == 0:
			_won("raider", "down")
	elif _alive("raider") == 0:
		_won("warden", "down")
	elif _alive("warden") == 0:
		_won("raider", "down")
	elif left <= 0.0:
		_won("warden", "time")


func _blast() -> void:
	charge.state = "gone"
	charge.visible = false
	SndBox.play("blast", charge.place)
	player.shake(0.12)
	for i in 3:
		GameBits.burst(self, charge.place + Vector3(0, 0.6, 0), [Color("#ffd27a"), Color("#6b5a48"), Color("#ff8a4a")][i], 40, 9.0 + i * 4.0, 0.22)
	for s in all:
		var far := s.global_position.distance_to(charge.place)
		if far < GameData.MATCH.blast:
			s.hurt(180.0 * (1.0 - far / GameData.MATCH.blast), 0.7, null, "blast")


func _won(side: String, why: String) -> void:
	mode = "over"
	left = GameData.MATCH.over
	_t = 0.0
	wins[side] += 1
	last_winner = side
	last_why = why
	var other := "warden" if side == "raider" else "raider"
	losses[side] = 0
	losses[other] += 1
	for s in all:
		s.busy = 0.0
		s.money = mini(s.money + (GameData.MONEY.win if s.side == side else mini(GameData.MONEY.loss + GameData.MONEY.loss_more * (losses[other] - 1), GameData.MONEY.loss_most)), GameData.MONEY.most)
	said = GameData.WORDS.won if you.side == side else GameData.WORDS.lost
	said_small = "%s   %d : %d" % [GameData.SIDES[side].name, wins[you.side], wins["warden" if you.side == "raider" else "raider"]]
	if number == GameData.MATCH.half:
		said_small += "     " + GameData.WORDS.swap
	SndBox.play("level_up" if you.side == side else "ko")
	round_over.emit(side, why)


func _after() -> void:
	if wins[last_winner] >= GameData.MATCH.win:
		mode = "end"
		_t = 0.0
		playing = false
		said = GameData.WORDS.match_won if you.side == last_winner else GameData.WORDS.match_lost
		TchPad.use("off")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	_new_round()


## Easy mode and the colours for the colour-blind, kept for the next time.
func set_comfort(easy: bool, colours_: int) -> void:
	GameComfort.easy = easy
	colours = colours_
	comfort.colours(colours_)
	var kept := ConfigFile.new()
	kept.set_value("comfort", "easy", easy)
	kept.set_value("comfort", "colours", colours_)
	kept.save(comfort_file)
