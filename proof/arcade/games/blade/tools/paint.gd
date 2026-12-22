extends SceneTree
## Paints places and tiles of the game into games/blade/art. No screen needed. From proof/arcade:
##   godot --headless -s games/blade/tools/paint.gd      then: godot --headless --import


func _initialize() -> void:
	for which in BlaPlace.NAMES:
		BlaPainter.place(which).save_png(BlaPlace.file(which))
		BlaTiles.paint(which).save_png(BlaTiles.file(which))
		print("painted ", which)
	quit()
