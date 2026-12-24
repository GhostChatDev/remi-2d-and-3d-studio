class_name HmClock
extends Node2D
## The floor that counts: the hours in the stone of the way. Each blow that lands lights the next one; at eleven the hero's next blow is the
## twelfth, whatever she presses, and it stays ready until it lands. It lights the floor numerals; HmRing shows the same count on the screen.

signal struck(at: Vector2, dir: int)   # the twelfth blow has landed

const HOURS: int = 12
const HALL: Script = preload("res://games/held_moon/hall.gd")      # paints them dark into the stone, again and again along the way
const RAMP: Array[Color] = [Color("#96484e"), Color("#d0855a"), Color("#eebf7e"), Color("#fbe6b4"), Color("#fffdf0")]

const END_X: int = 1690                # behind it the way is broken

var hero: ActHero
var camera: ActCamera
var hours: int = 0
var since: int = 999                   # steps since the last one was lit
var _words: Array[Array] = []
var burning: int = 0                   # steps the whole dial still burns after the twelfth
var stays: int = 0                     # hours that go on burning then: a second stone does not begin at nothing


func _init() -> void:
	for i in HOURS:
		_words.append(HALL.hour(i + 1))


func watch(who: ActHero) -> void:
	hero = who
	hero.moved.connect(_heard)


func _heard(what: String, how: Dictionary) -> void:
	if what != "hit" or how.result != "hit" or burning > 0:
		return
	if how.move == "final":
		hours = HOURS
		hero.armed = ""
		burning = 150
		struck.emit(how.at, hero.facing)
	else:
		hours = mini(hours + 1, HOURS - 1)
		if hours == HOURS - 1:
			hero.armed = "final"
	since = 0


func _physics_process(_delta: float) -> void:
	since += 1
	if burning > 0 and ActStep.running():
		burning -= 1
		if burning == 0:
			hours = stays
			stays = 0
	queue_redraw()


## How bright hour i (0 to 11) is now: 0 dark, 1 to 5 a colour of RAMP.
func light(i: int) -> int:
	if i >= hours:
		return 0
	if burning > 0:                    # all twelve at once, then they go out one by one, the oldest first
		return 5 if burning > 110 else (4 if i > 11 - burning / 9 or i < stays else 0)
	return 5 if i == hours - 1 and since < 10 else clampi(4 - (hours - 1 - i), 2, 4)


func _draw() -> void:
	var seen := camera.view()
	for k in range(floori(seen.position.x / 40.0) - 1, ceili(seen.end.x / 40.0) + 1):
		var i := posmod(k, HOURS)
		var lit := light(i)
		var middle: Vector2i = HALL.hour_at(k)
		if lit == 0 or middle.x > END_X:
			continue
		if i == hours - 1 and since < 12:
			var r := 4 + since * 2
			draw_rect(Rect2(middle.x - r, middle.y - 11, r * 2, 1), RAMP[3])
			draw_rect(Rect2(middle.x - r, middle.y + 10, r * 2, 1), RAMP[2])
		_letters(_words[i], middle, RAMP[lit - 1])


func _letters(rows: Array[String], middle: Vector2i, colour: Color) -> void:
	var left := middle - Vector2i(rows[0].length() / 2, 6)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "X":
				draw_rect(Rect2(left + Vector2i(x, y), Vector2.ONE), colour)
