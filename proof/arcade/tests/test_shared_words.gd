extends TestKit
## Words that two kits share without knowing each other. No kit names a class of another, so only here can one see that they agree.


class Doll extends Node2D:
	signal moved(what: String, how: Dictionary)


func run() -> void:
	await _picture()


## The picture of the action kit and the ear of the sound kit.
func _picture() -> void:
	var view := ActPixelView.new(Vector2i(480, 270))
	root.add_child(view)
	var cam := Camera2D.new()
	view.world.add_child(cam)
	cam.position = Vector2(5000, 300)
	cam.force_update_scroll()
	await frames(2)
	var middle := root.get_visible_rect().size * 0.5
	check(view.small.is_in_group(SndBox.PICTURE), "ActPixelView is in the group '%s'" % SndBox.PICTURE)
	check((SndBox.heard_at(cam.position) as Vector2).distance_to(middle) < 4.0, "what stands in the middle of its picture is heard in the middle of the window, far into the room too: %s" % SndBox.heard_at(cam.position))
	view.free()
