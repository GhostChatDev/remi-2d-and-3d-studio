class_name GameHero
extends ActHero
## The hero: moves and fights by GameData (rules in kit/action), here with its sounds. The picture is GameHeroLook.
## Everything that begins with look_ is for the motion viewer: it plays a move by its name and asks where blade, hand and feet are.

const TURN_STEPS: int = 6
var look: GameHeroLook
var turn_t: int = 0              # steps left of the skid after turning around at speed
var _way: int = 1
var _foot: int = 0


func _init() -> void:
	super()
	feel = GameData.feel()
	hp = feel.max_hp
	look = GameHeroLook.new()
	add_child(look.behind)
	set_skin(look)
	add_child(look.swing)
	add_to_group("look")
	jumped.connect(func(kind: String) -> void:
		SndBox.play("jump", position)
		look.squash(0.78, 1.28)
		if kind == "wall":
			ActJuice.dust(position + Vector2(-facing * 6, -10), facing))
	landed.connect(func(speed: float) -> void:
		SndBox.play("land", position)
		look.squash(1.0 + 0.09 * speed, 1.0 - 0.08 * speed))
	dashed.connect(func(_kind: String) -> void:
		SndBox.play("dash", position)
		look.squash(1.3, 0.8))
	attacked.connect(func(_move: String) -> void: SndBox.play("whoosh", position))
	connected_hit.connect(func(move: String, result: String) -> void:
		if result == "hit":
			SndBox.play("slash", position)
			SndBox.play(ActWeight.sound(feel.attacks[move].weight), position))
	was_hurt.connect(func(_damage: int) -> void: SndBox.play("hurt", position))


func _step() -> void:
	super()
	turn_t = maxi(turn_t - 1, 0)
	if facing != _way:
		_way = facing
		if on_floor and st == "stand" and absf(vel.x) > 0.8:
			turn_t = TURN_STEPS
			ActJuice.dust(position, facing)
			SndBox.play("step", position)
	var foot := int(walked / (stride() * 0.5))
	if foot != _foot and st == "stand":
		SndBox.play("step", position, 0.15)
		if absf(vel.x) > feel.run_speed * 0.9:
			ActJuice.dust(position - Vector2(facing * 4, 0), -facing * 0.5)
	_foot = foot


## px of two steps of the run; the feet of the picture stand still on the ground because they use the same number.
func stride() -> float:
	return feel.run_speed * 22.0


func state() -> Dictionary:
	return super().merged({"turn": float(turn_t) / TURN_STEPS, "speed": vel, "carry": carry, "floor": on_floor, "stride": stride()}, true)


# ---- For the motion viewer (kit/look): moves that play by their names. The game itself needs nothing below this line.

## What it can play besides the blows of GameData: move -> [[steps, buttons], ...].
const SHOWN: Dictionary = {
	"idle": [[60, 0]], "run": [[60, ActInput.RIGHT]], "turn": [[20, ActInput.RIGHT], [20, ActInput.LEFT]], "jump": [[2, 0], [40, ActInput.JUMP]], "run_jump": [[16, ActInput.RIGHT], [44, ActInput.RIGHT | ActInput.JUMP]],
	"dash": [[2, 0], [30, ActInput.DASH]],
}
## The buttons of the blows in "specials" of GameData.HERO.
const SPECIAL: Dictionary = {
	"up": [[2, 0], [3, ActInput.UP | ActInput.ATTACK]], "crouch": [[2, 0], [3, ActInput.DOWN | ActInput.ATTACK]], "dash": [[2, 0], [6, ActInput.DASH], [3, ActInput.ATTACK]],
	"air_up": [[2, 0], [14, ActInput.JUMP], [3, ActInput.JUMP | ActInput.UP | ActInput.ATTACK]], "air_down": [[2, 0], [14, ActInput.JUMP], [3, ActInput.JUMP | ActInput.DOWN | ActInput.ATTACK]],
}

var _to_press: Array = []        # by look_play: [[steps, buttons], ...]
var _last_blow: int = -1         # by look_play: it cuts until this blow of the chain has begun


## "combo" is the whole chain, "air" the whole chain in the air; every blow also has its own name.
func look_moves() -> Array[String]:
	var out: Array[String] = []
	for move: String in SHOWN.keys() + ["combo", "air"] + feel.chain + feel.air_chain + feel.specials.values():
		if not move in out:
			out.append(move)
	return out


## Presses the buttons of that move by itself, from now on. A blow plays alone, whatever its place in the chain.
func look_play(move: String) -> void:
	var up := move == "air" or (move in feel.air_chain and not move in feel.chain)
	var chain := feel.air_chain if up else feel.chain
	var special: Variant = null if move in chain else feel.specials.find_key(move)
	_to_press = (SPECIAL[special] if special != null else SHOWN.get(move, [[2, 0], [16, ActInput.JUMP]] if up else [[2, 0]])).duplicate(true)
	_last_blow = -1
	if special == null and not move in SHOWN:
		chain_i = maxi(chain.find(move), 0)
		chain_left = 60
		_last_blow = chain_i if move in chain else chain.size() - 1
	control = _pressed.bind(up)


func _pressed(up: bool) -> int:
	while not _to_press.is_empty():
		_to_press[0][0] -= 1
		if _to_press[0][0] >= 0:
			return _to_press[0][1]
		_to_press.pop_front()
	if chain_i > _last_blow or up == on_floor:
		_last_blow = -1
		return 0
	return ActInput.ATTACK if steps % 6 < 2 else 0


## The film goes on: buttons are still to come, or the hero is not back on its feet.
func look_busy() -> bool:
	return not _to_press.is_empty() or _last_blow >= 0 or st != "stand" or land_t > 0


func look_points() -> Dictionary:
	return look.points()


func look_body() -> CanvasItem:
	return look


func look_smear() -> CanvasItem:
	return look.swing
