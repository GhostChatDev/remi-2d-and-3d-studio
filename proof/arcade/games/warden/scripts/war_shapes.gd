class_name WarShapes
extends RefCounted
## How the things look that can be used, opened, carried or thrown, and the bodies they push with. WarThings moves them.

const LOOSE_SIZE: Dictionary = {"key": Vector3(0.72, 0.72, 0.72), "block": Vector3(1.5, 1.5, 1.5), "jar": Vector3(0.5, 0.62, 0.5), "crate": Vector3(1.05, 1.05, 1.05)}
const LOOSE_KG: Dictionary = {"key": 60.0, "block": 55.0, "jar": 5.0, "crate": 14.0}


static func part(t: WarThings.Thing, make: Callable) -> Node3D:
	var b := WarBuild.new(null, int(absf(t.at.x * 31.0 + t.at.z * 7.0)))
	make.call(b)
	var n: Node3D = WarArms._node(b)
	t.node.add_child(n)
	return n


static func solid(t: WarThings.Thing, size: Vector3, mid: Vector3, layer: int = WarWorld.LAYER) -> AnimatableBody3D:
	var a := AnimatableBody3D.new()
	a.sync_to_physics = false
	a.collision_layer = layer
	a.collision_mask = 0
	var s := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = size
	s.shape = f
	s.position = mid
	a.add_child(s)
	t.node.add_child(a)
	t.body = a
	return a


static func draw_hearth(t: WarThings.Thing) -> void:
	part(t, func(b: WarBuild) -> void:
		b.turned(Vector3.ZERO, [[0, 0.95], [0.16, 0.92], [0.18, 0.60], [0.30, 0.55]], 9, WarRuins.STONE_DARK, false)
		for i in 7:
			var a: float = TAU * i / 7.0
			b.box(Vector3(cos(a) * 0.72, 0.24, sin(a) * 0.72), Vector3(0.30, 0.26, 0.24), WarRuins.STONE, Basis(Vector3.UP, -a), false, 0.05))
	t.spin = part(t, func(b: WarBuild) -> void:
		b.glow = 2.2
		for i in 5:
			var a: float = TAU * i / 5.0
			b.turned(Vector3(cos(a) * 0.17, 0.22, sin(a) * 0.17), [[0, 0.16], [0.30 + 0.06 * (i % 3), 0.12], [0.75 + 0.16 * (i % 2), 0.0]], 5, Color(1.0, 0.52, 0.14, 0.0), false, Vector3(cos(a), 0, sin(a)) * -0.10)
		b.turned(Vector3(0, 0.22, 0), [[0, 0.14], [0.4, 0.13], [0.95, 0.0]], 5, Color(1.0, 0.85, 0.40, 0.0), false))
	var o := OmniLight3D.new()
	o.position.y = 1.3
	o.light_color = Color(1.0, 0.66, 0.32)
	o.omni_range = 9.0
	o.light_energy = 3.0
	o.distance_fade_enabled = true
	o.distance_fade_begin = 40.0
	t.spin.add_child(o)


static func draw_gem(t: WarThings.Thing, color: Color, r: float) -> void:
	t.spin = part(t, func(b: WarBuild) -> void:
		b.glow = 2.0
		b.turned(Vector3(0, 0.55, 0), [[0, 0.0], [r * 1.5, r], [r * 3.6, 0.0]], 6, color, false)
		b.glow = 1.0
		for i in 3:
			var a: float = TAU * i / 3.0
			b.box(Vector3(cos(a) * r * 1.9, 0.55 + r * 1.6, sin(a) * r * 1.9), Vector3.ONE * r * 0.35, color, Basis(Vector3(1, 1, 0).normalized(), 0.8), false, 0.02))
	var o := OmniLight3D.new()
	o.position.y = 1.0
	o.light_color = color
	o.omni_range = 5.5
	o.light_energy = 2.2
	o.distance_fade_enabled = true
	o.distance_fade_begin = 40.0
	t.node.add_child(o)


static func draw_gate(t: WarThings.Thing) -> void:
	t.node.rotation.y = t.yaw
	var bars: AnimatableBody3D = solid(t, Vector3(t.wide, t.high, 0.3), Vector3(0, t.high * 0.5, 0))
	var b := WarBuild.new(null, 9)
	var n: int = roundi(t.wide / 0.55)
	for i in n + 1:
		b.box(Vector3(-t.wide * 0.5 + t.wide * i / n, t.high * 0.5, 0), Vector3(0.10, t.high, 0.10), WarArms.OLD, Basis(Vector3.UP, 0.78), false, 0.02)
	for y: float in [0.5, t.high * 0.5, t.high - 0.4]:
		b.box(Vector3(0, y, 0), Vector3(t.wide, 0.16, 0.14), WarRuins.RUST, Basis.IDENTITY, false, 0.03)
	if t.by == "embers":
		b.glow = 0.25
		for i in 3:
			b.turned(Vector3((i - 1) * 1.25, 3.0 + (0.5 if i == 1 else 0.0), 0.12), [[0, 0.0], [0.34, 0.22], [0.8, 0.0]], 6, Color(0.5, 0.42, 0.34, 0.0), false)
	bars.add_child(WarArms._node(b))


## Hangs upright on its hinge until the lever lets it down towards the south.
static func draw_bridge(t: WarThings.Thing) -> void:
	var deck: AnimatableBody3D = solid(t, Vector3(t.wide, 0.3, t.high), Vector3(0, -0.15, t.high * 0.5))
	var b := WarBuild.new(null, 9)
	var n: int = roundi(t.high / 0.62)
	for i in n:
		b.box(Vector3(0, -0.12, (i + 0.5) * t.high / n), Vector3(t.wide * (0.97 + 0.03 * (i % 2)), 0.16, t.high / n * 0.93), WarRuins.WOOD.lightened(0.03 * (i % 3)), Basis.IDENTITY, false, 0.03)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * t.wide * 0.42, -0.28, t.high * 0.5), Vector3(0.2, 0.2, t.high), WarRuins.BARK, Basis.IDENTITY, false, 0.03)
	deck.add_child(WarArms._node(b))


static func draw_lever(t: WarThings.Thing) -> void:
	t.node.rotation.y = t.yaw
	part(t, func(b: WarBuild) -> void:
		b.box(Vector3(0, 0.35, 0), Vector3(0.5, 0.7, 0.6), WarRuins.STONE_DARK, Basis.IDENTITY, false))
	t.spin = part(t, func(b: WarBuild) -> void:
		b.box(Vector3(0, 0.45, 0), Vector3(0.09, 0.95, 0.09), WarRuins.RUST, Basis.IDENTITY, false, 0.02)
		b.glow = 1.0
		b.box(Vector3(0, 0.95, 0), Vector3(0.2, 0.2, 0.2), WarRuins.AMBER, Basis.IDENTITY, false, 0.05))
	t.spin.position.y = 0.6


static func draw_plate(t: WarThings.Thing) -> void:
	part(t, func(b: WarBuild) -> void:
		b.turned(Vector3(0, -0.2, 0), [[0, t.wide + 0.35], [0.28, t.wide + 0.25]], 12, WarRuins.STONE_DARK, false))
	t.spin = part(t, func(b: WarBuild) -> void:
		b.turned(Vector3(0, -0.05, 0), [[0, t.wide], [0.26, t.wide * 0.94]], 12, WarRuins.STONE_COLD.lightened(0.15), false)
		b.glow = 1.2
		b.turned(Vector3(0, 0.2, 0), [[0, t.wide * 0.5], [0.03, t.wide * 0.42]], 4, WarRuins.TEAL, false))


static func draw_wind(t: WarThings.Thing) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = t.wide
	c.bottom_radius = t.wide * 0.8
	c.height = t.high
	c.radial_segments = 14
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	m.mesh = c
	m.position.y = t.high * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://games/warden/shaders/war_wind.gdshader")
	mat.set_shader_parameter("high", t.high)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.node.add_child(m)


static func draw_loose(t: WarThings.Thing) -> void:
	var size: Vector3 = LOOSE_SIZE[t.kind]
	var r := RigidBody3D.new()
	r.collision_layer = WarWorld.LAYER_THING
	r.collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING | WarWorld.LAYER_HERO | WarWorld.LAYER_FOE
	r.mass = LOOSE_KG[t.kind]
	r.continuous_cd = true
	var s := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = size
	s.shape = f
	s.position.y = 0.0
	r.add_child(s)
	var stuff := PhysicsMaterial.new()
	stuff.friction = 0.75
	r.physics_material_override = stuff
	if t.kind == "block":
		r.angular_damp = 8.0
		r.linear_damp = 1.2
		r.axis_lock_angular_x = true
		r.axis_lock_angular_z = true
	t.node.position = Vector3.ZERO
	r.position = t.at + Vector3(0, size.y * 0.5 + 0.05, 0)
	var b := WarBuild.new(null, int(absf(t.at.x * 31.0 + t.at.z * 7.0)))
	match t.kind:
		"key":
			b.box(Vector3.ZERO, size, WarRuins.STONE_COLD.lightened(0.1), Basis.IDENTITY, false, 0.09)
			b.glow = 1.3
			for n: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
				b.box(n * 0.355, Vector3.ONE * 0.22, WarRuins.TEAL, Basis(n, 0.78), false, 0.03)
		"block":
			b.box(Vector3.ZERO, size, WarRuins.STONE.lightened(0.05), Basis.IDENTITY, false, 0.12)
			b.box(Vector3.ZERO, Vector3(1.53, 0.24, 1.53), WarRuins.RUST, Basis.IDENTITY, false, 0.04)
		"jar":
			b.turned(Vector3(0, -0.31, 0), [[0, 0.15], [0.12, 0.24], [0.36, 0.25], [0.48, 0.13], [0.54, 0.16], [0.62, 0.17]], 9, Color(0.66, 0.42, 0.28, 0.0), false)
		"crate":
			b.box(Vector3.ZERO, size * 0.94, WarRuins.WOOD.lightened(0.12), Basis.IDENTITY, false, 0.03)
			for x: float in [-0.48, 0.48]:
				for y: float in [-0.48, 0.48]:
					b.box(Vector3(x, 0, y), Vector3(0.13, 1.06, 0.13), WarRuins.WOOD, Basis.IDENTITY, false, 0.03)
					b.box(Vector3(0, x, y), Vector3(1.06, 0.13, 0.13), WarRuins.WOOD, Basis.IDENTITY, false, 0.03)
	r.add_child(WarArms._node(b))
	t.node.add_child(r)
	t.body = r
