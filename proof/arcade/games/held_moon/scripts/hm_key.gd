class_name HmKey
extends RefCounted
## The end: her blade is the key of the drowned city. She plants it, and with each turn she vaults round it: light runs over the lake, the far
## hand goes on, windows light up, and the moon comes down one notch nearer, until at twelve it stands behind the dial.

const TURNS: int = 4
const PLANT: int = 14                  # steps to plant the blade
const HIT: int = 12                    # step of a turn in which she comes down on the other side
const SOON: int = 26                   # steps from turn to turn at least, for one who presses
const LATE: int = 50                   # and at most: then it turns by itself, on the next beat
const HOME: int = HmThings.KEY_X - 82  # left edge of the picture at the end
const LOCK: int = 4                    # px the point of the blade is in the floor
const PIVOT: int = HOME + 337          # x from which the moon hangs then: behind the dial
const WIDE: float = 40.0               # degrees it is away in the beginning
const NOTCH: Array[float] = [1.0, 0.62, 0.40, 0.19, 0.0]      # of that, after each turn
const RINGS: Array[String] = ["94c5a6", "eebf7e", "fffdf0"]
const CLICK: String = "on_metal_2 +4 x%.2f | crack_2 +2 | thud_3 +3 | grind +2 @1"
const LAST: String = "crack_4 +5 | body_4 +4 | on_metal_2 +8 x0.5 | thud_4 +5 | rubble -4 @3"

var game: HmGame
var turns: int = 0
var since: int = 999                   # steps of the turn that runs


func _init(of: HmGame) -> void:
	game = of


## Long before she is there: the moon goes where the end needs it, while nobody sees it.
func call_moon() -> void:
	var l := game.room.light
	l.data.merge({"pivot": [PIVOT, l.data.pivot[1]], "home": HOME, "turn": WIDE}, true)
	l.swing = NOTCH[0]
	game.swing_v = 0.0


func has_moon() -> bool:
	return game.room.light.data.pivot[0] == PIVOT


## In every step of the beat. True: it is done, the hand stands at twelve.
func step(t: int, pressed: int) -> bool:
	if t == 0:
		game.hero.vel = Vector2.ZERO
		game.camera.compose(Vector2(HmThings.KEY_X, HmThings.FLOOR), Vector2(0.17, 0.85), 80)
	since += 1
	if t <= PLANT:
		_show("startup", t / float(PLANT), 1)
		if t == PLANT:
			since = HIT
			SndLayers.play("click", {}, game.hero.position, {"click": CLICK % 0.7})
			_light(0.5)
	elif since >= SOON and turns < TURNS and (pressed != 0 or (since > (LATE if turns > 0 else SOON) and SndBand.to_beat(HIT) == 0)):
		since = 0
	if t > PLANT:
		_vault()
	return turns == TURNS and since == HIT


## One turn: she kicks off, hangs on the hilt with both feet in the air while it turns under her, and comes down on the other side.
func _vault() -> void:
	var side := 1 if turns % 2 == 0 else -1
	if since < 3:
		_show("recovery", 0.4 + since * 0.05, side)
	elif since < HIT:
		var k := (since - 3) / float(HIT - 3)
		_show("active", 0.05 + 0.5 * k, side if k < 0.5 else -side)
	elif since == HIT:
		turns += 1
		_show("recovery", 0.0, -side)
		_click()
	else:
		_show("recovery", minf(0.34, (since - HIT) / 60.0), side)


## Which picture of her, and on which side of the blade; the point of the blade stands in the lock all the time.
func _show(phase: String, t: float, side: int) -> void:
	var h := game.hero
	h.act = {"clip": "sword_down", "phase": phase, "t": t, "facing": side}
	var tip: Vector2 = h.skin.points_of(h.state()).tip - h.position
	h.position.x = HmThings.KEY_X - roundi(tip.x)
	h.skin.position.y = LOCK - roundi(tip.y) if phase == "active" else 0
	h.show_picture()                       # she was drawn already in this step, somewhere else


func _click() -> void:
	game.dial.turned = turns / float(TURNS)
	var at := Vector2(HmThings.KEY_X, HmThings.FLOOR)
	if turns < TURNS:
		SndBand.note(turns * 3, 3)
		SndLayers.play("click", {}, at, {"click": CLICK % (0.7 + 0.1 * turns)})
		_light(0.5 + 0.1 * turns)
	else:
		SndBand.finale(1.0)
		SndLayers.play("click", {}, at, {"click": LAST, "size": 1.5})
		_light(1.0)
		game.room.light.power = 1.5
		_ring(Vector2(game.dial.position.x + HmDial.AT.x, 180), 420.0, 0.09)


## Light runs out from the blade, over the stones and far over the lake.
func _light(how: float) -> void:
	ActJuice.shake(how)
	game.room.answer(Vector2(HmThings.KEY_X, HmThings.FLOOR), 0.6 + how)
	game.room.light.power = minf(game.room.light.power + how * 0.5, 1.4)
	_ring(Vector2(HmThings.KEY_X, 226), 160.0 + 260.0 * how, 0.13)


func _ring(at: Vector2, reach: float, flat: float) -> void:
	FxSplash.at(game.view.world, at, {"high": 0, "wide": 12, "reach": reach, "flat": flat, "front": false, "ramp": RINGS}).z_index = -1
