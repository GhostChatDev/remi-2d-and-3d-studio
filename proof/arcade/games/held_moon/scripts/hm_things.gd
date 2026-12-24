class_name HmThings
extends Node2D
## What she stands on, and what falls: the way, its broken part with the capitals that come down beat by beat.
## The first fights are held in ARENA: the picture stands still there and its edges are walls, until open().

const PLACE: Script = preload("res://games/held_moon/place.gd")
const FLOOR: int = 230                 # hall.gd paints it there
const ARENA := Rect2i(712, 0, 576, 270)
const WHOLE := Rect2i(0, 0, 3720, 270)
const WATER: int = 256                 # who misses a capital wades here to her knees
const SURFACE: int = 246               # y at which stone goes into the lake
const KEY_X: int = PLACE.KEY_X
const STEP: int = 259                  # px from capital to capital: 45 steps of a run, one and a half beats; a full jump from the far half of one lands on the next
const BEGIN: int = 178                 # px from the edge to the first one: a full jump at full speed
const TOPS: Array[int] = [216, 210, 206, 210, 214]      # y of the capitals
const HALF: int = 15                   # steps, half a beat
const WIDE: int = 72
const FALL: int = 22                   # steps a capital falls
const AHEAD: float = 450.0             # px before she gets there it may let go: then it waits until it will land in time with the music
const LIFT: int = 4                    # px the wave of one that lands lifts the one before

signal landed(n: int, at: Vector2)

var hero: ActHero
var opened: bool = false
var capitals: Array[Dictionary] = []   # {block, t (-1: hangs), top, dip}
var _walls: Array[ActSolid] = []
var _stone: ImageTexture


func _init() -> void:
	var gap: Vector2i = PLACE.GAP
	for r: Rect2i in [Rect2i(0, FLOOR, gap.x, 100), Rect2i(gap.x, WATER, gap.y - gap.x, 100), Rect2i(gap.y, FLOOR, PLACE.END - gap.y, 100), Rect2i(PLACE.END, -400, 40, 800)]:
		_block(r)
	_walls = [_block(Rect2i(ARENA.position.x - 12, -400, 40, 700)), _block(Rect2i(ARENA.end.x - 28, -400, 40, 700))]


func _block(r: Rect2i, one_way: bool = false) -> ActSolid:
	var s := ActSolid.make(r, one_way)
	s.colour = Color.TRANSPARENT
	add_child(s)
	return s


## Strokes as a picture in the colours of the room; `rim`: with a dark line round it.
static func picture(room: StgRoom, strokes: Array, size: Vector2i, rim: bool = false) -> ImageTexture:
	var ink := StgInk.new(size.x, size.y)
	StgStrokes.new(ink, room.data.ramps.keys()).paint(strokes)
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in ink.left.size():
		var number := ink.left[i]
		if number != StgInk.EMPTY:
			im.set_pixel(i % size.x, i / size.x, room.colour(number & 15, number >> 4))
		elif rim and [i - 1, i + 1, i - size.x, i + size.x].any(func(k: int) -> bool: return k >= 0 and k < ink.left.size() and ink.left[k] != StgInk.EMPTY):
			im.set_pixel(i % size.x, i / size.x, room.colour(1))
	return ImageTexture.create_from_image(im)


func paint(room: StgRoom) -> void:
	_stone = picture(room, PLACE.capital(), Vector2i(WIDE, 130))


func reset() -> void:
	opened = false
	_walls[1].on = true
	for c in capitals:
		c.block.queue_free()
	capitals = []
	for i in TOPS.size():
		var b := _block(Rect2i(PLACE.GAP.x + BEGIN + i * STEP, -200, WIDE, 20), true)
		b.on = false
		capitals.append({"block": b, "t": -1, "top": TOPS[i], "dip": 0, "wave": 0})


func open() -> void:
	opened = true
	_walls[1].on = false


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	for i in capitals.size():
		_capital(i, capitals[i])
	queue_redraw()


func _capital(i: int, c: Dictionary) -> void:
	var b: ActSolid = c.block
	if c.t < 0:
		if opened and hero.position.x > b.position.x + WIDE * 0.5 - AHEAD and SndBand.to_beat(FALL - 1) % HALF <= 1:
			c.t = 0
		return
	c.t += 1
	if c.t <= FALL:
		b.position.y = roundi(lerpf(-160.0, c.top, pow(c.t / float(FALL), 2.0)))
		if c.t == FALL:
			b.on = true
			landed.emit(i, Vector2(b.position.x + WIDE * 0.5, SURFACE))
			if i > 0:
				capitals[i - 1].wave = 24
	else:                                  # it gives a little under her, and comes up again
		var on: bool = hero.on_floor and int(hero.position.y) == int(b.position.y) and absf(hero.position.x - b.position.x - WIDE * 0.5) < WIDE * 0.7
		c.dip = clampi(c.dip + (1 if on else -1), 0, 4)
		c.wave = maxi(c.wave - 1, 0)       # the wave of the next one comes under it
		b.shift(Vector2i(0, c.top + c.dip - roundi(LIFT * sin(PI * minf(c.wave / 16.0, 1.0))) - int(b.position.y)))


func _draw() -> void:
	for c in capitals:
		if c.t >= 0:
			var at: Vector2 = c.block.position
			var high := minf(130.0, SURFACE - at.y)
			draw_texture_rect_region(_stone, Rect2(at, Vector2(WIDE, high)), Rect2(0, 0, WIDE, high))


## The next stone on her way that lies ready, or the terrace: where the lake throws her.
func next_after(x: float) -> float:
	for c in capitals:
		if c.t > FALL and c.block.position.x + 8 > x:
			return c.block.position.x + WIDE * 0.5
	return PLACE.GAP.y + 30.0
