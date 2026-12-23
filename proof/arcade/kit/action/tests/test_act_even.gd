extends TestKit
## A smooth picture glides on a screen with 144 pictures a second, a picture of pixels goes on in whole steps; a door is a cut, not a way.
## Runs itself again with 144 pictures a second. What is really drawn: kit/pic/tests/test_pic_even.gd.


class Runner extends ActBody:
	var v: float = 0.0
	func _physics_process(_d: float) -> void:
		position.x += v


## Notes in every picture where its left edge is in the world.
class Edge extends Node:
	var view: SubViewport
	var at: Array[float] = []
	func _init() -> void:
		process_priority = 1000
	func _process(_d: float) -> void:
		at.append(-view.canvas_transform.origin.x)


func run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		await _child()
		return
	var said := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "144", "-s", get_script().resource_path, "--", "child"], said, true)
	print(said[0])
	check("RESULT: PASS" in said[0] and not "ERROR" in said[0] and not "FAIL:" in said[0], "144 pictures a second: well")


func _child() -> void:
	for size: Vector2i in [Vector2i(480, 270), Vector2i(960, 540)]:
		var view := ActPixelView.new(size)
		root.add_child(view)
		var hero := Runner.new()
		hero.size = Vector2i(40, 100)
		var camera := ActCamera.new()
		camera.limits = Rect2i(0, 0, 9000, size.y)
		view.world.add_child(hero)
		view.world.add_child(camera)
		hero.place(Vector2(1000, 200))
		camera.follow(hero)
		await frames(40)
		var smooth := size.y >= 540
		check(Even.on() == smooth and hero.is_physics_interpolated() == smooth, "%s: %s" % [size, "glides" if Even.on() else "whole steps"])
		if smooth:
			await _glides(view, hero, camera)
		view.queue_free()
		await frames(2)
	check(not Even.on(), "and when the picture is gone, the engine is as it was")


func _glides(view: ActPixelView, hero: Runner, camera: ActCamera) -> void:
	var edge := Edge.new()
	edge.view = view.small
	view.add_child(edge)
	hero.v = 5.0
	await frames(80)
	var ways: Array[float] = []
	for i in range(-30, 0):
		ways.append(edge.at[i] - edge.at[i - 1])
	check(ways.min() > 1.9 and ways.max() < 2.3, "the world goes %.2f to %.2f px a picture" % [ways.min(), ways.max()])
	var from: float = edge.at[-1]
	hero.v = 0.0
	hero.place(Vector2(7000, 200))
	camera.follow(hero)
	await frames(6)
	var to := float(camera.corner.x)
	check(to - from > 3000.0 and edge.at.slice(-20).all(func(x: float) -> bool: return absf(x - from) < 20.0 or absf(x - to) < 40.0), "after a door it is there, never on the way: %s" % [edge.at.slice(-20)])
