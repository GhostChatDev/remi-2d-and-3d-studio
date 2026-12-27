extends SceneTree
func _init():
	print("yard ", RoomYard.build().mesh.surface_get_arrays(0)[0].size() / 3)
	for l in [RoomPeople.HERO, RoomPeople.FOE]:
		var a = RigBody3.build(l).skin.mesh.surface_get_arrays(0)
		print((a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[0].size()) / 3)
	quit()
