class_name LgtLamp
extends RefCounted
## A lamp of a LgtPlace. It is counted in the sum of the place, not in the engine. Change it when you like, the place sees it in the next picture:
##   var l := place.lamp(Vector3(2, 2, 0), "ffb35c", 1.6, 5.0);  l.power = 1.4 + 0.2 * sin(t);  l.off()

var at := Vector3.ZERO
var colour := Color.WHITE
var power: float = 1.0               ## right beside the lamp; half of it at a third of the reach
var reach: float = 5.0               ## metres to the end of its light
var gone: bool = false
var part: float = 1.0                ## set by the place: less than 1 while it comes in or goes out among more than 8
var node: OmniLight3D                ## a lamp of the engine that is followed: place, colour, power and falloff come from it


## Takes it out of the place.
func off() -> void:
	gone = true


func _light() -> Vector4:
	if node != null:
		var c := node.light_color.srgb_to_linear() * node.light_energy
		return Vector4(c.r, c.g, c.b, maxf(node.omni_attenuation, 0.01))
	var o := colour.srgb_to_linear() * power
	return Vector4(o.r, o.g, o.b, 0.0)


func _place() -> Vector4:
	var p := node.global_position if node != null else at
	return Vector4(p.x, p.y, p.z, maxf(node.omni_range if node != null else reach, 0.01))


## False when it does nothing now: hidden, out of the tree, without power.
func _on() -> bool:
	if gone or (node != null and not is_instance_valid(node)):
		return false
	return node.is_visible_in_tree() and node.light_energy > 0.0 if node != null else power > 0.0
