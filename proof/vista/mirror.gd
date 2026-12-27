class_name Mirror
extends SubViewport
## A second camera under the water: the first one, turned over at the surface. Its picture is what the water shows.

var high: float = 0.0
var eye := Camera3D.new()


func _init(of_high: float) -> void:
	high = of_high
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(eye)


func _process(_d: float) -> void:
	var main := get_parent().get_viewport().get_camera_3d()
	if main == null:
		return
	size = Vector2i(get_parent().get_viewport().get_visible_rect().size * 0.75)
	eye.fov = main.fov
	eye.near = main.near
	eye.far = main.far
	eye.cull_mask = main.cull_mask & ~2                    # layer 2: the water itself, the light in the air, the lens
	var b := main.global_transform.basis
	var over := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	eye.global_transform = Transform3D(Basis(-over.call(b.x), over.call(b.y), over.call(b.z)), Vector3(main.global_position.x, 2.0 * high - main.global_position.y, main.global_position.z))
