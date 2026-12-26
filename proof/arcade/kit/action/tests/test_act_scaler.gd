extends TestKit
## A picture that is drawn smaller: the world inside does not notice, a slow machine goes down by itself, a quick one up again, and a choice of the player stands.

var view: ActPixelView
var s: ActScaler


func run() -> void:
	view = ActPixelView.new(Vector2i(1920, 1080))
	root.add_child(view)
	var one := Node2D.new()
	one.position = Vector2(1900, 1000)
	view.world.add_child(one)
	s = ActScaler.on(view)
	s.set_process(false)                       # here the test says how long a picture took
	await frames(3)
	check(s.level == 0 and view.small.size == Vector2i(1920, 1080), "on a computer the whole picture first: %s" % view.small.size)
	var where := one.get_global_transform_with_canvas().origin
	s.choose("fast")
	await frames(2)
	check(view.small.size == Vector2i(960, 540) and view.size == Vector2i(1920, 1080), "fast: a quarter of the dots, %s" % view.small.size)
	check(view.small.get_visible_rect().size == Vector2(1920, 1080), "and the world inside is as large as before: %s" % view.small.get_visible_rect().size)
	check(one.get_global_transform_with_canvas().origin.distance_to(where) < 0.01, "whoever stands somewhere stands there still")
	_takes(1.0 / 20.0, 400)
	check(s.level == 3, "what the player chose stands: %d" % s.level)
	s.choose("fine")
	check(view.small.size == Vector2i(1920, 1080) and view._picture.material == null, "fine: all of it, and nothing is done to it")
	var was := root.size
	root.size = Vector2i(1280, 720)            # a picture that is not stretched up needs no sharpening: it would only cost time
	view.part = 0.67
	await frames(2)
	check(view._picture.material == null, "drawn as large as it is shown (%s): nothing is done to it" % view.small.size)
	root.size = Vector2i(2400, 1080)
	await frames(2)
	check(view._picture.material != null, "drawn smaller than it is shown: made crisp again")
	view.part = 1.0
	root.size = was
	await frames(2)
	s.choose("auto")
	s._goes(0)
	_takes(1.0 / 60.0, 3000)
	check(s.level == 0, "quick enough: it stays whole")
	_takes(1.0 / 40.0, 60)
	check(s.level == 1, "slow: a level down, %d" % s.level)
	_takes(1.0 / 40.0, 1000)
	check(s.level == 3, "still slow: as far as it goes, %d" % s.level)
	check(s.steady and Engine.max_fps == ActScaler.HALF, "and still slow there: an even 30")
	s.choose("auto")
	check(not s.steady and Engine.max_fps == 0, "chosen anew it tries again")
	s._goes(3)
	s._worst = 3
	_takes(1.0 / 60.0, 6000)
	check(s.level == 3, "a level that was too slow is not tried again and again: %d" % s.level)
	s.choose("auto")
	s._goes(2)
	_takes(1.0 / 60.0, 5000)
	check(s.level == 0, "a phone begins in the middle and climbs when it is quick: %d" % s.level)
	s._goes(1)
	_takes(1.0, 20)
	check(s.level == 1, "a pause while a room is loaded says nothing: %d" % s.level)
	_hitches()
	s.thirty(true)
	check(Engine.max_fps == ActScaler.HALF and 1.0 / Engine.max_fps > 1.0 / 60.0 * 1.5 and 1.0 / Engine.max_fps < 1.0 / 30.0, "30 pictures a second on a screen of 60, and none left out")
	_takes(1.0 / 30.0, 1500)
	check(s.level == 0, "then 30 is quick enough: %d" % s.level)
	s.thirty(false)
	check(Engine.max_fps == 0, "and back")
	s.paces(60)
	check(Engine.max_fps == ActScaler.WHOLE and Engine.max_fps < 90, "60: also on a screen of 120, which then shows every second one")
	s.paces(30)
	check(Engine.max_fps == ActScaler.HALF, "30")
	s.paces(0)
	check(Engine.max_fps == 0, "and as many as the screen shows")
	var pixels := ActPixelView.new()
	root.add_child(pixels)
	pixels.part = 0.5
	check(pixels.small.size == ActPixelView.SIZE, "a picture of pixels is never made smaller")


## One stutter, or a room that loads, is not held against the machine; a steady 30 is tried again in a new room.
func _hitches() -> void:
	s.choose("auto")
	s._goes(1)
	_takes(1.0 / 60.0, 200)
	s.times(0.24)
	_takes(1.0 / 60.0, ActScaler.LOOKS * 2)
	check(s.level <= 1, "one long stutter does not take a level away: %d" % s.level)
	s._goes(3)
	_takes(1.0 / 40.0, 400)
	check(s.steady, "too slow on the smallest: 30")
	s.settles()
	check(not s.steady and Engine.max_fps == s.whole, "a new room: 60 gets another chance")
	for i in ActScaler.SETTLES - 1:
		s.times(1.0 / 20.0)
	check(not s.steady, "and what stutters in the first seconds does not count")
	s.choose("auto")
	s._goes(1)


func _takes(delta: float, n: int) -> void:
	for i in n:
		if s.choice == "auto" and delta <= ActScaler.PAUSE:
			s.times(delta)
