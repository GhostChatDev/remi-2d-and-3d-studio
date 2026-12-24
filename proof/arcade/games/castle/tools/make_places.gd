extends SceneTree
## Paints the rooms of the castle and its tiles into games/castle/art. From proof/arcade:
##   godot --headless -s games/castle/tools/make_places.gd         then godot --headless --import


func _initialize() -> void:
	for zone in CasPlaces.ZONES:
		var start := Time.get_ticks_msec()
		CasPlaces.paint(zone).save_png("res://games/castle/art/%s_back.png" % zone)
		CasPlaces.tiles(zone).save_png("res://games/castle/art/%s_tiles.png" % zone)
		print("%s: %d ms" % [zone, Time.get_ticks_msec() - start])
	quit()
