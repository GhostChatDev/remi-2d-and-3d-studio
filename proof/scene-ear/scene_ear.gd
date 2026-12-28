extends RefCounted
## A deliberately small proof. Files stay in this proof's own user:// folder.

const PATHS := {"2d": "user://remi_scene_ear_2d.tscn", "3d": "user://remi_scene_ear_3d.tscn"}
const OBJECT := "Object"
var save_dir := "user://"
var scene: Node
var kind := ""
var selected := false


func fresh(dimension: String) -> bool:
	if not PATHS.has(dimension):
		return false
	_clear()
	kind = dimension
	scene = Node2D.new() if kind == "2d" else Node3D.new()
	scene.name = "Room"
	if kind == "2d":
		var object := Polygon2D.new()
		object.name = OBJECT
		object.color = Color("69be7c")
		object.polygon = PackedVector2Array([Vector2(-50, -50), Vector2(50, -50), Vector2(50, 50), Vector2(-50, 50)])
		scene.add_child(object)
		object.owner = scene
	else:
		var object := MeshInstance3D.new()
		object.name = OBJECT
		object.mesh = BoxMesh.new()
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("69be7c")
		object.material_override = material
		scene.add_child(object)
		object.owner = scene
		var camera := Camera3D.new()
		camera.name = "Camera"
		camera.position = Vector3(0, 3, 8)
		camera.rotation_degrees.x = -20
		scene.add_child(camera)
		camera.owner = scene
		camera.current = true
		var light := DirectionalLight3D.new()
		light.name = "Light"
		light.rotation_degrees = Vector3(-50, -30, 0)
		scene.add_child(light)
		light.owner = scene
	return true


func choose() -> bool:
	selected = is_instance_valid(scene) and scene.has_node(OBJECT)
	return selected


func move_by(delta: Vector2) -> bool:
	if not selected or not is_instance_valid(scene) or not delta.is_finite():
		return false
	var object := scene.get_node_or_null(OBJECT)
	if object is Node2D:
		object.position += delta
	elif object is Node3D:
		object.position += Vector3(delta.x, 0, delta.y)
	else:
		return false
	return true


func save_scene() -> Error:
	if not is_instance_valid(scene) or not PATHS.has(kind):
		return ERR_UNCONFIGURED
	DirAccess.make_dir_recursive_absolute(save_dir)
	var packed := PackedScene.new()
	var error := packed.pack(scene)
	if error != OK:
		return error
	error = ResourceSaver.save(packed, save_dir.path_join(PATHS[kind].get_file()))
	if error == OK and OS.has_feature("web"):
		JavaScriptBridge.force_fs_sync()
	return error


func open_scene(dimension: String) -> Error:
	if not PATHS.has(dimension):
		return ERR_INVALID_PARAMETER
	var path := save_dir.path_join(PATHS[dimension].get_file())
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var packed := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null or not packed.can_instantiate():
		return ERR_FILE_CORRUPT
	var opened := packed.instantiate()
	var object := opened.get_node_or_null(OBJECT)
	if not ((dimension == "2d" and opened is Node2D and object is Node2D) or (dimension == "3d" and opened is Node3D and object is Node3D)):
		opened.free()
		return ERR_FILE_CORRUPT
	_clear()
	scene = opened
	kind = dimension
	return OK


func _clear() -> void:
	selected = false
	if is_instance_valid(scene):
		scene.free()
	scene = null
