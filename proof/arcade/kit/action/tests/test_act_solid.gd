extends TestKit
## Single blocks: they push, squash and open.


func run() -> void:
	await frames(2)
	var wall := ActSolid.make(Rect2i(64, 0, 16, 32))
	var ground := ActSolid.make(Rect2i(0, 16, 80, 16))
	root.add_child(wall)
	root.add_child(ground)
	var door := ActSolid.make(Rect2i(0, 0, 10, 16))
	root.add_child(door)
	var b := ActBody.new()
	b.size = Vector2i(12, 14)
	root.add_child(b)
	b.place(Vector2(20, 16))
	var squashed := [0]
	b.squashed.connect(func() -> void: squashed[0] += 1)
	door.shift(Vector2i(20, 0))
	check(b.box().position.x == 30 and squashed[0] == 0, "a moving block pushes who is in the way (x %d)" % b.box().position.x)
	door.shift(Vector2i(30, 0))
	check(squashed[0] == 1, "against a wall it squashes")
	door.on = false
	check(not ActWorld.solid(Rect2i(50, 0, 4, 4)), "a door that is off is open")
	b.free()
	door.free()
	wall.free()
	ground.free()
