class_name CmbGuard
extends RefCounted
## Block and repel for a hero, the rules only. One button: tapped at the last moment the blow springs off, held too early it is a block, too late it is a hit.
##   hero.guards(CmbDuel.learn("res://data/duel.json").guard)          a CmbHero without this is the hero of before
##   CmbGuard.way = "story"      "duel", "journey", "story": time to repel, damage, how fast foes strike in a row. Never the poses
##   hero.control = CmbGuard.read        ActInput.read() and the button; a game that packs its own bits adds CmbGuard.bit()
## The button is the bit 1024, the first that ActInput leaves free: keys E and U, left trigger of the controller, "LT" of kit touch.
##
## For the picture, state() of the hero says while he does it:
##   clip   "guard" (held), "repel", "guard_hit" (a block took a blow), "guard_break" (sits), "final_stroke", "stand_on" (on the weapon of a thrust), "fallen",
##          and "head_kick" for some steps of "air"       step, t   how far it is, in steps and 0 to 1
##   side   "high", "middle", "low", "back" (he turned round for it), "air"      chain  1, 2, 3 ...     last  true: the end of a row, the arm goes wide
##   at     Vector2 of the world: there wood meets blade, never before his face        push  the way the blow goes        weight  1 to 4
##   turned true: he turned round with the press       balance  0 to 1       contact  the step of the final stroke that lands

const BIT: int = 1024
const ACTION: String = "act_guard"
const KEYS: Array[Key] = [KEY_E, KEY_U]
const STATES: Array[String] = ["guard", "repel", "guard_hit", "guard_break", "final_stroke", "stand_on", "fallen"]
const FROM: Array[String] = ["stand", "crouch", "air", "spin", "whirligig", "stand_on"]     # where the button answers in the very next step; blows and roll: may()
const USUAL: Dictionary = {
	"window": [10, 7, 4, 0], "whole_after": 30, "chain_waits": 80, "through": 0.25,
	"holds": 1.6, "repel_steps": 14, "last_steps": 24, "hit_steps": 14, "sits": 30, "freeze": 5, "last_freeze": 8,
	"back_repel": 0.07, "back_block": 0.22, "lift": 0.32, "step_in": 15, "lets_in": 4,
	"balance": {"most": 100, "back": 20, "waits": 40, "low": 0.5},
	"takes": {"block": [0, 14, 22, 36, 48], "hit": [0, 8, 12, 20, 26], "repel": 3},
	"final": {"reach": 1.7, "contact": 14, "long": 44, "stands": 0.62, "freeze": 16, "slow": 26},
	"places": {"high": [0.36, 1.02], "middle": [0.47, 0.60], "low": [0.45, 0.24], "back": [0.46, 0.62], "air": [0.45, 0.50]},
	"ways": {"duel": {"window": 1.0, "damage": 1.0, "pace": 1.0}, "journey": {"window": 1.6, "damage": 0.75, "pace": 1.15}, "story": {"window": 2.4, "damage": 0.35, "pace": 1.35}},
	"fallen": 84, "wakes_with": 0.5,
}
const OTHER_SIDE: Dictionary = {"high": "middle", "middle": "low", "low": "high"}

static var way: String = "duel"

var hero: CmbHero
var n: Dictionary = USUAL
var balance: CmbBalance
var chain: int = 0
var chain_left: int = 0
var side: String = "middle"
var at: Vector2 = Vector2.ZERO
var last: bool = false
var turned: bool = false
var wakes: int = 0                     # so often he gets up again where he fell; a lamp by the way makes it whole
var answers: CmbAnswers
var _lifts: int = 0                    # repels in the air since he stood
var kick_left: int = 0                 # steps of the picture "head_kick"
var _open: int = 0                     # steps in which a repel still catches
var _many: int = 0                     # presses without a rest between them
var _since: int = 9999
var _push: Vector2 = Vector2.LEFT
var _weight: int = 2


# --- the button ------------------------------------------------------------------------------------------------------------------------------------

static func setup() -> void:
	if InputMap.has_action(ACTION):
		return
	InputMap.add_action(ACTION, ActInput.DEADZONE)
	for key in KEYS:
		var k := InputEventKey.new()
		k.physical_keycode = key
		InputMap.action_add_event(ACTION, k)
	var a := InputEventJoypadMotion.new()
	a.device = -1
	a.axis = JOY_AXIS_TRIGGER_LEFT
	a.axis_value = 1.0
	InputMap.action_add_event(ACTION, a)


static func bit() -> int:
	setup()
	return BIT if Input.is_action_pressed(ACTION) or Input.is_action_just_pressed(ACTION) else 0


static func read() -> int:
	return ActInput.read() | bit()


## "window", "damage" or "pace" of the way he plays now.
static func by_way(word: String, numbers: Dictionary = USUAL) -> float:
	return float((numbers.ways as Dictionary).get(way, USUAL.ways.duel).get(word, 1.0))


# --- every step ------------------------------------------------------------------------------------------------------------------------------------

static func of(who: CmbHero, numbers: Dictionary = {}) -> CmbGuard:
	var g := CmbGuard.new()
	g.hero = who
	g.answers = CmbAnswers.new(who)
	g.n = USUAL.duplicate(true)
	for word: String in numbers:
		if g.n.get(word) is Dictionary and numbers[word] is Dictionary:
			(g.n[word] as Dictionary).merge(numbers[word], true)
		else:
			g.n[word] = numbers[word]
	g.balance = CmbBalance.make(g.n.balance)
	return g


func step() -> void:
	_open = maxi(_open - 1, 0)
	_since += 1
	if hero.on_floor:
		_lifts = 0
	kick_left = maxi(kick_left - 1, 0)
	chain_left = maxi(chain_left - 1, 0)
	if chain_left == 0:
		chain = 0
	balance.step(float(hero.hp) / hero.feel.max_hp, float(n.holds) if hero.st == "guard" else 1.0)


func held() -> bool:
	return hero.held & BIT != 0


## Everything that this button and the great answers begin. True: he does it now, and nothing else in this step.
func tries() -> bool:
	if hero.buf.get(ActInput.JUMP, 0) > 0 and answers.kicks_head():
		return true
	if hero.buf.get(ActInput.ATTACK, 0) > 0 and answers.ends():
		return true
	if hero.buf.get(BIT, 0) > 0 and may():
		begins()
		return true
	if held() and hero.st in ["stand", "crouch"] and hero.buf[ActInput.ATTACK] <= 0 and hero.buf[ActInput.JUMP] <= 0 and hero.buf[ActInput.DASH] <= 0:
		turned = false                     # still held after a stroke, a roll or a hit: up again, but only a new press repels
		if hero.stick.x != 0:
			hero.facing = hero.stick.x
		hero.go("guard")
		return true
	return false


## Out of nearly everything, also out of his own strokes; only in the first steps of the contact he can't, and the press waits for them.
func may() -> bool:
	match hero.st:
		"guard", "repel": return true
		"guard_hit": return hero.t >= 2
		"attack":
			var a := hero.attack
			return hero.t < a.startup and a.slam <= 0.0 or hero.t >= a.startup + mini(a.active, int(n.lets_in)) and (a.slam <= 0.0 or hero.on_floor)
		"roll": return hero.t >= int(hero.list.time("roll_out")) and hero.can_stand()
	return hero.st in FROM


func begins() -> void:
	_many = _many + 1 if _since < int(n.whole_after) else 1
	_since = 0
	var row: Array = n.window
	_open = roundi(float(row[mini(_many, row.size()) - 1]) * by_way("window", n))
	hero.press(BIT)
	hero.press(ActInput.ATTACK)            # what he pressed before is over
	hero.forgets()
	turned = _faces()
	hero.go("guard")


## The stick turns him. Without it he turns to the one who strikes, if that one stands behind him and nobody strikes in front.
func _faces() -> bool:
	var was := hero.facing
	if hero.stick.x != 0:
		hero.facing = hero.stick.x
	else:
		var there := [false, false]
		for f: CmbFoe in CmbFoe.all:
			if f.st in ["warn", "attack"] and absf(f.position.x - hero.position.x) < 2.0 * hero.feel.size.y:
				there[int((f.position.x - hero.position.x) * was >= 0.0)] = true
		if there[0] and not there[1]:
			hero.facing = -was
	return hero.facing != was


## The steps of his own states. False: that is none of them.
func does() -> bool:
	match hero.st:
		"guard":
			_stands()
			if hero.t >= int(n.window[0]) - 1 and _open <= 0 and not held():
				over()
		"repel":
			_stands()
			if hero.t >= int(n.last_steps if last else n.repel_steps):
				_on()
		"guard_hit":
			_stands()
			if hero.t >= int(n.hit_steps):
				_on()
		"guard_break":
			_stands()
			if hero.t >= int(n.sits):
				balance.mend()
				over()
		"stand_on":
			_stands()
			if hero.t >= 26:
				over()
		"fallen":
			_stands()
			if hero.t >= int(n.fallen):
				hero.hp = maxi(roundi(hero.feel.max_hp * float(n.wakes_with)), 1)
				hero.hurt.safe = 90
				balance.mend()
				hero.woke.emit()
				hero.go("up" if hero.feel.table.has("up") else "stand")
		"final_stroke": answers.final()
		_: return false
	return true


func _on() -> void:
	if held():
		hero.go("guard")
	else:
		over()


func over() -> void:
	hero.go("stand" if hero.on_floor else "air")


## He slides out what pushed him; in the air he falls on and steers a little.
func _stands() -> void:
	var h := float(hero.feel.size.y)
	if hero.on_floor:
		hero.vel = Vector2(move_toward(hero.vel.x, 0.0, 0.0045 * h), 0.0)
	else:
		hero.steers_in_the_air()
	hero.move(hero.vel)


# --- what comes in ---------------------------------------------------------------------------------------------------------------------------------

func is_up() -> bool:
	return hero.st == "guard" or hero.st in ["repel", "guard_hit"] and (held() or _open > 0)


## A blow goes the way he looks: it comes from behind.
func from_behind(hit: Dictionary) -> bool:
	return int(hit.get("dir", 0)) == hero.facing


## What becomes of this blow: "repel", "block", "miss", or "": it is none of this guard's business and hits him.
func meets(hit: Dictionary) -> String:
	if hero.st in ["final_stroke", "fallen"]:
		return "miss"
	if hit.get("kind", "") in ["spikes", "touch"]:
		return ""
	var danger: String = hit.get("danger", "")
	if danger == "thrust" and answers.steps_in(hit):
		return "repel"
	if not is_up() or from_behind(hit):
		return ""
	if hit.get("pierces_guard", false) and danger != "thrust":        # sweeps, bites and stamps go through
		return ""
	if _open > 0:
		_repels(hit)
		return "repel"
	return "" if danger == "thrust" else _blocks(hit)


## The damage by the way he plays. A teacher's blow (`spares`) never beats him.
func softened(hit: Dictionary) -> Dictionary:
	var much := ceili(float(hit.get("damage", 1)) * by_way("damage", n)) if hit.get("kind", "") != "spikes" else int(hit.get("damage", 1))
	if hit.get("spares", false):
		much = mini(much, hero.hp - 1)
	return hit.merged({"damage": much}, true)


func _repels(hit: Dictionary) -> void:
	var h := float(hero.feel.size.y)
	_many = 0
	chain += 1
	chain_left = int(n.chain_waits)
	last = hit.get("last", hit.get("kind", "") != "shot")
	_feels(hit)
	side = _side_of(hit)
	at = _where(hit)
	balance.add(float(n.takes.repel), false)
	var up := not hero.on_floor
	hero.go("repel")
	hero.vel = Vector2(_push.x * sqrt(2.0 * float(n.back_repel) * 0.0045) * h, 0.0)
	if up:
		_lifts += 1
		if _lifts == 1:                          # once until he stands again: nobody hangs over a foe for a whole duel
			hero.vel.y = -CmbAttack.speed_for(float(n.lift) * h, hero.feel.gravity())
			hero.air_again()
	ActStep.freeze(int(n.last_freeze if last and chain > 1 else n.freeze))
	ActJuice.push(_push * 1.4)
	var from: Variant = hit.get("from")
	if hit.get("kind", "") == "shot":
		_sends_home(from)
	elif is_instance_valid(from) and from is CmbFoe:
		(from as CmbFoe).was_repelled(hit, chain)
	hero.repelled.emit(hit, chain, at)


func _blocks(hit: Dictionary) -> String:
	chain = 0
	_feels(hit)
	last = false
	side = _side_of(hit)
	at = _where(hit)
	var lost := ceili(float(hit.get("damage", 1)) * float(n.through))
	if not hero.god:
		hero.hp = maxi(hero.hp - lost, mini(hero.hp, 1))
	hero.go("guard_hit")
	hero.vel.x = _push.x * sqrt(2.0 * float(n.back_block) * 0.0045) * hero.feel.size.y
	hero.guarded.emit(hit)
	if balance.add(float(n.takes.block[_weight])):
		_breaks()
	return "block"


## A blow that hit him also shakes him.
func was_hit(hit: Dictionary) -> void:
	chain = 0
	_open = 0
	balance.add(float(n.takes.hit[ActWeight.of(hit.get("weight", 1))]), false)


func _breaks() -> void:
	hero.go("guard_break")
	_open = 0
	hero.guard_broke.emit()


func _feels(hit: Dictionary) -> void:
	_weight = ActWeight.of(hit.get("weight", 1))
	_push = Vector2(-hero.facing, 0.0)


## The way of the blow; the same twice in a row is shown another way, so that a chain is a dance.
func _side_of(hit: Dictionary) -> String:
	if not hero.on_floor:
		return "air"
	if turned and hero.t < int(n.window[0]):
		return "back"
	var found: String = hit.get("side", "")
	if found == "":
		var high := (hero.position.y - (hit.get("at", hero.middle()) as Vector2).y) / hero.feel.size.y
		found = "high" if high > 0.66 else "low" if high < 0.3 else "middle"
		if chain > 1 and found == side:
			found = OTHER_SIDE.get(found, "middle")
	return found


## Before him at the height of the blow; never before his face, and never behind the one who strikes.
func _where(hit: Dictionary) -> Vector2:
	var p: Array = n.places.get(side, n.places.middle)
	var far := float(p[0]) * hero.feel.size.y
	var from: Variant = hit.get("from")
	if is_instance_valid(from) and from is ActBody and hit.get("kind", "") != "shot":
		far = clampf(absf(from.position.x - hero.position.x) - from.size.x * 0.25, 0.3 * hero.feel.size.y, far)
	return hero.position + Vector2(hero.facing * far, -float(p[1]) * hero.feel.size.y)


## A shot goes back to the one who shot, and hits him as hard.
func _sends_home(from: Variant) -> void:
	var shots := ActShots.current
	if shots == null:
		return
	for s in shots.list:
		if s.team != ActBox.HERO and s.life > 0 and (s.at as Vector2).distance_to(at) < 0.8 * hero.feel.size.y:
			var to := (from as ActBody).middle() if is_instance_valid(from) and from is ActBody else at - (s.v as Vector2) * 100.0
			var back := s.duplicate()
			for word: String in ["team", "at", "v", "done", "pull", "turn", "life", "age"]:
				back.erase(word)
			back.merge({"owner": hero, "colour": ActShots.COLOURS[ActBox.HERO], "damage": int(s.damage) * 2}, true)
			s.life = 0
			shots.fire(ActBox.HERO, at, at.direction_to(to) * maxf((s.v as Vector2).length() * 1.5, 0.02 * hero.feel.size.y), back)
			return


# --- for the picture -------------------------------------------------------------------------------------------------------------------------------

func shown(s: Dictionary) -> void:
	s["balance"] = balance.part()
	if kick_left > 0 and hero.st == "air":
		s.merge({"clip": "head_kick" if hero.shows("head_kick") else s.clip, "phase": "active", "t": 1.0 - kick_left / 14.0, "step": 14 - kick_left, "at": at}, true)
	if not hero.st in STATES:
		return
	var long: int = {"guard": int(n.window[0]), "repel": int(n.last_steps if last else n.repel_steps), "guard_hit": int(n.hit_steps), "guard_break": int(n.sits), "final_stroke": int(n.final.long), "stand_on": 26, "fallen": int(n.fallen)}[hero.st]
	var clip := hero.st if hero.shows(hero.st) else {"final_stroke": "sword_final", "guard_break": "hit_low", "fallen": "knockdown", "stand_on": "land"}.get(hero.st, "block_high") as String
	s.merge({"clip": clip, "phase": "active", "t": clampf(float(hero.t) / long, 0.0, 1.0), "step": hero.t, "side": side if hero.st != "guard" else "middle" if hero.on_floor else "air", "chain": chain, "last": last, "at": at, "push": _push,
		"weight": _weight, "turned": turned, "contact": int(n.final.contact), "attack": ""}, true)
