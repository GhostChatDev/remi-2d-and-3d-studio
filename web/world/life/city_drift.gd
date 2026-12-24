class_name CityDrift
extends Node3D
## Steam that rises and leaves that the wind carries. Nothing is worked out in script: the graphics card moves them, one call for each kind.
##   var d := CityDrift.new(); add_child(d)
##   d.add_steam(Vector3(-2.9, 0, -13), 1.0)                                    # a grid in the road; 1.0 = as high as a man and a half
##   d.add_leaves(AABB(Vector3(8, 0, -40), Vector3(4, 4.5, 34)), 40)            # they fall in this box and are blown along
##   d.wind = Vector3(-0.8, 0, 0.35)                                            # metres a second
##   d.steam_light = Color(0.75, 0.78, 0.82)                                    # darker at night

const PUFFS: int = 11                  ## soft cards in one cloud of steam

var wind := Vector3(-0.8, 0, 0.35)
var steam_light := Color(0.75, 0.78, 0.82)
var much: float = 1.0                  ## share of it (see CityBudget)
var layers: int = 1
var tones: Array[Color] = [Color("8a6a24"), Color("a4862e"), Color("6e4a20"), Color("7c7a2c"), Color("94541e")]
var clock: float = 0.0

var _steam: Array = []
var _leaves: Array = []
var _shown: Array[MultiMeshInstance3D] = [null, null]
var _dice := RandomNumberGenerator.new()


func add_steam(at: Vector3, size: float = 1.0) -> void:
	for i in PUFFS:
		_steam.append([at, Color(float(i) / PUFFS, _dice.randf(), size, 0)])
	_forget()


func add_leaves(box: AABB, count: int) -> void:
	for i in count:
		_leaves.append([box, Color(_dice.randf(), _dice.randf(), _dice.randf(), _dice.randf_range(0.7, 1.35))])
	_forget()


func _forget() -> void:
	for i in 2:
		if _shown[i] != null:
			_shown[i].queue_free()
			_shown[i] = null


func _process(dt: float) -> void:
	clock += dt
	for i in 2:
		var rows: Array = [_steam, _leaves][i]
		if rows.is_empty():
			continue
		if _shown[i] == null:
			_shown[i] = _make(rows, i == 0)
		var o := _shown[i]
		o.multimesh.visible_instance_count = roundi(rows.size() * much) if i == 1 else (rows.size() if much > 0.0 else 0)
		o.visible = much > 0.0
		o.layers = layers
		var m := o.material_override as ShaderMaterial
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("wind", wind)
		m.set_shader_parameter("light", steam_light)


func _make(rows: Array, steam: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var card := QuadMesh.new()
	card.size = Vector2.ONE if steam else Vector2(0.09, 0.11)
	mm.mesh = card
	mm.instance_count = rows.size()
	var all := AABB()
	for i in rows.size():
		var at: Transform3D
		if steam:
			at = Transform3D(Basis.IDENTITY, rows[i][0])
		else:
			var b: AABB = rows[i][0]
			at = Transform3D(Basis.from_scale(b.size), b.position)      # the box itself; the shader finds the place in it
		mm.set_instance_transform(i, at)
		mm.set_instance_custom_data(i, rows[i][1])
		mm.set_instance_color(i, Color.WHITE if steam else tones[i % tones.size()])
		var here := AABB(at.origin - Vector3(2, 1, 2), Vector3(4, 8, 4)) if steam else (rows[i][0] as AABB).grow(1.0)
		all = here if i == 0 else all.merge(here)
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.custom_aabb = all
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ShaderMaterial.new()
	p.shader = load((get_script() as Script).resource_path.get_base_dir() + ("/steam.gdshader" if steam else "/leaf_fall.gdshader"))
	o.material_override = p
	add_child(o)
	return o
