extends "res://street.gd"
## The ferry pier of our city when the sun goes down behind the towers.
func _init() -> void: time = "sunset"; place = "pier"
func _ready() -> void:
	super(); var p := PlaneMesh.new(); p.size = Vector2(1400, 1400); var w := MeshInstance3D.new(); w.name = "water"; w.mesh = p; w.position = Vector3(0, -1.55, -300); w.layers = 2; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)
	var m := ShaderMaterial.new(); m.shader = load("res://look/water.gdshader"); var v := FloorMirror.make(self, cam, -1.55, 640, env); w.material_override = m
	for k: Array in [["mirror", v.get_texture()], ["surf_n", picture("surf_n")], ["surf_d", picture("surf_d")], ["sun_to", sun.global_basis.z], ["sun_color", Vector3(24, 10.5, 3.6)], ["haze", Vector3(0.95, 0.50, 0.30)]]: m.set_shader_parameter(k[0], k[1])
	mat.far.set_shader_parameter("lit_part", 0.12); mat.far.set_shader_parameter("home_light", 0.7); mat.glass.set_shader_parameter("shop_light", 1.3); mat.glass.set_shader_parameter("lit_part", 0.24); mat.glass.set_shader_parameter("home_light", 0.9)
	# the mirror gets a sun without a shadow: nobody misses it in the waves, and the shadow need not be drawn twice
	var plain := sun.duplicate() as DirectionalLight3D; plain.shadow_enabled = false; plain.layers = 1 << 9; add_child(plain); sun.layers = 2; cam.cull_mask = 0xFFFFF & ~(1 << 9); v.eye.cull_mask = 9 | (1 << 9)
func _view() -> Array: return [Vector3(0.15, 1.72, 9.2), Vector3(0.95, 1.95, -10.0), 50.0]
