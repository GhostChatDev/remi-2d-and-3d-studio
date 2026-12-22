class_name GameHero
extends ActHero
## The hero: moves and fights by GameData (rules in kit/action), here with its sounds. The picture is GameHeroLook.
## look_moves(), look_play(), look_points() and look_body() are for the film tool and the motion viewer.

const TURN_STEPS: int = 6
## move -> [[steps, buttons], ...] for look_play. Below: the same for the blows in "specials" of GameData.HERO, by their button.
const SHOWN: Dictionary = {
	"idle": [[60, 0]], "run": [[60, ActInput.RIGHT]], "turn": [[20, ActInput.RIGHT], [20, ActInput.LEFT]], "jump": [[14, 0], [40, ActInput.JUMP]], "run_jump": [[16, ActInput.RIGHT], [44, ActInput.RIGHT | ActInput.JUMP]],
	"dash": [[8, 0], [30, ActInput.DASH]], "combo": [[8, 0], [2, ActInput.ATTACK], [12, 0], [2, ActInput.ATTACK], [12, 0], [2, ActInput.ATTACK], [40, 0]],
	"air": [[4, 0], [16, ActInput.JUMP], [2, ActInput.JUMP | ActInput.ATTACK], [10, 0], [2, ActInput.ATTACK], [30, 0]],
}
const SPECIAL: Dictionary = {
	"up": [[8, 0], [3, ActInput.UP | ActInput.ATTACK], [49, 0]], "crouch": [[8, 0], [3, ActInput.DOWN | ActInput.ATTACK], [49, 0]],
	"dash": [[8, 0], [6, ActInput.DASH], [3, ActInput.ATTACK], [43, 0]],
	"air_up": [[4, 0], [14, ActInput.JUMP], [3, ActInput.JUMP | ActInput.UP | ActInput.ATTACK], [39, 0]], "air_down": [[4, 0], [14, ActInput.JUMP], [3, ActInput.JUMP | ActInput.DOWN | ActInput.ATTACK], [39, 0]],
}

var look: GameHeroLook
var turn_t: int = 0              # steps left of the skid after turning around at speed
var _way: int = 1
var _foot: int = 0


func _init() -> void:
	super()
	feel = GameData.feel()
	hp = feel.max_hp
	look = GameHeroLook.new()
	set_skin(look)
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
			SndBox.play(GameData.HIT_SOUNDS.get(move, "hit_mid"), position))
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


func look_moves() -> Array[String]:
	var out: Array[String] = []
	out.assign(SHOWN.keys() + feel.specials.values())
	return out


## Presses the buttons of that move by itself, from now on.
func look_play(move: String) -> void:
	var plan: Array = SHOWN[move] if move in SHOWN else SPECIAL[feel.specials.find_key(move)]
	var at := [0]
	control = func() -> int:
		var left: int = at[0]
		at[0] += 1
		for part: Array in plan:
			if left < part[0]:
				return part[1]
			left -= part[0]
		return 0


func look_points() -> Dictionary:
	return look.points()


func look_body() -> CanvasItem:
	return look
