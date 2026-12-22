class_name RunBack
extends Node2D
## What is behind and in front of the play: the sliding layers of the kit, running by themselves on the train, with rails,
## the water of the harbour, lamps that swing with the steps of the factory, and the head of the giant far away.

const DUSK: Dictionary = {"train": Color(0.62, 0.62, 0.95), "head": Color(0.86, 0.66, 0.78), "yard": Color(1.0, 0.9, 0.82), "works": Color(0.8, 0.78, 0.86)}

var part: Dictionary = {}
var scene: SprScene
var front: Node2D
var steps: int = 0
var ran: float = 0.0
var pits: Array[Rect2i] = []           # columns without ground, for the water
var sway: float = 0.0


static func make(of: Dictionary, map: ActMap) -> RunBack:
	var b := RunBack.new()
	b.part = of
	b.z_index = -50
	b.scene = SprScene.build(of.place)
	b.scene.modulate = DUSK.get(of.id, Color.WHITE)
	b.add_child(b.scene)
	b.front = Node2D.new()
	b.front.z_index = 70
	b.front.draw.connect(b._draw_front)
	b.add_child(b.front)
	b.process_physics_priority = 110
	var from := -1
	for x in map.cols + 1:
		var open := x < map.cols and map.kind(x, map.rows - 1) == ActMap.AIR
		if open and from < 0:
			from = x
		elif not open and from >= 0:
			b.pits.append(Rect2i(from * 16, of.get("water", 0), (x - from) * 16, 40))
			from = -1
	return b


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		steps += 1
		ran += part.get("train", 0.0)
		sway = sin(TAU * steps / (2.0 * part.sway)) if part.has("sway") else 0.0
	var corner := Vector2(ActWorld.camera.position) if ActWorld.camera != null else Vector2.ZERO
	scene.follow(corner)
	scene.scroll(corner.x + ran)
	if part.has("sway"):
		scene.position.y += roundf(sway * 3.0) - 4.0
		scene.scale.y = 1.04
	queue_redraw()
	front.queue_redraw()


func _draw() -> void:
	var view := Rect2(ActWorld.view())
	if part.has("train"):
		var y := 178.0
		var x0 := view.position.x
		draw_rect(Rect2(x0, 166, 320, 26), Color("#191623"))
		for i in 24:                              # sleepers and rails rush by
			var x := x0 + fposmod(i * 14.0 - ran * 1.0, 336.0) - 8.0
			draw_rect(Rect2(roundf(x), y, 9, 2), Color("#3b2a38"))
		draw_rect(Rect2(x0, y - 2, 320, 1), Color("#9fb0b8"))
		for i in 5:                               # poles with wires
			var x := roundf(x0 + fposmod(i * 150.0 - ran * 0.8, 750.0) - 60.0)
			draw_rect(Rect2(x, 30, 4, 150), Color("#1a1626"))
			draw_rect(Rect2(x - 9, 38, 22, 3), Color("#1a1626"))
	if part.has("water"):
		draw_rect(Rect2(view.position.x, part.water, 320, 40), Color("#1c3a58"))
	if part.id == "yard":
		_heaps(view)
	if part.has("sway"):
		for i in 7:                               # lamps on long cables
			var x := floorf(view.position.x / 130.0) * 130.0 + i * 130.0 - 100.0
			var end := Vector2(x + sway * 16.0, 46 + (i % 2) * 14)
			draw_line(Vector2(x, -4), end, Color("#12141f"), 1.0)
			draw_circle(end, 5.0, Color(1.0, 0.8, 0.4, 0.16))
			draw_rect(Rect2(end - Vector2(3, 2), Vector2(6, 3)), Color("#3b4658"))
			draw_rect(Rect2(end + Vector2(-2, 1), Vector2(4, 2)), Color("#ffe06a"))


## Hills of scrap behind the fight, a little slower than the ground.
func _heaps(view: Rect2) -> void:
	var slow := view.position.x * 0.35
	for i in range(int((view.position.x - slow) / 74.0) - 2, int((view.position.x - slow + 320.0) / 74.0) + 3):
		var seed_ := posmod(i * 7919 + 13, 97)
		var x := roundf(i * 74.0 + slow + seed_ % 30)
		var dark := Color(0.8, 0.6, 0.56, 0.42)
		if seed_ % 5 == 0:                        # a tank that nobody fetched
			RunArt.draw(self, "tank2", 0, Vector2(x, 164), seed_ % 2 == 0, 0.0, dark)
			RunArt.draw(self, "tank_top2", 0, Vector2(x + 4, 132), seed_ % 2 == 0, 0.2, dark)
			continue
		for row in 1 + seed_ % 3:
			for q in 3 - row:
				RunArt.draw(self, "bale", 0, Vector2(x + q * 31 + row * 15 - 20, 162 - row * 27), (q + row) % 2 == 0, 0.0, dark)
		if seed_ % 3 == 1:
			RunArt.draw(self, "wheel", 0, Vector2(x + 50, 154), false, 0.0, dark, 2.0)


func _draw_front() -> void:
	if part.has("water"):
		for pit in pits:
			var top := float(part.water)
			front.draw_rect(Rect2(pit.position.x, top + 3, pit.size.x, 30), Color(0.12, 0.3, 0.46, 0.72))
			for x in range(pit.position.x, pit.end.x, 4):
				var y := top + roundf(sin(x * 0.09 + steps * 0.06) * 1.5)
				front.draw_rect(Rect2(x, y, 4, 2), Color("#bff2f4") if posmod(x / 4 + steps / 9, 9) < 2 else Color("#4f9fc0"))
				front.draw_rect(Rect2(x, y + 2, 4, 3), Color(0.16, 0.4, 0.58, 0.85))
	if part.has("train"):
		var view := Rect2(ActWorld.view())
		for i in 7:                               # wind
			var x := view.position.x + fposmod(i * 71.0 - ran * 2.2, 380.0) - 40.0
			var y := 14.0 + posmod(i * 53, 130)
			front.draw_line(Vector2(x, y), Vector2(x + 22 + i * 3, y), Color(1, 1, 1, 0.16), 1.0)
