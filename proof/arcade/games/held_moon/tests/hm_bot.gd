class_name HmBot
extends RefCounted
## Plays The Held Moon with the buttons of a player. "good" knows the whole song, "mash" hammers without looking, "slow" first does nothing for
## ten seconds, "none" never does anything.      HmBot.play(game, "good")

const L: int = ActInput.LEFT
const R: int = ActInput.RIGHT
const U: int = ActInput.UP
const J: int = ActInput.JUMP
const A: int = ActInput.ATTACK
const GAP: Vector2i = HmThings.PLACE.GAP

var game: HmGame
var kind: String
var n: int = 0
var _dice := RandomNumberGenerator.new()
var _bits: int = 0
var _hold: int = 0


static func play(of: HmGame, how: String = "good", seed_: int = 1) -> void:
	var bot := HmBot.new(of, how, seed_)
	of.set_meta("bot", bot)                # a Callable alone does not keep it alive
	of.source = bot.think


func _init(of: HmGame, how: String = "good", seed_: int = 1) -> void:
	game = of
	kind = how
	_dice.seed = seed_


func think() -> int:
	n += 1
	match kind:
		"none": return 0
		"mash": return _mash()
		"slow":
			if game.steps < game.marks.get("free", 99999) + 600:
				return 0
	return _good()


func _mash() -> int:
	if n % 5 == 0:
		_bits = [A, A, A, J, A | L, A | R, R, L, U | A, ActInput.DASH, 0, ActInput.DOWN | A][_dice.randi() % 12]
		if game.beat in ["calm", "run"] and _dice.randf() < 0.6:
			_bits |= R
	return _bits if n % 5 < 3 else 0


func _good() -> int:
	var h := game.hero
	if game.beat in ["calm", "run"]:
		return _runs(h)
	var foe := _nearest(h)
	if foe == null:
		if game.beat == "free" or game.beat == "silence":
			return _toward(h, 1000.0 if game.beat == "silence" else 1080.0, 12)
		return 0
	if h.st == "stand" and _threat(h):         # under the fist and through: a dash
		return ActInput.DASH if n % 4 < 2 else 0
	var way := R if foe.position.x > h.position.x else L
	var far := absf(foe.position.x - h.position.x)
	if h.attack != null and h.attack.name == "lift" and h.connected:
		return J
	if not h.on_floor:
		return (A if n % 4 < 2 else 0) | J
	if far > 84.0:
		return way
	var up := U if game.clock.hours == 7 else 0
	return (A if n % 4 < 2 else 0) | up | (way if h.facing != (1 if way == R else -1) else 0)


## A fist is about to fall on her from behind, or from one she can no longer stop.
func _threat(h: ActHero) -> bool:
	return game.porters.any(func(p: HmPorter) -> bool: return is_instance_valid(p) and p.awake() and p.st == "warn" and p.t > 26 and absf(p.position.x - h.position.x) < 90.0)


func _nearest(h: ActHero) -> HmPorter:
	var best: HmPorter = null
	for p in game.porters:
		if is_instance_valid(p) and p.awake() and (best == null or absf(p.position.x - h.position.x) < absf(best.position.x - h.position.x)):
			best = p
	return best


func _toward(h: ActHero, x: float, near: float) -> int:
	return 0 if absf(h.position.x - x) < near else (R if h.position.x < x else L)


## Along the capitals: a jump from each, so that she comes down on the next.
func _runs(h: ActHero) -> int:
	if not game.things.opened and h.position.x > 1100:
		return 0
	if not h.on_floor:
		return R | (J if h.vel.y < 0.0 else 0)
	var edge := GAP.x if h.position.x < GAP.x else 99999
	for c: Dictionary in game.things.capitals:
		if h.position.x > c.block.position.x - 14 and h.position.x < c.block.position.x + HmThings.WIDE + 14:
			edge = int(c.block.position.x) + HmThings.WIDE
	return R | (J if h.position.x >= edge - 24 and h.position.x < GAP.y else 0) | (J if h.position.y > HmThings.WATER - 4 and n % 40 < 20 else 0)
