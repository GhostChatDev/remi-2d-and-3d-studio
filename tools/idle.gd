extends SceneTree
func _initialize(): _go.call_deferred()
func _go():
	var a := Time.get_ticks_msec()
	for i in 10000: await physics_frame
	print("10000 empty steps ", Time.get_ticks_msec() - a, " ms")
	quit()
