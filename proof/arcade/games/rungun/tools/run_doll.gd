extends Node3D
## The model that stands for a small person of this game while the sheets are baked: a RigBody3 with a big head, a hat,
## a gun or an instrument. Legs and arms can come from two clips: "run~u45" runs with the arms aiming 45 degrees up.
## Only tools/bake_people.gd uses it; the game itself shows the finished sheets.

const AIMS: Dictionary = {"u90": 90.0, "u45": 45.0, "f": 0.0, "d45": -45.0, "d90": -90.0}

## Clips of this game in the form of RigClips. Metres and degrees.
const OWN: Dictionary = {
	"panic": {"kind": "loop", "keys": [      # only its arms are used: both hands high, waving
		[0.0, {"base": "stand", "s": [-4, 0, 0], "c": [-6, 0, 4], "h": [-14, 0, 6], "F": [0, 0, 1], "LW": [-0.36, 1.98, -0.10], "RW": [0.30, 1.86, 0.10], "el": [-1, 0, 0], "er": [1, 0, 0]}],
		[0.5, {"c": [-6, 0, -4], "h": [-14, 0, -6], "LW": [-0.30, 1.84, 0.12], "RW": [0.36, 2.00, -0.10]}],
		[1.0, {"c": [-6, 0, 4], "h": [-14, 0, 6], "LW": [-0.36, 1.98, -0.10], "RW": [0.30, 1.86, 0.10]}]]},
	"laugh": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0, -0.05, 0], "s": [-8, 0, 0], "c": [-14, 0, 0], "h": [-26, 0, 0], "LW": [-0.05, 1.10, -0.24], "RW": [0.07, 1.06, -0.25], "el": [-1, -0.3, 0.1], "er": [1, -0.3, 0.1]}],
		[0.5, {"p": [0, -0.10, 0], "s": [10, 0, 0], "c": [8, 0, 0], "h": [2, 0, 0], "LW": [-0.05, 1.02, -0.30], "RW": [0.07, 0.98, -0.31]}],
		[1.0, {"p": [0, -0.05, 0], "s": [-8, 0, 0], "c": [-14, 0, 0], "h": [-26, 0, 0], "LW": [-0.05, 1.10, -0.24], "RW": [0.07, 1.06, -0.25]}]]},
	"cower": {"kind": "loop", "keys": [
		[0.0, {"base": "crouch", "p": [0.01, -0.52, 0.03], "s": [26, 0, 0], "c": [20, 0, 0], "h": [40, 0, 0], "LW": [-0.12, 1.02, -0.30], "RW": [0.12, 1.02, -0.30], "el": [-1, 0, -0.4], "er": [1, 0, -0.4], "F": [0.4, 0.4, 0]}],
		[0.5, {"p": [-0.01, -0.50, 0.03], "c": [22, 0, 0]}], [1.0, {"p": [0.01, -0.52, 0.03], "c": [20, 0, 0]}]]},
	"sit": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "p": [0, -0.36, 0.16], "r": [0, -10, 0], "s": [6, 0, 0], "c": [4, 0, 0], "h": [2, 0, 0], "fl": [-0.12, 0, -0.38], "fr": [0.14, 0, -0.30], "tl": [0, 8, 0], "tr": [0, -10, 0], "LW": [-0.10, 0.86, -0.34], "RW": [0.12, 0.86, -0.32], "el": [-0.8, 0, 0.5], "er": [0.8, 0, 0.5]}],
		[0.5, {"c": [8, 0, 0], "h": [6, 4, 0]}], [1.0, {"c": [4, 0, 0], "h": [2, 0, 0]}]]},
	"tied": {"kind": "loop", "keys": [       # sits on the floor, hands behind the back
		[0.0, {"base": "stand", "p": [0, -0.80, 0.14], "r": [-8, -12, 0], "s": [10, 0, 0], "c": [8, 0, 0], "h": [4, 0, 0], "fl": [-0.10, 0.02, -0.72], "fr": [0.12, 0.02, -0.66], "tl": [-30, 0, 0], "tr": [-30, 0, 0], "kl": [0, 1, 0], "kr": [0, 1, 0], "L": [-0.10, -0.42, 0.18], "R": [0.10, -0.42, 0.18], "el": [-1, 0, 0.6], "er": [1, 0, 0.6]}],
		[0.25, {"c": [6, 10, 6], "h": [-6, 14, 8]}], [0.5, {"c": [10, 0, 0], "h": [10, 0, 0]}], [0.75, {"c": [6, -10, -6], "h": [-6, -14, -8]}], [1.0, {"c": [8, 0, 0], "h": [4, 0, 0]}]]},
	"play": {"kind": "loop", "keys": [       # blows an instrument held in front
		[0.0, {"base": "stand", "s": [-2, 0, 0], "c": [-4, 4, 0], "h": [-4, 0, 0], "LW": [-0.04, 1.34, -0.36], "RW": [0.08, 1.38, -0.26], "el": [-1, -0.6, 0], "er": [1, -0.6, 0], "F": [0.8, 0.8, 0]}],
		[0.5, {"p": [0, -0.06, 0], "c": [-10, 4, 0], "h": [-14, 0, 0], "LW": [-0.04, 1.42, -0.38], "RW": [0.08, 1.46, -0.26]}],
		[1.0, {"p": [0, -0.006, 0], "c": [-4, 4, 0], "h": [-4, 0, 0], "LW": [-0.04, 1.34, -0.36], "RW": [0.08, 1.38, -0.26]}]]},
	"hang": {"kind": "loop", "air": true, "keys": [
		[0.0, {"base": "air", "p": [0, 0.05, 0], "r": [4, -14, 0], "LW": [-0.20, 1.92, -0.06], "RW": [0.20, 1.92, -0.06], "el": [-1, -0.4, 0.2], "er": [1, -0.4, 0.2], "F": [1, 1, 0], "flh": [-0.10, -0.80, -0.16], "frh": [0.11, -0.86, 0.04]}],
		[0.5, {"flh": [-0.10, -0.86, 0.06], "frh": [0.11, -0.80, -0.18], "h": [16, 8, 0]}],
		[1.0, {"flh": [-0.10, -0.80, -0.16], "frh": [0.11, -0.86, 0.04], "h": [10, -4, 0]}]]},
	"flag": {"kind": "loop", "keys": [       # both hands on a pole, swung from side to side
		[0.0, {"base": "stand", "r": [0, -10, 4], "c": [-4, 0, 6], "h": [-8, 0, 0], "LW": [-0.18, 1.58, -0.30], "RW": [-0.04, 1.40, -0.32], "el": [-1, -0.4, 0], "er": [1, -0.4, 0], "F": [1, 1, 0]}],
		[0.5, {"r": [0, -10, -4], "c": [-4, 0, -6], "LW": [0.04, 1.40, -0.32], "RW": [0.24, 1.58, -0.30], "p": [0, -0.06, 0]}],
		[1.0, {"r": [0, -10, 4], "c": [-4, 0, 6], "LW": [-0.18, 1.58, -0.30], "RW": [-0.04, 1.40, -0.32], "p": [0, -0.006, 0]}]]},
	"salute": {"kind": "loop", "keys": [
		[0.0, {"base": "stand", "c": [-6, 0, 0], "h": [-2, 0, 0], "RW": [0.16, 1.66, -0.20], "er": [1, 0.1, -0.1], "F": [0.4, 0, 0]}], [0.5, {"c": [-8, 0, 0]}], [1.0, {"c": [-6, 0, 0]}]]},
	"fright": {"kind": "stun", "keys": [     # sees the heroes: jumps up with all limbs out
		[0.0, {"base": "stand", "p": [0, -0.16, 0], "h": [6, 0, 0]}],
		[0.3, {"p": [0, 0.10, 0.02], "s": [-10, 0, 0], "c": [-10, 0, 0], "h": [-18, 0, 0], "F": [0, 0, 1], "LW": [-0.55, 1.72, -0.1], "RW": [0.55, 1.72, -0.1], "el": [-1, 0, 0], "er": [1, 0, 0], "fl": [-0.34, 0.16, -0.16], "fr": [0.34, 0.14, -0.1], "tl": [20, 20, 0], "tr": [20, -20, 0]}],
		[0.7, {"p": [0, -0.02, 0.04], "fl": [-0.24, 0, -0.16], "fr": [0.24, 0, -0.1], "tl": [0, 20, 0], "tr": [0, -20, 0], "LW": [-0.48, 1.62, -0.2], "RW": [0.48, 1.62, -0.2]}],
		[1.0, {"p": [0, -0.06, 0.04]}]]},
	"kneel_fall": {"kind": "stun", "keys": [ # the slow way to go: knees, a hand at the chest, then flat on the face
		[0.0, {"base": "stand", "s": [-8, 0, 0], "c": [-8, 0, 0], "h": [-20, 0, 0], "R": [0.02, -0.2, -0.2]}],
		[0.35, {"p": [0, -0.42, -0.02], "s": [6, 0, 0], "c": [8, 0, 0], "h": [10, 0, 0], "fl": [-0.12, 0.02, 0.34], "fr": [0.12, 0.02, 0.30], "tl": [80, 0, 0], "tr": [80, 0, 0]}],
		[0.6, {"p": [0, -0.46, -0.04], "h": [-10, 14, 0]}],
		[0.85, {"p": [0, -0.82, -0.30], "r": [84, 0, 0], "s": [4, 0, 0], "c": [0, 0, 0], "hc": [-20, 30, 0], "L": [-0.3, 0.3, 0.0], "R": [0.3, 0.2, 0.0], "fl": [-0.12, 0.06, 0.52], "fr": [0.14, 0.06, 0.48]}],
		[1.0, {"p": [0, -0.84, -0.30]}]]},
}

var body: RigBody3
var gun: Node3D
var gun_kind: String = ""
var things: Dictionary = {}          # word in the look -> node on the head or the back
var look: Dictionary
var tip: Vector3 = Vector3.ZERO      # end of the gun, for tools that write it down
var _legs := PackedVector3Array()
var _arms := PackedVector3Array()


static func build(a_look: Dictionary) -> Node3D:
	var d: Node3D = (load("res://games/rungun/tools/run_doll.gd") as GDScript).new()
	d.make(a_look)
	return d


func make(a_look: Dictionary) -> void:
	look = {"head": 1.42, "hands": 1.35, "legs": 0.86, "shoe_big": 1.3, "height": 1.62, "limb": 1.12, "eyes": 1.5, "neck": 0.7}.merged(a_look, true)
	for k: String in look:
		if look[k] is String and (look[k] as String).begins_with("#"):
			look[k] = Color(look[k] as String)
	RigClips._raw().merge(OWN, true)
	for a: String in AIMS:
		for two: bool in [false, true]:
			RigClips._raw()[("g_" if two else "p_") + a] = {"kind": "loop", "keys": [[0.0, _aim_pose(AIMS[a], two)], [1.0, _aim_pose(AIMS[a], two)]]}
	body = RigBody3.build(look)
	add_child(body)
	_legs.resize(RigPose.COUNT)
	_arms.resize(RigPose.COUNT)
	for part: Array in look.get("wear", []):
		_wear(part)
	gun_kind = look.get("gun", "")
	gun = Node3D.new()
	add_child(gun)
	_make_gun()


## Arms that hold a gun along an angle. One hand far out (pistol), or two hands and the butt at the hip (big gun).
func _aim_pose(deg: float, two: bool) -> Dictionary:
	var d := Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))
	var up := clampf(deg / 90.0, -1.0, 1.0)
	var out := {"base": "aim", "r": [4 - up * 4, -24, 0], "s": [4 - up * 10, 6, 0], "c": [4 - up * 10, 8, 0], "h": [-deg * 0.42, -3, 0], "F": [0.9, 0.95, 0]}
	if two:
		var hip := Vector2(-0.06, 1.12)
		out["RW"] = [0.17, hip.y + d.y * 0.16, -(hip.x + d.x * 0.18)]
		out["LW"] = [0.05, hip.y + d.y * 0.50, -(hip.x + d.x * 0.50)]
		out["er"] = [1, -0.2, 0.8]
		out["el"] = [-0.8, -1, 0.1]
	else:
		out["RW"] = [0.10, 1.30 + d.y * 0.56, -(d.x * 0.62 + 0.04)]
		out["L"] = [-0.30, -0.34, -0.02]
		out["er"] = [0.6, -1, 0.1]
		out["el"] = [-0.8, 0, 1]
	return out


static func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func piece(mesh: Mesh, at: Vector3, c: Color, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = at
	n.rotation_degrees = turn
	n.material_override = mat(c)
	return n


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func tube(r0: float, r1: float, high: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = high
	c.radial_segments = 20
	return c


static func ball(r: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * squash
	return s


static func ring(r0: float, r1: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r0
	t.outer_radius = r1
	return t


## ["shako", main, trim, plume], ["tin", colour], ["muffs", colour, band], ["cap", main, peak], ["pack", main, straps], ["tank", main, trim], ["goggles", glass]
func _wear(part: Array) -> void:
	var on := BoneAttachment3D.new()
	body.skeleton.add_child(on)
	var back: bool = part[0] in ["pack", "tank", "drum", "tuba"]
	on.bone_idx = RigBones.CHEST if back else RigBones.HEAD
	var k: float = body.bones.size * (1.0 if back else float(look.head))
	var hold := Node3D.new()
	hold.scale = Vector3.ONE * k
	on.add_child(hold)
	var c := func(i: int) -> Color: return Color(part[i] as String) if i < part.size() else Color.WHITE
	match part[0]:
		"shako":
			hold.add_child(piece(tube(0.118, 0.140, 0.15), Vector3(0, 0.270, 0.018), c.call(1), Vector3(6, 0, 0)))
			hold.add_child(piece(tube(0.126, 0.122, 0.030), Vector3(0, 0.205, 0.012), c.call(2), Vector3(6, 0, 0)))
			hold.add_child(piece(tube(0.150, 0.146, 0.024), Vector3(0, 0.343, 0.026), c.call(2), Vector3(6, 0, 0)))
			hold.add_child(piece(box(Vector3(0.17, 0.014, 0.09)), Vector3(0, 0.193, -0.13), c.call(1), Vector3(14, 0, 0)))
			hold.add_child(piece(box(Vector3(0.07, 0.08, 0.03)), Vector3(0, 0.275, -0.12), c.call(2), Vector3(6, 0, 0)))
			hold.add_child(piece(ball(0.050, 1.5), Vector3(0, 0.410, -0.06), c.call(3), Vector3(-14, 0, 0)))
		"tin":
			hold.add_child(piece(ball(0.135, 0.85), Vector3(0, 0.150, 0.0), c.call(1)))
			hold.add_child(piece(tube(0.205, 0.130, 0.030), Vector3(0, 0.165, 0.0), c.call(1)))
		"cap":
			hold.add_child(piece(tube(0.118, 0.165, 0.075), Vector3(0, 0.205, 0.005), c.call(1), Vector3(-10, 0, 0)))
			hold.add_child(piece(tube(0.122, 0.120, 0.035), Vector3(0, 0.155, 0.005), c.call(2)))
			hold.add_child(piece(box(Vector3(0.16, 0.014, 0.09)), Vector3(0, 0.135, -0.13), c.call(2), Vector3(18, 0, 0)))
		"chef":
			hold.add_child(piece(tube(0.115, 0.125, 0.12), Vector3(0, 0.21, 0.01), c.call(1)))
			hold.add_child(piece(ball(0.165, 0.7), Vector3(0, 0.31, 0.02), c.call(1)))
			hold.add_child(piece(tube(0.122, 0.122, 0.035), Vector3(0, 0.16, 0.005), c.call(2)))
		"beret":
			hold.add_child(piece(ball(0.150, 0.42), Vector3(0.03, 0.185, 0.02), c.call(1), Vector3(-8, 0, -16)))
			hold.add_child(piece(ball(0.026), Vector3(0.03, 0.245, 0.02), c.call(1)))
		"muffs":
			for side: float in [-1.0, 1.0]:
				hold.add_child(piece(tube(0.078, 0.078, 0.06), Vector3(side * 0.120, 0.075, 0.0), c.call(1), Vector3(0, 0, 90)))
				hold.add_child(piece(tube(0.036, 0.036, 0.076), Vector3(side * 0.122, 0.075, 0.0), c.call(2), Vector3(0, 0, 90)))
			if part.size() > 3:
				hold.add_child(piece(ring(0.118, 0.142), Vector3(0, 0.10, 0.0), c.call(2), Vector3(90, 0, 0)))
		"goggles":
			hold.add_child(piece(tube(0.118, 0.116, 0.022), Vector3(0, 0.07, 0.0), Color("#2a2228")))
			for side: float in [-1.0, 1.0]:
				hold.add_child(piece(tube(0.036, 0.036, 0.03), Vector3(side * 0.044, 0.072, -0.108), c.call(1), Vector3(90, 0, 0)))
		"pack":
			hold.add_child(piece(box(Vector3(0.28, 0.30, 0.15)), Vector3(0, 0.06, 0.20), c.call(1)))
			hold.add_child(piece(tube(0.06, 0.06, 0.32), Vector3(0, 0.25, 0.20), c.call(2), Vector3(0, 0, 90)))
		"tank":
			for side: float in [-1.0, 1.0]:
				hold.add_child(piece(tube(0.07, 0.07, 0.34), Vector3(side * 0.08, 0.08, 0.20), c.call(1)))
				hold.add_child(piece(tube(0.04, 0.02, 0.07), Vector3(side * 0.08, 0.28, 0.20), c.call(2)))
		"tuba":
			hold.add_child(piece(tube(0.26, 0.10, 0.30), Vector3(0.02, 0.62, 0.10), c.call(1), Vector3(180, 0, 0)))
			hold.add_child(piece(ring(0.17, 0.27), Vector3(0, 0.06, 0.02), c.call(2), Vector3(70, 0, 30)))
			hold.add_child(piece(tube(0.05, 0.06, 0.40), Vector3(0.10, 0.34, 0.12), c.call(1)))
		"drum":
			hold.add_child(piece(tube(0.21, 0.21, 0.24), Vector3(0, -0.10, -0.30), c.call(1), Vector3(90, 0, 0)))
			for z: float in [-0.17, -0.43]:
				hold.add_child(piece(tube(0.22, 0.22, 0.03), Vector3(0, -0.10, z), c.call(2), Vector3(90, 0, 0)))
	things[part[0]] = on


## The gun lies along -Z of its node, the grip at 0.
func _make_gun() -> void:
	var dark := Color("#2b2f3a")
	var steel := Color("#8a96a8")
	match gun_kind:
		"pistol":
			gun.add_child(piece(box(Vector3(0.07, 0.09, 0.30)), Vector3(0, 0.05, -0.15), steel))
			gun.add_child(piece(box(Vector3(0.06, 0.16, 0.08)), Vector3(0, -0.03, 0.0), dark))
			gun.add_child(piece(box(Vector3(0.05, 0.05, 0.08)), Vector3(0, 0.055, -0.32), dark))
			tip = Vector3(0, 0.05, -0.38)
		"big":
			gun.add_child(piece(box(Vector3(0.12, 0.20, 0.52)), Vector3(0, 0.04, -0.12), dark))
			gun.add_child(piece(tube(0.075, 0.075, 0.36), Vector3(0, 0.06, -0.52), steel, Vector3(90, 0, 0)))
			gun.add_child(piece(tube(0.115, 0.115, 0.11), Vector3(0, 0.06, -0.72), Color("#e0a83c"), Vector3(90, 0, 0)))
			gun.add_child(piece(box(Vector3(0.09, 0.20, 0.12)), Vector3(0, -0.10, -0.24), Color("#e0a83c")))
			gun.add_child(piece(box(Vector3(0.07, 0.12, 0.16)), Vector3(0, 0.0, 0.20), Color("#7a4a30")))
			tip = Vector3(0, 0.06, -0.80)
		"rifle":
			gun.add_child(piece(box(Vector3(0.06, 0.09, 0.52)), Vector3(0, 0.02, -0.10), Color("#8a5a38")))
			gun.add_child(piece(tube(0.032, 0.032, 0.46), Vector3(0, 0.05, -0.52), dark, Vector3(90, 0, 0)))
			tip = Vector3(0, 0.05, -0.76)
		"bazooka":
			gun.add_child(piece(tube(0.085, 0.085, 0.95), Vector3(0, 0.10, -0.12), Color("#5f7048"), Vector3(90, 0, 0)))
			gun.add_child(piece(tube(0.13, 0.085, 0.14), Vector3(0, 0.10, 0.40), dark, Vector3(90, 0, 0)))
			gun.add_child(piece(tube(0.085, 0.12, 0.10), Vector3(0, 0.10, -0.62), dark, Vector3(90, 0, 0)))
			tip = Vector3(0, 0.10, -0.68)
		"ladle":
			gun.add_child(piece(tube(0.026, 0.026, 0.60), Vector3(0, 0, -0.26), Color("#c8d0dc"), Vector3(90, 0, 0)))
			gun.add_child(piece(ball(0.11, 0.8), Vector3(0, 0.02, -0.60), Color("#c8d0dc")))
		"knife":
			gun.add_child(piece(box(Vector3(0.03, 0.08, 0.36)), Vector3(0, 0, -0.26), Color("#e6eef8")))
			gun.add_child(piece(box(Vector3(0.05, 0.13, 0.05)), Vector3(0, 0, -0.07), Color("#e0a83c")))
		"trumpet":
			gun.add_child(piece(tube(0.030, 0.030, 0.55), Vector3(0, 0.03, -0.10), Color("#f0b840"), Vector3(90, 0, 0)))
			gun.add_child(piece(tube(0.13, 0.035, 0.20), Vector3(0, 0.03, -0.44), Color("#ffd860"), Vector3(90, 0, 0)))
			gun.add_child(piece(box(Vector3(0.05, 0.16, 0.18)), Vector3(0, 0.0, -0.08), Color("#c07a28")))
		"mop":
			gun.add_child(piece(tube(0.026, 0.026, 1.3), Vector3(0, 0, -0.45), Color("#a87848"), Vector3(90, 0, 0)))


## Shows a clip. "legs~arms" takes P, legs and feet from one and the rest from the other; the chest keeps the way it has in the arms clip.
func snap(clip: String, phase: String, t: float) -> void:
	var way := 0.0
	var aims := false
	if clip.contains("~"):
		var parts := clip.split("~")
		var legs: String = {"stand": "p_f", "sit": "sit", "air": "jump", "crouch": "crouch_aim"}.get(parts[0], parts[0])
		var arms := parts[1]
		aims = AIMS.has(arms)
		if aims:
			way = AIMS[arms]
			arms = ("g_" if gun_kind in ["big", "rifle", "bazooka"] else "p_") + arms
		RigClips.sample(legs, "active" if parts[0] == "air" else "loop", t, _legs)
		RigClips.sample(arms, phase, t, _arms)
		_merge_poses(parts[0] == "stand", t)
		if parts[0] == "crouch":
			_arms[RigPose.P].y = -0.47
		for i in RigPose.COUNT:
			body._shown[i] = _arms[i]
		body._pose.solve(body._shown)
		for c: RigTails.Chain in body._tails:
			RigTails.rest(c, body._pose, body._world())
		body._apply()
	else:
		body.snap(clip, phase, t)
	_place_gun(clip, way, aims)


func _merge_poses(stand: bool, t: float) -> void:
	var chest := RigPose.angles(_arms[RigPose.R]) * RigPose.angles(_arms[RigPose.S])
	for i: int in [RigPose.P, RigPose.R, RigPose.LF, RigPose.LT, RigPose.LK, RigPose.RF, RigPose.RT, RigPose.RK]:
		_arms[i] = _legs[i]
	if stand:
		_arms[RigPose.P] += Vector3(0, -0.018 + 0.018 * cos(t * TAU), 0)
	_arms[RigPose.S] = RigPose.to_angles(RigPose.angles(_arms[RigPose.R]).transposed() * chest)


func _place_gun(clip: String, way: float, aims: bool) -> void:
	gun.visible = gun_kind != "" and not clip in ["lie", "tied", "panic", "ko", "launched", "knockdown", "kneel_fall", "win", "hang", "climb", "sit", "cower", "fright", "throw_item"] and not clip.ends_with("~panic") and not clip.ends_with("~salute")
	var hand := body.joint("hand_r")
	if aims:
		gun.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(way)), hand)
	elif clip.ends_with("play"):
		gun.transform = Transform3D(Basis(Vector3.RIGHT, 0.18), hand + Vector3(0, 0.02, 0))
	else:       # it goes with the hand
		gun.transform = Transform3D(body._pose.turn[RigBones.HAND_R] * Basis(Vector3.RIGHT, -0.9), hand)
	if gun_kind == "ladle" or gun_kind == "knife":
		var pose := body._pose
		var fore := (hand - pose.place[RigBones.FARM_R]).normalized()
		gun.transform = Transform3D(Basis.looking_at(fore.lerp(Vector3.UP, 0.25).normalized(), Vector3.RIGHT), hand)
