class_name InkStage
extends Node3D
## The quay on fight day: three painted sheets, a drawn floor, nothing that needs a lamp.

const DIR := "res://kit/rig/ink/"
var sheets: Dictionary[String, ShaderMaterial] = {}
var sheets_node: Dictionary[String, MeshInstance3D] = {}
var floor_paint: ShaderMaterial


static func make(folder: String) -> InkStage:
	var s := InkStage.new()
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9cfc6")
	world.environment = e
	s.add_child(world)
	s._sheet("sky", folder, Vector2(80, 40), Vector3(-2.0, 6.2, -44), 1, 0.0, -3)
	s._sheet("yard", folder, Vector2(32, 15), Vector3(0, 7.3, -15), 1, 0.12, -2)
	s._sheet("crowd", folder, Vector2(16, 3), Vector3(0.2, 1.46, -4.9), 3, 0.30, -1)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 11.0)
	ground.mesh = plane
	ground.position = Vector3(0, 0, 0.6)
	s.floor_paint = ShaderMaterial.new()
	s.floor_paint.shader = load(DIR + "ink_floor.gdshader")
	ground.material_override = s.floor_paint
	s.add_child(ground)
	return s


func _sheet(id: String, folder: String, size: Vector2, at: Vector3, rows: int, haze: float, order: int) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.position = at
	var p := ShaderMaterial.new()
	p.shader = load(DIR + "ink_flat.gdshader")
	p.render_priority = order
	p.set_shader_parameter("sheet", RigInk.picture(folder + id + ".png"))
	p.set_shader_parameter("rows", float(rows))
	p.set_shader_parameter("haze_much", haze)
	m.material_override = p
	m.sorting_offset = float(order) * 10.0
	add_child(m)
	sheets[id] = p
	sheets_node[id] = m


## Which drawing the crowd shows: 0 and 1 waiting, 2 cheering.
func crowd(row: int) -> void:
	sheets.crowd.set_shader_parameter("row", float(row))


func swap(much: float) -> void:
	for m: ShaderMaterial in sheets.values() + [floor_paint]:
		m.set_shader_parameter("swap", much)
