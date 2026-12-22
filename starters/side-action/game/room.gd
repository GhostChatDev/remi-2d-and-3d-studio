class_name GameRoom
extends Node2D
## The room from GameData.ROOM: walls, foes, words on the wall, a grey far-away that moves slower than the camera, and the light at the goal.

var map: ActMap
var hero: GameHero
var camera: ActCamera
var foes: Array[GameFoe] = []
var goal: Vector2
var clock: int = 0


func _init() -> void:
	map = ActMap.make(GameData.ROOM)
	map.colours.merge(GameData.COLOURS, true)
	goal = map.spawn("G")
	hero = GameHero.new()
	camera = ActCamera.new()
	var front := Node2D.new()
	front.draw.connect(_draw_front.bind(front))
	add_child(map)
	add_child(front)
	for place: Vector2 in map.spawns.get("f", []):
		foes.append(GameFoe.make_at(place))
	for n: Node in foes + [hero, ActShots.new(), ActJuice.new(), camera]:
		add_child(n)


func _ready() -> void:
	ActStep.reset()
	for f in foes:
		f.place(f.position)
	hero.place(map.spawn("P"))
	camera.follow(hero)


func reached() -> bool:
	return hero.on_floor and hero.position.distance_to(goal) < 14.0


func foes_left() -> int:
	return foes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.st != "dead").size()


func _physics_process(_delta: float) -> void:
	clock += 1
	queue_redraw()
	get_child(1).queue_redraw()


## What the picture shows of the world, and a little more for the shake.
func behind() -> Rect2:
	return Rect2(Vector2(camera.corner), get_viewport_rect().size).grow(8.0)


## Behind the walls: two rows of pillars and arches, and a shaft of light over the goal.
func _draw() -> void:
	var col := GameData.COLOURS
	var at := Vector2(camera.corner)
	draw_rect(behind(), col.sky)
	for layer in 2:
		var slow: float = [0.75, 0.5][layer]          # 1: stands still on the picture
		var gap: float = [74.0, 118.0][layer]
		var wide: float = [16.0, 26.0][layer]
		var left := at.x * slow
		for i in range(int((at.x - left) / gap) - 1, int((behind().end.x - left) / gap) + 1):
			var x := left + i * gap
			var top := at.y * slow * 0.6 + 24.0 + layer * 14.0 + 9.0 * (i * 7 % 3)
			var c: Color = [col.far, col.near][layer]
			draw_rect(Rect2(x, top, wide, maxf(behind().end.y - top, 0.0)), c)
			draw_rect(Rect2(x - 4, top + 10, wide + 8, 5), c)
			draw_arc(Vector2(x + (wide + gap) * 0.5, top + 46), (gap - wide) * 0.5 + 3, PI, TAU, 14, c, 7.0)
	for i in 3:
		var w := 10.0 + i * 9.0 + 2.0 * sin(clock * 0.04 + i)
		draw_colored_polygon([goal + Vector2(-w * 0.5, 0), goal + Vector2(-w * 0.5 - 14, -150), goal + Vector2(w * 0.5 + 14, -150), goal + Vector2(w * 0.5, 0)], Color(col.goal, 0.09))


## Before the walls: the words, the flame of the goal, slow dust in the light.
func _draw_front(c: Node2D) -> void:
	var col := GameData.COLOURS
	for letter: String in GameData.SIGNS:
		ActText.write(c, map.spawn(letter) - Vector2(0, 12), GameData.SIGNS[letter], Color(col.edge, 0.55), true, false)
	var beat := 1.0 + 0.15 * sin(clock * 0.1)
	c.draw_rect(Rect2(goal + Vector2(-5, -4), Vector2(10, 4)), col.edge)
	for r: float in [9.0, 6.0, 3.0]:
		var y := goal.y - 12.0 + sin(clock * 0.06) * 1.5
		c.draw_colored_polygon([Vector2(goal.x - r * 0.7, y), Vector2(goal.x, y - r * 1.5 * beat), Vector2(goal.x + r * 0.7, y), Vector2(goal.x, y + r * 0.8)], Color(col.goal, 0.25) if r > 8.0 else (col.goal if r > 5.0 else Color.WHITE))
	for i in 9:
		var life := fmod(clock * 0.004 + i * 0.37, 1.0)
		c.draw_rect(Rect2((goal + Vector2(sin(i * 5.1 + life * 3.0) * 20.0, -6.0 - life * 90.0)).round(), Vector2.ONE), Color(col.goal, 1.0 - life))
