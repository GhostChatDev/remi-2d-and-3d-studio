class_name BlaBlaze
extends Node2D
## The fire of Vesper's last light: a wall of flame over one half of the hall. It stands behind the figures and the ground, so
## that hero, pickups and clock stay readable; only low tongues at the floor come before them (drawn by tongues()).
##   `step` counts in one round: 0..WARN the half is marked, WARN..WARN+BURN it hurts, then it dies down.

const WARN: int = 40                 # steps of the mark
const BURN: int = 16                 # steps it hurts
const COLUMN: int = 4                # px, width of one tongue
const SKY: float = 0.42              # how much of the picture behind the light over the fire covers at most
const BANDS: Array = [[1.0, Color("#8c2c44"), 0.62], [0.8, Color("#c44838"), 0.78], [0.55, Color("#ff8a3c"), 0.88], [0.27, Color("#ffd060"), 0.95], [0.1, Color("#fff8d8"), 1.0]]      # part of the height, colour, cover

var boss: BlaBoss = null


static func make(of: BlaBoss) -> BlaBlaze:
	var b := BlaBlaze.new()
	b.boss = of
	b.z_index = -1                   # before the far place, behind the ground and everyone
	return b


## 0..1: how strong the fire stands in that step of a round. All of it is there in the second step that hurts.
static func power(step: int) -> float:
	if step < WARN:
		return 0.0
	if step < WARN + BURN:
		return minf(0.7 + 0.3 * (step - WARN), 1.0)
	return maxf(1.0 - (step - WARN - BURN + 1) / 6.0, 0.0)


## Height of the tongue at x, 0..1 of the wall: three waves that climb, nothing by chance, no jump from one tongue to the next.
static func tongue(x: float, t: int) -> float:
	var s := t * (0.12 if ActJuice.calm else 0.34)
	return 0.66 + 0.16 * sin(x * 0.11 + s) + 0.11 * sin(x * 0.29 - s * 1.7) + 0.07 * sin(x * 0.73 + s * 2.3)


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if boss == null or boss.st != "attack" or boss.pattern.get("type") != "last_light":
		return
	var every: int = boss.pattern.every
	var step := boss.t % every
	var r := Rect2(BlaMoves.burning(boss, boss.t / every))
	r.position -= boss.position
	if step < WARN:
		_mark(r, float(step) / WARN)
	else:
		_wall(r, power(step))


## Before it burns: the floor glows higher and higher, sparks rise, and the border of the safe side is a dotted line.
func _mark(r: Rect2, k: float) -> void:
	var red := BlaMoves.RED
	for i in 6:
		var high := (14.0 + 90.0 * k) * (1.0 - i / 6.0)
		draw_rect(Rect2(r.position.x, r.end.y - high, r.size.x, high), Color(red, 0.05 + 0.06 * k))
	for i in 22:
		var x := r.position.x + fposmod(i * 61.0, r.size.x - 3.0)
		var up := fposmod(i * 37.0 + boss.t * (1.0 + i % 3 * 0.5), 110.0)
		if up < 20.0 + 90.0 * k:
			draw_rect(Rect2(Vector2(x, r.end.y - up).round(), Vector2(2, 2)), Color("#ffb050") if i % 2 else red)
	var side := border(r)
	for y in range(0, int(r.size.y), 8):
		draw_rect(Rect2(side - 1.0, r.position.y + y + boss.t / 2 % 8, 2, 4), Color(red, 0.35 + 0.5 * k))


## The edge between fire and safe ground.
func border(r: Rect2) -> float:
	var mid := boss.arena.get_center().x - boss.position.x
	return r.position.x if absf(r.position.x - mid) < absf(r.end.x - mid) else r.end.x


func _wall(r: Rect2, k: float) -> void:
	if k <= 0.0:
		return
	var rows := 6                      # light over the tongues, weaker towards the top: the whole height burns
	for i in rows:
		var top := roundf(r.size.y * i / rows)      # whole px: no seam between two rows
		draw_rect(Rect2(r.position.x, r.position.y + top, r.size.x, roundf(r.size.y * (i + 1) / rows) - top), Color("#ec7c38", k * SKY * (0.45 + 0.55 * i / (rows - 1))))
	for band: Array in BANDS:
		for x in range(0, int(r.size.x), COLUMN):
			var high := roundf(r.size.y * tongue(r.position.x + boss.position.x + x, boss.t) * band[0] * k / 2.0) * 2.0
			draw_rect(Rect2(r.position.x + x, r.end.y - high, minf(COLUMN, r.size.x - x), high), Color(band[1], band[2] * k))
	for i in 26:                       # sparks torn off
		var x := r.position.x + fposmod(i * 59.0 + boss.t * (i % 3 - 1), r.size.x - 3.0)
		var y := r.end.y - fposmod(i * 53.0 + boss.t * 5.0, r.size.y)
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(2, 3)), Color(Color("#fff0b0"), k))
	var side := border(r)
	draw_rect(Rect2(side - 1.0, r.position.y, 2, r.size.y), Color(Color("#fff0b0"), 0.8 * k))


## Low tongues over the feet, so that whoever stands there stands in the fire. Drawn by the boss, before the figures.
static func tongues(on: BlaBoss, r: Rect2, k: float) -> void:
	for x in range(0, int(r.size.x), COLUMN):
		var high := roundf(13.0 * (2.0 * tongue(r.position.x + on.position.x + x * 3.0, on.t) - 0.75) * k)
		if high > 1.0:
			on.draw_rect(Rect2(r.position.x + x, r.end.y - high, COLUMN, high), Color("#ff8a3c", 0.85))
			on.draw_rect(Rect2(r.position.x + x, r.end.y - high * 0.5, COLUMN, high * 0.5), Color("#ffe070"))
