extends SceneTree
class D extends Node2D:
	func _draw():
		for at: Vector2 in [Vector2(1e5, 40), Vector2(1e7, 40), Vector2(1e8, 40), Vector2(1e9, 40), Vector2(INF, 40)]:
			print("at ", at.x)
			for i in 4:
				var d: Vector2 = Vector2.from_angle(TAU * i / 4.0)
				draw_colored_polygon(PackedVector2Array([at + d * 7, at + d * 15 + d.orthogonal() * 3.5, at + d * 15 - d.orthogonal() * 3.5]), Color.RED)
func _initialize():
	root.add_child(D.new())
	await process_frame
	await process_frame
	quit()
