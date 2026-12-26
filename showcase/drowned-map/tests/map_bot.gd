class_name MapBot
extends Node
## Plays the game with keys, as a person would: it looks where he stands, what is to be done and who bites, and presses real keys of the keyboard. No rule of the game knows of it.
##   var bot := MapBot.on(game, {"good": true})       good: rolls away, leaps, throws sparks; else it only walks, talks and mashes, falls into water and stands about
##                                    "reads": 200    it reads talks at so many words a minute; else it presses them away
##   bot.log                                          what happened when: [step, what]

const NEAR: float = 60.0

var game: MapGame
var good: bool = true
var slow: bool = false                   # it hardly dares to press
var job: bool = true                     # it also takes the small job
var reads: float = 0.0                   # words a minute
var _box: String = ""
var _boxed: int = 0
var log: Array = []
var steps: int = 0
var press: Dictionary = {}               # action -> steps it is still held
var facts: Dictionary = {"chain": 0, "falls": 0, "deaths": 0, "hurt": 0, "hits": 0, "rolls": 0, "presses": 0}
var _down: Dictionary = {}
var _over_water: int = 0
var _air: int = 0
var _t: int = 0
var _seen: String = ""
var _dice := RandomNumberGenerator.new()
var _hp: int = 0
var _room: String = ""
var _wait: int = 0
var _tries: int = 0                      # steps under a shaving of the map
var _pause: Dictionary = {}
var _duels: CmbDuelBot = null            # against one with a spear it watches, and guards when the blow comes


static func on(g: MapGame, how: Dictionary = {}) -> MapBot:
	var b := MapBot.new()
	b.game = g
	b.good = how.get("good", true)
	b.job = how.get("job", true)
	b.slow = how.get("slow", false)
	b.reads = float(how.get("reads", 0.0))
	b._dice.seed = int(how.get("seed", 4))
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.process_physics_priority = -50
	g.add_child(b)
	return b


func say(what: String) -> void:
	log.append([steps, what])


## A key goes down for so many steps.
func hold(action: String, long: int = 4) -> void:
	press[action] = maxi(press.get(action, 0), long)


## Presses it when it was up long enough, so that each press counts.
func tap(action: String, every: int = 8) -> bool:
	if steps < int(_pause.get(action, 0)) or press.get(action, 0) > 0:
		return false
	hold(action, 3)
	_pause[action] = steps + every
	return true


func _key(action: String, down: bool) -> void:
	if _down.get(action, false) == down:
		return
	_down[action] = down
	facts.presses += int(down)
	var e := InputEventKey.new()
	e.physical_keycode = (MapKeys.keys(action)[0] if action in MapKeys.MOVES else TalScreens.ACTIONS[action][0][0]) as Key
	e.pressed = down
	Input.parse_input_event(e)


func _physics_process(_delta: float) -> void:
	steps += 1
	_think()
	for action: String in press.keys():
		press[action] -= 1
		_key(action, press[action] >= 0)
		if press[action] < 0:
			press.erase(action)


func _exit_tree() -> void:
	for action: String in _down:
		_key(action, false)


func _think() -> void:
	if game.screens.top != null:
		_wait = maxi(_wait, 14)                        # after a talk nobody presses at once
		return _screen(game.screens.top)
	if game.stage == null or game.tale.now.room == "" or game.play == null:
		return
	_count()
	if game.is_quiet() or game.stage.remi.st == "dead" or game._down > 0:
		return
	_t += 1
	if _wait > 0:
		_wait -= 1
		return
	var row := game.play.beats.now()
	var now: String = "%s.%s" % [game.tale.now.room, row.get("id", "free")]
	if now != _seen:
		say(now)
		_seen = now
		if not good:
			_wait = 90                             # it stands and looks
	if game.play.fights or game.stage.scene.crowd.alive().any(func(f: CmbFoe) -> bool: return not f.flies() and absf(f.position.x - _x()) < 900.0):
		return _fight()
	_goes(row)


func _count() -> void:
	var remi := game.stage.remi
	if CmbCounter.current != null:
		facts.chain = maxi(facts.chain, CmbCounter.current.count)
	if remi.hp < _hp and _room == game.tale.now.room:
		facts.hurt += _hp - remi.hp
	_hp = remi.hp
	if game.tale.now.room != _room:
		_room = game.tale.now.room
		say("room " + _room)
	if game.play.wet.left == MapWet.STEPS - 1:
		facts.falls += 1
		say("water %d" % _x())
	if game._down == MapGame.LIES - 1:
		facts.deaths += 1
		say("fell")


func _x() -> float:
	return game.stage.remi.position.x


func _walk(to: float, near: float = NEAR) -> bool:
	var way := to - _x()
	if absf(way) <= near:
		return true
	hold("act_right" if way > 0 else "act_left", 2)
	if good and game.stage.room != "landing":          # there he walks on planks over the water
		_leaps(signf(way))
	return false


## Water ahead: a leap from its edge and one more in the air. The clumsy one walks in.
func _leaps(way: float) -> void:
	var remi := game.stage.remi
	if remi.on_floor:
		_over_water = 0
		if game.stage.is_wet(_x() + way * 80.0) and absf(remi.vel.x) > 3.0:
			hold("act_jump", 18)
			_over_water = 1
	elif _over_water > 0:
		_over_water += 1
		if _over_water == 24:
			hold("act_jump", 16)


# --- screens -----------------------------------------------------------------------------------------------------------------------------------------

func _screen(top: TalScreen) -> void:
	match top.what:
		"title":
			var title := top as MapTitle
			if title.mode == "press":
				if steps % 40 == 39:
					tap("act_jump", 30)
			elif steps % 24 == 0:
				var on := get_viewport().gui_get_focus_owner()
				if on != null and on.get_meta("id", "") in ["new", "slot_1", "hard_3"]:          # and how hard: as it was drawn
					tap("act_attack", 20)
				else:
					tap("act_down", 20)
		"talk":
			if reads > 0.0:
				_reads(top as TalTalkBox)
			elif steps % (34 if good else 70) == 0:
				if not _picks(top as TalTalkBox):
					tap("act_attack", 20)
		"craft":
			var on := get_viewport().gui_get_focus_owner()
			if game.tale.bag.count("reed_scarf") == 0 and not game.tale.now.wears.values().has("reed_scarf") and on != null and steps % 40 == 0 and steps - int(_pause.get("craft", steps)) < 400:
				tap("act_attack", 30)
			elif steps % 40 == 20 and game.tale.now.made.has("reed_scarf") or steps - int(_pause.get("craft", steps)) >= 400:
				tap("act_dash", 30)
			if not _pause.has("craft"):
				_pause["craft"] = steps
		"ask":
			if steps % 30 == 0:
				tap("act_attack", 20)
		_:
			if steps % 40 == 0:
				tap("act_dash", 30)


## Whoever has seen the frost on the net knows the answer to the riddle. True: it is still on the way to that line.
func _picks(box: TalTalkBox) -> bool:
	for i in box.choices.size():
		if str(box.choices[i]) == game.tale.book.t("nerin_first.10"):
			var on := get_viewport().gui_get_focus_owner()
			if on != null and on.get_meta("id", "") != "answer_%d" % i:
				tap("act_down", 6)
				return true
	return false


## As long as a person needs for the words, and a moment to choose.
func _reads(box: TalTalkBox) -> void:
	var now := box.shown + str(box.choices)
	if now != _box:
		_box = now
		_boxed = steps
	var need := 70.0 if not box.choices.is_empty() else 24.0 + box.shown.split(" ").size() * 3600.0 / reads
	if box.whole() and steps - _boxed > need:
		tap("act_attack", 20)


# --- on the way --------------------------------------------------------------------------------------------------------------------------------------

func _goes(row: Dictionary) -> void:
	if row.is_empty() and good and _reaches_up():
		return
	if row.is_empty():
		if job and game.stage.room == "willow_bank" and game.room.thing("old_letter") != null:
			_uses("old_letter")
		elif not (game.stage.room == "landing" and "home" in game.tale.now.flags) and game.stage.room != "tower_roof":
			_walk(game.stage.wide() + 200.0)
		return
	match row.do:
		"reach": _walk(float(row.to) + 40.0, 20.0)
		"swing": _lampions()
		"straw": _strokes()
		"apples": _apples()
		"fly": _over(float(row.to))
		"wave", "duel", "now", "moment": _walk(float(row.get("at", row.get("wakes", _x()))) + 40.0)
		"ask": _asks(row)


## A shaving of the map hangs high: two leaps under it, for some seconds.
func _reaches_up() -> bool:
	var scraps := game.play.scraps
	if scraps.which < 0 or game.stage.room == "ditch" or _tries > 1200:
		_tries = 0 if scraps.which < 0 else _tries
		return false
	_tries += 1
	if absf(scraps.at.x - _x()) > 220.0:
		_walk(scraps.at.x)
		return true
	if game.stage.remi.on_floor:
		_air = 0
		if _walk(scraps.at.x, 40.0) and tap("act_jump", 70):
			hold("act_jump", 18)
		return true
	_air += 1
	if _air == 22:
		hold("act_jump", 18)
	return true


func _asks(row: Dictionary) -> void:
	var tale := game.tale
	match row.id:
		"henna": _uses("henna")
		"people":
			if job and tale.quests.is_in("nets", "new"):
				_uses("dorrit")
			elif not tale.now.heard.has("kesra_first") and good:
				_uses("kesra")
			elif not tale.now.heard.has("odo_first"):
				_uses("odo")
			else:
				_uses("wick")
		"steps", "goes": _uses("odo")
		"road": _walk(20.0, 5.0)
		"mote": _uses("mote")
		"chest": _uses("chest")
		"compass": _uses("odo_compass")
		"asks": _uses(game.stage.row.keeper[0])
		"ice": _uses("cold_water")
		"free", "party", "sail": _uses("odo")
		"letter": _uses("heron_letter")
		"ardith": _uses("ardith")
		"kesra": _uses("kesra")
		"note": _uses("note")
		"riddle", "gives": _uses("nerin")
		"bottle": _uses("river_bottle")
		"lamp":
			if tale.bag.count("old_letter") > 0:
				_uses("post")
			else:
				_uses("first_light")


func _uses(what: String) -> void:
	var thing: TalThing = null
	for t in game.room.things:
		if t.what == what or t.kind == what:
			thing = t
	if thing == null:
		if game.stage.room == "willow_bank":
			_walk(4990.0)
		return
	if _walk(thing.position.x, 45.0) and game.room.nearest(game.stage.remi.position) == thing:       # it reads the slip that says with whom
		tap("act_up", 30)


func _lampions() -> void:
	if game.stage.remi.on_floor:
		if _walk(2205.0 + 50.0 * sin(_t * 0.02), 50.0):
			if tap("act_jump", 50):
				hold("act_jump", 14)
	elif game.stage.remi.vel.y > -6.0:
		tap("act_attack", 16)


## The straw man is hit as every beginner hits: near enough, and again.
func _strokes() -> void:
	if _walk(game.play.straw.position.x - 130.0, 45.0):
		if game.stage.remi.facing < 0:
			hold("act_right", 2)
		tap("act_attack", 14)


func _apples() -> void:
	var remi := game.stage.remi
	if remi.on_floor:
		_air = 0
		if _walk(1900.0, 60.0) and tap("act_jump", 60):
			hold("act_jump", 16)
		return
	_air += 1
	if _air == 20:
		hold("act_jump", 14)
	if _air == (42 if good else 46):
		hold("act_attack", 3)


## Over the ditch: a run, a leap, a second leap, and the stroke held down.
func _over(to: float) -> void:
	var remi := game.stage.remi
	hold("act_right", 2)
	var falls := int(facts.falls)
	if remi.on_floor:
		_air = 0
		if (_x() > 950.0 and _x() < 1060.0 or _x() > 2020.0 and _x() < 2180.0):
			hold("act_jump", 18)
		return
	if _x() < 850.0 or _x() > to:
		return
	_air += 1
	if _air == 22:
		hold("act_jump", 14)
	if _air > 40 and (good or falls >= 2):                 # the clumsy one finds out only after two baths
		hold("act_attack", 2)


# --- fights ------------------------------------------------------------------------------------------------------------------------------------------

func _fight() -> void:
	var remi := game.stage.remi
	var best: CmbFoe = null
	var danger := false
	for f in game.stage.scene.crowd.alive():
		var far := absf(f.position.x - _x())
		if best == null or far < absf(best.position.x - _x()):
			best = f
		danger = danger or f.st in ["warn", "attack"] and far < 330.0 and (f.st == "attack" or f.t > 14)
	if best == null:
		return
	if best is MapEel:
		return _eel(best as MapEel)
	if best.duel != null:
		return _duel(best)
	var way := best.position.x - _x()
	if good and danger and remi.on_floor and _dice.randf() < 0.16 and tap("act_dash", 50):
		hold("act_right" if way > 0 else "act_left", 6)
		facts.rolls += 1
		return
	if absf(way) > 210.0:
		hold("act_right" if way > 0 else "act_left", 2)
		if good and absf(way) < 420.0 and remi.on_floor and _dice.randf() < 0.01:
			tap("act_jump", 60)
	elif signf(way) != remi.facing and _dice.randf() < (0.3 if good else 0.06):
		hold("act_right" if way > 0 else "act_left", 2)
	if absf(way) < 330.0:
		if good and _dice.randf() < 0.012:
			hold("act_up", 8)
		tap("act_attack", 9 if good else _dice.randi_range(7, 16) if not slow else _dice.randi_range(18, 50))
	if good and game.nerin != null and game.nerin.meter > 60.0 and _dice.randf() < 0.02:
		hold("act_special", 5)
		hold("act_dash", 3)
		return
	if good and "mote" in game.tale.now.flags and _dice.randf() < 0.02:
		tap("act_shoot", 40)


## Rules of a person who has understood the lesson; the clumsy one errs in nearly every second blow. What it wants goes through the same keys.
func _duel(foe: CmbFoe) -> void:
	if _duels == null or not is_instance_valid(_duels.foe) or _duels.foe != foe:
		_duels = CmbDuelBot.new(game.stage.scene, foe, "duel", _dice.randi() % 1000)
		_duels.slips = 0.12 if good else 0.45 if not slow else 0.5
	var bits := _duels.bits()
	for one: Array in [[ActInput.LEFT, "act_left"], [ActInput.RIGHT, "act_right"], [ActInput.JUMP, "act_jump"], [ActInput.ATTACK, "act_attack"], [ActInput.DASH, "act_dash"], [CmbGuard.BIT, "act_guard"]]:
		if bits & int(one[0]):
			hold(one[1], 1)


## Rings under his feet: a step aside. Then it stands there, and he strikes. The clumsy one sees them only now and then.
func _eel(e: MapEel) -> void:
	var way := e.position.x - _x()
	if e.st == "warn" or e.st == "attack":
		if absf(way) < 190.0 and (good or (e.get_instance_id() / 64 + e.steps / 200) % 3 == 0):
			hold("act_left" if way > 0 and _x() > game.play.lock.x + 260.0 or _x() > game.play.lock.y - 260.0 else "act_right", 3)
		return
	if e.out > 0.5:
		if absf(way) > 200.0:
			hold("act_right" if way > 0 else "act_left", 2)
		elif signf(way) != game.stage.remi.facing:
			hold("act_right" if way > 0 else "act_left", 2)
		else:
			tap("act_attack", 9 if good else 14)
		return
	var other := CmbFoe.all.filter(func(f: CmbFoe) -> bool: return not f is MapEel and f.st != "dead" and absf(f.position.x - _x()) < 260.0)
	if not other.is_empty():
		var to: float = other[0].position.x - _x()
		if signf(to) != game.stage.remi.facing:
			hold("act_right" if to > 0 else "act_left", 2)
		tap("act_attack", 10)
	elif not RemiAir.waters.any(func(r: Rect2) -> bool: return _x() > r.position.x + 150.0 and _x() < r.end.x - 150.0):
		hold("act_right" if game.play.lock.x + game.play.lock.y > _x() * 2.0 else "act_left", 2)          # over solid ground it never comes
