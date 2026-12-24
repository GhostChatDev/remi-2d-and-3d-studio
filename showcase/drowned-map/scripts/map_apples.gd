class_name MapApples
extends Node2D
## Apples that hang too high for one leap: the pencil wheel, or any blow that reaches them, shakes them down, and they fall on whoever stands below. After a while there are new ones.
##   var apples := MapApples.hang(game, Vector2(1900, y))       apples.rained.connect(...)       apples.many() hang there now

signal rained(many: int)

const COUNT: int = 9
const WIDE: float = 250.0                # half the breadth of the branch they hang on
const FALLS: float = 0.62                # px a step and step
const HURTS: Dictionary = {"damage": 9, "weight": 2, "stun": 40, "knock": 2.0}
const GROW: int = 480                    # steps until they are there again
const LIES: int = 260
const TRIES: int = 3
const LONG: int = 3600                   # or after so many steps of trying

var game: MapGame
var at: Vector2
var things: MapThings
var list: Array[Dictionary] = []         # {"home", "at", "vel", "turn", "spin", "state": "hangs" | "falls" | "lies" | "gone", "t"}
var _dice := RandomNumberGenerator.new()
var tries: int = 0                       # leaps under them that brought nothing down
var is_easy: bool = false                # after some of them one leap and any stroke are enough
var _t: int = 0
var _in_air: bool = false


static func hang(g: MapGame, where: Vector2) -> MapApples:
	var a := MapApples.new()
	a.game = g
	a.at = where
	a._dice.seed = 5
	a.things = MapThings.on(g.stage.place, 2)
	for i in COUNT:
		var x := lerpf(-1.0, 1.0, (i + 0.5) / COUNT) * WIDE + a._dice.randf_range(-12, 12)
		var home := where + Vector2(x, 26.0 * sin(i * 2.1) + 30.0 * absf(x / WIDE))
		a.list.append({"home": home, "at": home, "vel": Vector2.ZERO, "turn": 0.0, "spin": 0.0, "state": "hangs", "t": GROW, "kind": i % 2, "swing": a._dice.randf() * TAU})
	g.view.world.add_child(a)
	g.stage.place.ground.struck.connect(a._struck)
	return a


func many() -> int:
	return list.filter(func(a: Dictionary) -> bool: return a.state == "hangs" and a.t >= GROW).size()


## A blow goes through a rectangle: whatever hangs there or near it comes down.
func _struck(r: Rect2i) -> void:
	var near := Rect2(r).grow(70.0)
	var hit := list.any(func(a: Dictionary) -> bool: return a.state == "hangs" and a.t >= GROW and near.has_point(a.at))
	if hit or is_easy and not game.stage.remi.on_floor and absf(game.stage.remi.position.x - at.x) < WIDE + 120.0:
		shake()


## While he learns it: every leap under the bough that brings nothing down counts.
func _tries() -> void:
	var beats := game.play.beats if game.play != null else null
	var learns: bool = beats != null and beats.begun and beats.now().get("do", "") == "apples"
	var remi := game.stage.remi
	if learns and not is_easy:
		if remi.on_floor and _in_air:
			tries += 1
		if tries >= TRIES or beats.t > LONG:
			is_easy = true
			game.whisper.says("remi", "calm", game.tale.book.t("hint.wheel_easy"))
	_in_air = learns and not remi.on_floor and (_in_air or absf(remi.position.x - at.x) < WIDE + 120.0)


## The wheel lets nothing hang.
func shake() -> void:
	var down := 0
	for a in list:
		if a.state == "hangs" and a.t >= GROW:
			a.state = "falls"
			a.t = -_dice.randi_range(0, 22)
			a.vel = Vector2(_dice.randf_range(-2.6, 2.6), _dice.randf_range(-3.5, -0.5))
			a.spin = _dice.randf_range(-0.12, 0.12)
			down += 1
	if down > 0:
		MapSounds.play("leaves", at)
		rained.emit(down)


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_t += 1
	_tries()
	var remi := game.stage.remi
	if remi.st == "pencil_wheel" and absf(remi.position.x - at.x) < WIDE + 90.0 and absf(remi.position.y - MapStage.TALL * 0.5 - at.y) < MapStage.TALL * 1.0 and many() > 2:
		shake()
	things.clear()
	for a in list:
		_moves(a)
		if a.state != "gone":
			var large := 1.0 if a.state != "hangs" else smoothstep(0.0, 1.0, float(a.t) / GROW)
			var fades := 1.0 if a.state != "lies" else clampf((LIES - a.t) / 40.0, 0.0, 1.0)
			if large > 0.02:
				things.show_at("apple_%d" % a.kind, a.at, a.turn, large, false, fades)


func _moves(a: Dictionary) -> void:
	a.t += 1
	match a.state:
		"hangs":
			a.turn = 0.06 * sin(_t * 0.035 + a.swing)
			a.at = a.home + Vector2(4.0 * sin(_t * 0.035 + a.swing), 0)
		"falls":
			if a.t < 0:
				a.turn = 0.3 * sin(a.t * 1.4)
				return
			a.vel.y += FALLS
			a.at += a.vel
			a.turn += a.spin
			_hits(a)
			var ground := game.stage.place.ground.top(a.at.x) - 16.0
			if a.at.y >= ground:
				a.at.y = ground
				if a.vel.y > 5.0:
					MapSounds.play("apple", a.at, 0.15)
				a.vel = Vector2(a.vel.x * 0.7, -a.vel.y * 0.34)
				if absf(a.vel.y) < 2.0:
					a.state = "lies"
					a.t = 0
		"lies":
			a.vel.x *= 0.93
			a.at.x += a.vel.x
			a.turn += a.vel.x / 20.0
			a.at.y = game.stage.place.ground.top(a.at.x) - 16.0
			if a.t > LIES:
				a.merge({"state": "hangs", "at": a.home, "turn": 0.0, "t": 0}, true)


## An apple on the head: it stuns, and it counts for the chain.
func _hits(a: Dictionary) -> void:
	if a.vel.y < 6.0:
		return
	for foe in game.stage.scene.crowd.alive():
		var box := Rect2(foe.position - Vector2(foe.size.x * 0.5, foe.size.y), Vector2(foe.size))
		if box.grow(14.0).has_point(a.at):
			game.stage.strike(foe, HURTS, a.at, signf(foe.position.x - a.at.x))
			MapSounds.play("apple", a.at, 0.15)
			a.vel = Vector2(signf(a.at.x - foe.position.x) * _dice.randf_range(2.0, 5.0), -6.0)
			return
