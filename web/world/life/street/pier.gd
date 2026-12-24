extends "res://sunset.gd"
## The ferry pier in the evening, alive: the ferry comes, stands at the pier and leaves; gulls circle and sit on the planks.
var ferry := CityRide.new()
var gulls := CityBirds.new()


func _life() -> void:
	super()
	for n: String in ["ferry", "gulls"]:
		var o: Node3D = still.find_child(n, true, false)
		if o == null:
			push_error("made/pier.glb is older than the living pier: build it again (look/make/all.sh pier)")
		elif n == "gulls":
			o.queue_free()                                   # the painted ones make room for those that fly
		else:
			add_child(ferry)
			o.reparent(ferry, false)                          # she keeps the place she was built at, the ride moves it
	var ahead := Vector3(-cos(0.32), 0, sin(0.32))           # the way she looks, see make/pier.py
	var berth := Vector3(-15.0, 0, 19.5)                     # from where she was built to her place at the head of the pier
	ferry.from = berth - ahead * 170.0
	ferry.to = berth + ahead * 150.0
	ferry.halt = 170.0 / 320.0
	ferry.halt_s = 40.0
	ferry.speed = 6.0
	ferry.sway = 0.05
	ferry.rest = Vector2(20, 40)
	gulls.tint = Color("d9d8d2")
	gulls.light = Color(0.62, 0.50, 0.46)
	gulls.size = 1.9
	gulls.add_ring(Vector3(9, 9, -34), 9.0, 5)
	gulls.add_ring(Vector3(-10, 12, -44), 12.0, 4)
	gulls.add_ring(Vector3(24, 14, -60), 10.0, 3)
	add_child(gulls)
