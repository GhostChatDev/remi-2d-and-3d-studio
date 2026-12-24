class_name WarArms
extends RefCounted
## Weapons and shields of the foes, made of blocks. make() gives [node, far end]; -Z runs out of the fist.

const STEEL := Color(0.62, 0.68, 0.74, 0.0)
const OLD := Color(0.42, 0.50, 0.48, 0.0)
const WOOD := Color(0.36, 0.26, 0.20, 0.0)
const GOLD := Color(0.80, 0.58, 0.26, 0.0)


static func make(kind: String) -> Array:
	var b := WarBuild.new(null, 3)
	var tip := Vector3(0, 0, -1.0)
	match kind:
		"hook":
			b.box(Vector3(0, 0, -0.12), Vector3(0.045, 0.05, 0.62), WOOD, Basis.IDENTITY, false, 0.01)
			b.box(Vector3(0, 0.05, -0.58), Vector3(0.022, 0.20, 0.46), OLD, Basis(Vector3.RIGHT, 0.18), false, 0.01)
			b.box(Vector3(0, -0.07, -0.84), Vector3(0.022, 0.24, 0.10), OLD, Basis(Vector3.RIGHT, -0.5), false, 0.01)
			tip = Vector3(0, 0.05, -0.88)
		"spear":
			b.box(Vector3(0, 0, -0.35), Vector3(0.05, 0.05, 1.9), WOOD, Basis.IDENTITY, false, 0.01)
			b.box(Vector3(0, 0, -1.42), Vector3(0.03, 0.17, 0.36), STEEL, Basis.IDENTITY, false, 0.012)
			b.box(Vector3(0, 0, -1.66), Vector3(0.025, 0.08, 0.20), STEEL, Basis.IDENTITY, false, 0.012)
			tip = Vector3(0, 0, -1.74)
		"lamp":
			b.box(Vector3(0, 0, -0.30), Vector3(0.045, 0.045, 1.7), WOOD, Basis.IDENTITY, false, 0.01)
			b.box(Vector3(0, -0.10, -1.12), Vector3(0.04, 0.26, 0.05), GOLD, Basis.IDENTITY, false, 0.01)
			b.glow = 2.4
			b.box(Vector3(0, -0.26, -1.12), Vector3(0.15, 0.20, 0.15), Color(1.0, 0.78, 0.36, 0.0), Basis.IDENTITY, false, 0.03)
			b.glow = 0.0
			b.box(Vector3(0, -0.14, -1.12), Vector3(0.20, 0.04, 0.20), GOLD, Basis.IDENTITY, false, 0.01)
			tip = Vector3(0, -0.2, -1.2)
		"hammer":
			b.box(Vector3(0, 0, -0.35), Vector3(0.07, 0.07, 1.3), WOOD, Basis.IDENTITY, false, 0.012)
			b.box(Vector3(0, 0, -1.05), Vector3(0.36, 0.62, 0.36), Color(0.52, 0.50, 0.47, 0.6), Basis.IDENTITY, false, 0.05)
			b.box(Vector3(0, 0, -1.05), Vector3(0.39, 0.12, 0.39), OLD, Basis.IDENTITY, false, 0.02)
			tip = Vector3(0, 0.2, -1.2)
		"greatsword":
			b.box(Vector3(0, 0, 0.06), Vector3(0.035, 0.04, 0.40), WOOD, Basis.IDENTITY, false, 0.01)
			b.box(Vector3(0, 0, -0.15), Vector3(0.05, 0.36, 0.05), GOLD, Basis.IDENTITY, false, 0.012)
			b.box(Vector3(0, 0, -0.80), Vector3(0.022, 0.13, 1.26), STEEL, Basis.IDENTITY, false, 0.010)
			b.box(Vector3(0, 0, -1.48), Vector3(0.018, 0.08, 0.14), STEEL, Basis.IDENTITY, false, 0.010)
			b.box(Vector3(0, 0, -0.62), Vector3(0.030, 0.035, 0.82), OLD, Basis.IDENTITY, false, 0.008)
			tip = Vector3(0, 0, -1.55)
	return [_node(b), tip]


## A tall shield for the left arm. Its face looks along -Z.
static func shield() -> Node3D:
	var b := WarBuild.new(null, 5)
	b.box(Vector3(0, 0, 0), Vector3(0.62, 1.06, 0.07), Color(0.46, 0.40, 0.33, 0.0), Basis.IDENTITY, false, 0.03)
	for x: float in [-0.29, 0.29]:
		b.box(Vector3(x, 0, -0.02), Vector3(0.07, 1.10, 0.10), GOLD, Basis.IDENTITY, false, 0.02)
	for y: float in [-0.52, 0.0, 0.52]:
		b.box(Vector3(0, y, -0.02), Vector3(0.64, 0.07, 0.10), GOLD, Basis.IDENTITY, false, 0.02)
	b.glow = 0.7
	b.box(Vector3(0, 0.0, -0.07), Vector3(0.16, 0.16, 0.06), Color(0.45, 1.0, 0.88, 0.0), Basis(Vector3.BACK, PI * 0.25), false, 0.02)
	return _node(b)


static func _node(b: WarBuild) -> Node3D:
	var hold := Node3D.new()
	for key: Vector3i in b.batches:
		var n: MeshInstance3D = WarBuild.mesh_node(b.batches[key], hold, 0.0)
		n.visibility_range_end_margin = 0.0
	return hold
