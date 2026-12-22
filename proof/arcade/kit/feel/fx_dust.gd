class_name FxDust
extends Node2D
## Dust of the ground in three hard colours: small balls that grow for a moment, melt into one cloud and are eaten up. The wind carries it.
##   dust.step_of(foot, facing, ramp)   start   skid   jump   land(feet, weight 1..4, ramp)   wall(place, away, ramp)      ramp: dark, body, light
##   dust.step() in every step that is not frozen

const LIFE: int = 20
const MOST: int = 90
const GROWS: Array[float] = [0.6, 0.85, 1.0, 1.0, 0.85, 0.65, 0.45, 0.25]              # of its size (it is up to twice the asked one, each differs), through its life
const RING: Array[int] = [2, 4, 6, 9]             # balls to each side of a landing, by weight
const FLAT: float = 0.16               # a ring is this high for its width

var tall: float = 1.0
var amount: float = 1.0
var balls: Array[Dictionary] = []      # {at, v, r, t, life, ramp}
var _dice := RandomNumberGenerator.new()
var _ink := FxInk.new()


func ball(where: Vector2, v: Vector2, r: float, ramp: PackedColorArray, life: int = LIFE) -> void:
	if amount < 1.0 and _dice.randf() > amount:
		return
	if balls.size() >= MOST:
		balls.pop_front()
	r *= _dice.randf_range(1.2, 2.0)
	where.x += _dice.randf_range(-2.0, 2.0) * tall
	balls.append({"at": where - Vector2(0, r * tall * 0.6), "v": v * tall * _dice.randf_range(0.7, 1.25), "r": r * tall, "t": 0, "life": roundi(life * _dice.randf_range(0.55, 1.15)), "ramp": ramp})


## A foot at full run: a small one, kicked back.
func step_of(foot: Vector2, facing: int, ramp: PackedColorArray) -> void:
	ball(foot, Vector2(-0.9 * facing, -0.35), 2.2, ramp, 13)
	ball(foot - Vector2(3 * facing, 0) * tall, Vector2(-0.5 * facing, -0.15), 1.8, ramp, 10)


## He pushes off: a tail of it behind him, lower and longer the faster he goes.
func start(feet: Vector2, facing: int, ramp: PackedColorArray, hard: float = 1.0) -> void:
	for i in 4:
		ball(feet - Vector2(3 + 4 * i, 0) * facing * tall, Vector2(-facing * (0.6 + 0.45 * i) * hard, -0.5 + 0.1 * i), 3.6 - 0.5 * i, ramp, 15)


## Once for every few steps of a skid: thrown ahead of the foot that brakes.
func skid(foot: Vector2, way: int, ramp: PackedColorArray, speed: float) -> void:
	ball(foot + Vector2(4 * way, 0) * tall, Vector2(way * (0.5 + 0.5 * speed / tall), -0.75), 3.0, ramp, 16)
	ball(foot, Vector2(way * 0.4, -0.2), 2.2, ramp, 12)


func jump(feet: Vector2, facing: int, ramp: PackedColorArray) -> void:
	for side: int in [-1, 1]:
		ball(feet + Vector2(4 * side, 0) * tall, Vector2(side * 1.1 - 0.3 * facing, -0.2), 3.0, ramp, 14)
	ball(feet - Vector2(2 * facing, 0) * tall, Vector2(-0.2 * facing, -0.8), 2.6, ramp, 12)


## A ring that runs out over the ground to both sides; wider, higher and longer by weight.
func land(feet: Vector2, weight: int, ramp: PackedColorArray) -> void:
	var n := RING[weight - 1]
	for side: int in [-1, 1]:
		for i in n:
			var k := float(i + 1) / n          # low and thick at the feet, rolled up at its outer end
			ball(feet + Vector2(side * (3.0 + 2.0 * i), 0) * tall, Vector2(side * k * (1.2 + 0.75 * weight), -FLAT * k * k * weight), 1.6 + (0.25 + 0.4 * k) * weight, ramp, 12 + 3 * weight)
			if weight > 1 and i % 2 == 1:    # a crumb above it, so that no two clouds have the same back
				ball(feet + Vector2(side * (4.0 + 2.0 * i), -2) * tall, Vector2(side * k * (0.8 + 0.6 * weight), -0.25 * weight), 1.0 + 0.2 * weight, ramp, 8 + 3 * weight)


func wall(place: Vector2, away: int, ramp: PackedColorArray) -> void:
	ball(place, Vector2(0.5 * away, -0.5), 2.4, ramp, 13)


func step() -> void:
	for b in balls:
		b.t += 1
		b.at += b.v + Vector2(FxWind.at(b.at.x) * 0.35, 0)
		b.v = Vector2(b.v.x * 0.86, b.v.y * 0.88 - 0.006 * tall)
	balls = balls.filter(func(b: Dictionary) -> bool: return b.t < b.life)
	queue_redraw()


func _draw() -> void:
	for layer in 3:                    # all the dark first, all the light last: many balls are one cloud
		for b in balls:
			var r: float = b.r * GROWS[mini(b.t * GROWS.size() / b.life, GROWS.size() - 1)]
			var lift: Vector2 = [Vector2.ZERO, Vector2(0, -0.16), Vector2(0.12, -0.42)][layer] * r
			r *= [1.0, 0.84, 0.5][layer]
			if layer == 2 and b.t * 2 > b.life:
				continue
			if r < 1.3:
				_ink.dot(b.at + lift - Vector2(r, r) * 0.5, maxi(roundi(r * 1.4), 1), b.ramp[layer])
			else:
				_ink.fan(_round(b.at + lift, r), b.ramp[layer])
	_ink.flush(self)


func _round(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		out.append(at + Vector2.from_angle((i + 0.5) * TAU / 8.0) * r)
	return out
