class_name GameRoom
extends Node2D
## The room from GameData.ROOM: walls, foes, words on the wall, a far-away of flat blocks that moves slower than the camera, and the light at the goal.
## Plain on purpose: the hero and the foe are what one looks at. Give it a look of its own once moving and hitting are a joy.

var map: ActMap
var hero: GameHero
var camera: ActCamera
var foes: Array[GameFoe] = []
var goal: Vector2
var clock: int = 0
var front := Node2D.new()              # before the walls, behind hero and foes


func _init(rows: Array[String] = GameData.ROOM) -> void:
	map = ActMap.make(rows, GameData.TILE)
	map.colours.merge(GameData.COLOURS, true)
	map.painter = _tile
	goal = map.spawn("G")
	hero = GameHero.new()
	camera = ActCamera.new()
	front.draw.connect(_draw_front.bind(front))
	add_child(map)
	add_child(front)
	for place: Vector2 in map.spawns.get("f", []):
		foes.append(GameFoe.make_at(place))
	var juice := ActJuice.new()
	juice.numbers = false              # the counter in the corner says enough
	for n: Node in foes + [hero, ActShots.new(), juice, camera]:
		add_child(n)


func _ready() -> void:
	ActStep.reset()
	for f in foes:
		f.place(f.position)
	hero.place(map.spawn("P"))
	camera.follow(hero)


func reached() -> bool:
	return hero.on_floor and hero.position.distance_to(goal) < GameData.TILE


func foes_left() -> int:
	return foes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.st != "dead").size()


func _physics_process(_delta: float) -> void:
	clock += 1
	queue_redraw()
	front.queue_redraw()


## What the picture shows of the world, and a little more for the shake.
func behind() -> Rect2:
	return Rect2(Vector2(camera.corner), get_viewport_rect().size).grow(12.0)


## A wall is one dark shape with a light edge where one can stand, a platform a board with a shadow; ActMap draws all other signs itself.
func _tile(canvas: Node2D, m: ActMap, cell: Vector2i, kind: int, at: Vector2) -> bool:
	var col := GameData.COLOURS
	var t := float(m.tile)
	if kind == ActMap.ONE_WAY:
		canvas.draw_rect(Rect2(at, Vector2(t, 8)), (col.wood as Color).darkened(0.45))
		canvas.draw_rect(Rect2(at, Vector2(t, 5)), (col.wood as Color).darkened(0.15))
		canvas.draw_rect(Rect2(at, Vector2(t, 2)), (col.wood as Color).lightened(0.2))
		return true
	if kind != ActMap.SOLID:
		return false
	var free := func(dx: int, dy: int) -> bool: return cell.y + dy in range(m.rows) and cell.x + dx in range(m.cols) and m.kind(cell.x + dx, cell.y + dy) != ActMap.SOLID
	canvas.draw_rect(Rect2(at, Vector2(t, t)), col.deep if (cell.x / 2 + cell.y) % 2 == 0 else (col.deep as Color).lerp(col.wall, 0.35))
	for side: int in [-1, 1]:
		if free.call(side, 0):
			canvas.draw_rect(Rect2(at + Vector2(0.0 if side < 0 else t - 3.0, 0), Vector2(3, t)), col.wall)
	if free.call(0, 1):
		canvas.draw_rect(Rect2(at + Vector2(0, t - 3), Vector2(t, 3)), (col.deep as Color).darkened(0.35))
	if free.call(0, -1):
		canvas.draw_rect(Rect2(at, Vector2(t, 9)), col.wall)
		canvas.draw_rect(Rect2(at, Vector2(t, 3)), col.edge)
		canvas.draw_rect(Rect2(at, Vector2(t, 1)), (col.edge as Color).lightened(0.45))
	return true


## Behind the walls: two rows of plain pillars, and the light of the goal in three steps.
func _draw() -> void:
	var col := GameData.COLOURS
	var at := Vector2(camera.corner)
	draw_rect(behind(), col.sky)
	for layer in 2:
		var slow: float = [0.7, 0.4][layer]          # 1: stands still on the picture
		var gap: float = [132.0, 236.0][layer]
		var wide: float = [44.0, 60.0][layer]
		var left := (at.x * slow)
		for i in range(int((at.x - left) / gap) - 2, int((behind().end.x - left) / gap) + 2):
			var x := roundf(left + i * gap)
			var top := roundf(at.y + (map.area().end.y - at.y) * (1.0 - slow) * 0.35 - 60.0 + layer * 40.0 + 34.0 * (i * 7 % 3))
			var c: Color = [col.far, col.near][layer]
			draw_rect(Rect2(x, top, wide, maxf(behind().end.y - top, 0.0)), c)
			draw_rect(Rect2(x - 8, top - 10, wide + 16, 10), c)
	var beat := sin(clock * 0.05) * 3.0
	for r: float in [92.0, 60.0, 32.0]:
		_disc(self, goal - Vector2(0, 26), r + beat, Color(col.light, 0.10))


## A round light of whole px, flat, without a soft edge.
func _disc(c: CanvasItem, middle: Vector2, r: float, colour: Color) -> void:
	for y in range(-int(r), int(r), 4):
		var half := floorf(sqrt(maxf(r * r - (y + 2.0) * (y + 2.0), 0.0)) / 4.0) * 4.0
		c.draw_rect(Rect2((middle + Vector2(-half, y)).round(), Vector2(half * 2.0, 4)), colour)


## Before the walls: the words on dark boards, the flame of the goal, slow sparks in its light.
func _draw_front(c: Node2D) -> void:
	var col := GameData.COLOURS
	for letter: String in GameData.SIGNS:
		if not map.spawns.has(letter):
			continue
		var half := ceilf(ActText.width(GameData.SIGNS[letter]) * 0.5) + 4.0
		c.draw_set_transform(map.spawn(letter), 0.0, Vector2(2, 2))
		c.draw_rect(Rect2(-half, -4, half * 2.0, 14), Color(col.line, 0.72))
		ActText.write(c, Vector2.ZERO, GameData.SIGNS[letter], col.ink, true, false)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(goal + Vector2(-14, -8), Vector2(28, 8)), col.wall)
	c.draw_rect(Rect2(goal + Vector2(-14, -8), Vector2(28, 2)), col.edge)
	var high := roundf(sin(clock * 0.06) * 3.0)
	for part: Array in [[13.0, Color(col.goal, 0.35)], [9.0, col.goal], [4.0, Color.WHITE]]:
		var r: float = part[0]
		for y in range(-int(r * 2.0), int(r), 2):                # a drop: narrow at the top, and it flickers
			var half := roundf(r * sqrt(maxf(1.0 - pow(y / r, 2.0), 0.0)) if y > 0 else r * (1.0 + y / (r * 2.0)))
			c.draw_rect(Rect2(roundf(goal.x + sin(clock * 0.25 + y * 0.3) * (-y / 14.0 if y < 0 else 0.0)) - half, goal.y - 26.0 + high + y, half * 2.0, 2), part[1])
	for i in 12:
		var life := fmod(clock * 0.004 + i * 0.37, 1.0)
		c.draw_rect(Rect2((goal + Vector2(sin(i * 5.1 + life * 3.0) * 48.0, -10.0 - life * 130.0)).round(), Vector2(2, 2)), Color(col.goal, 1.0 - life))
