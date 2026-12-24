extends RefCounted
## Puts the city people of ../people into the street. street.gd calls  fill(world, soft)  when it finds this file.
## facts.people says who stands where: x, y, z, turn, who, move, part of the step. soft.call(i) is the baked light at that place.
const LEAST := {"day": Vector3(0.27, 0.29, 0.36), "night": Vector3(0.32, 0.29, 0.31)}      # nobody gets less than this: a good quarter of the open sky, or a dark coat under an awning is only a hole in the picture
static var _made := {}
static func fill(world: Node3D, soft: Callable) -> void:
	if not ResourceLoader.exists("res://people/person.gd"): print("FOLK none: copy ../people into people/ (README.md)"); return
	var maker: Script = load("res://people/person.gd"); var light: Script = load("res://people/light/city_light.gd") if ResourceLoader.exists("res://people/light/city_light.gd") else null; var n := 0
	for i in world.facts.people.size():
		var q: Array = world.facts.people[i]; if q.size() < 7: continue
		var p: Node3D = maker.make(q[4]); if p.get("head") == null: continue
		world.add_child(p); p.position = Vector3(q[0], q[1], q[2]); p.rotation.y = q[3]; p.move(q[5], 0.0); p.player.seek(p.player.get_animation(q[5]).length * float(q[6]), true)
		if OS.has_environment("STILL"): p.pose(q[5], q[6])
		if light != null and i > 0 and light.has(q[4]): light.dress(p)
		lit(p, (soft.call(i) as Vector3).clamp(LEAST.get(world.time, Vector3.ZERO), Vector3(1.3, 1.15, 1.35)), i == 0); n += 1
		if q[5] == "talk" or q[5] == "listen": p.look("smile", 0.6)
	print("FOLK ", n)
## The same soft light as the wall behind them: the shaders of ../people get one line more, their files stay as they are.
static func lit(p: Node3D, soft: Vector3, hero: bool) -> void:
	for o: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		o.layers = 12 if hero or p.position.z > -9.0 else 6      # 8: the wet road mirrors them, 4: true lamps shine on them at night
		for s in o.mesh.get_surface_count():
			var m := o.get_active_material(s); var out: Material = m if m != null and _made.values().has(m) else _made.get(m)      # changed already?
			if out == null and m is ShaderMaterial: out = _change(m)
			elif out == null and m is BaseMaterial3D and String(o.name).to_lower() != "head":
				var f := ShaderMaterial.new(); f.shader = load("res://look/person_far.gdshader"); f.set_shader_parameter("skin", (m as BaseMaterial3D).albedo_texture); f.set_shader_parameter("bumps", (m as BaseMaterial3D).normal_texture); f.set_shader_parameter("has_bumps", (m as BaseMaterial3D).normal_texture != null); out = f
			if out == null: continue
			_made[m] = out
			if o.material_override != null: o.material_override = out
			else: o.set_surface_override_material(s, out)
		o.set_instance_shader_parameter("street_soft", soft)
static func _change(m: ShaderMaterial) -> ShaderMaterial:
	var out: ShaderMaterial = m.duplicate(); var key := m.shader
	if not _made.has(key):
		var sh := Shader.new(); sh.code = m.shader.code.replace('#include "light_look.gdshaderinc"', FileAccess.get_file_as_string("res://people/light/light_look.gdshaderinc") if FileAccess.file_exists("res://people/light/light_look.gdshaderinc") else "")
		if "AO_LIGHT_AFFECT =" in sh.code: sh.code = sh.code.replace("AO_LIGHT_AFFECT =", "IRRADIANCE = vec4(street_soft * mix(vec3(0.46, 0.43, 0.40), vec3(1.0), clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0)), 1.0);\n\tAO_LIGHT_AFFECT =")
		var first := sh.code.find("\nvoid "); if "street_soft" in sh.code: sh.code = sh.code.insert(first, "\ninstance uniform vec3 street_soft : instance_index(5) = vec3(0.4);")
		_made[key] = sh
	out.shader = _made[key]
	if out.next_pass is ShaderMaterial: out.next_pass = _change(out.next_pass)
	return out
