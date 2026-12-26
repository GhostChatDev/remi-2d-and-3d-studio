class_name RoomPeople
extends RefCounted
## Three bodies of the kit `rig`: who walks, strikes and falls when. No rules of a fight, only the work that a fight gives a phone.

const WAYS: Array[Vector3] = [Vector3(3.4, 0, -2.6), Vector3(-3.6, 0, 2.2)]      ## where the two foes stand
const RUN: float = 5.2               ## metres a second
const REACH: float = 1.35            ## metres between two who fight
const BLOWS: Array[String] = ["sword_1", "sword_2", "sword_3"]
const STEPS: Dictionary = {"startup": 9, "active": 5, "recovery": 15}

const HERO: Dictionary = {"name": "Lamp keeper", "height": 1.72, "bulk": 0.96, "limb": 0.94, "skin": Color("c98f6b"), "hair": "bob", "hair_color": Color("e8e0d0"), "eye_color": Color("2f4a5a"),
	"top": "jacket", "top_color": Color("2f6f8a"), "top_trim": Color("f0c35a"), "vee": 0.10, "loose": 0.012, "sleeve": 0.42, "sleeve_loose": 0.016, "legs_color": Color("3a3547"), "trouser": 0.62, "trouser_loose": 0.022,
	"boot": 0.28, "boot_loose": 0.010, "shoe_color": Color("6b4630"), "belt_color": Color("f0c35a"), "scarf": 0.60, "scarf_color": Color("f0c35a")}
const FOE: Dictionary = {"name": "Gravel guard", "height": 1.84, "bulk": 1.25, "limb": 1.12, "shoulders": 1.16, "skin": Color("8a8f8a"), "hair": "none", "mask": "full", "mask_color": Color("d8d2c2"), "mask_trim": Color("7a3b46"), "glow": Color("ff9a5a"),
	"top": "shirt", "top_color": Color("7a3b46"), "loose": 0.016, "sleeve": 0.34, "sleeve_loose": 0.02, "legs_color": Color("3d3a3a"), "trouser": 0.64, "trouser_loose": 0.03, "boot": 0.30, "boot_loose": 0.010, "shoe_color": Color("2b2828"), "belt_color": Color("d8d2c2"), "pads": 1.0, "plate_color": Color("8b8578"), "plate_trim": Color("d8d2c2")}

class Body:
	var rig: RigBody3
	var trail: RigTrail
	var yaw: float = 0.0
	var gait: float = 0.0
	var clip: String = ""
	var step: int = 0
	var left: int = 0                ## steps that he still lies or staggers

var hero := Body.new()
var foes: Array[Body] = []
var sparks: Array[Node3D] = []
var hits: int = 0
var _goal: int = 0
var _blow: int = -1


func _init(world: Node3D) -> void:
	_make(world, hero, HERO, Vector3(0, 0, 5.0), true)
	for at: Vector3 in WAYS:
		var f := Body.new()
		_make(world, f, FOE, at, false)
		foes.append(f)
	for i in 10:
		var s := MeshInstance3D.new()
		if i == 0:
			var box := BoxMesh.new()
			box.size = Vector3.ONE * 0.07
			var hot := StandardMaterial3D.new()
			hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hot.albedo_color = Color("ffe2a0")
			box.material = hot
			s.mesh = box
		else:
			s.mesh = (sparks[0] as MeshInstance3D).mesh
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		world.add_child(s)
		sparks.append(s)


## Only the hero throws a real shadow: a body has 11,000 triangles and a shadow draws them once more. The foes get a dark spot under the feet.
func _make(world: Node3D, b: Body, look: Dictionary, at: Vector3, shadow: bool) -> void:
	b.rig = RigBody3.build(look)
	world.add_child(b.rig)
	b.rig.position = at
	b.rig.hold("sword")
	b.trail = RigTrail.make(b.rig, "tip")
	world.add_child(b.trail)
	if shadow:
		return
	for m: Node in b.rig.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spot := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(1.5, 1.5)
	disc.orientation = PlaneMesh.FACE_Y
	var dark := GradientTexture2D.new()
	dark.gradient = Gradient.new()
	dark.gradient.set_color(0, Color(0.08, 0.08, 0.16, 0.6))
	dark.gradient.set_color(1, Color(0.08, 0.08, 0.16, 0.0))
	dark.fill = GradientTexture2D.FILL_RADIAL
	dark.fill_from = Vector2(0.5, 0.5)
	dark.fill_to = Vector2(1.0, 0.5)
	var stuff := StandardMaterial3D.new()
	stuff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stuff.albedo_texture = dark
	disc.material = stuff
	spot.mesh = disc
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot.position.y = 0.03
	b.rig.add_child(spot)


func step() -> void:
	var foe: Body = foes[_goal]
	var way: Vector3 = foe.rig.position - hero.rig.position
	if _blow < 0:
		hero.yaw = lerp_angle(hero.yaw, atan2(-way.x, -way.z), 0.14)
		if way.length() > REACH:
			hero.rig.position += Vector3(-sin(hero.yaw), 0, -cos(hero.yaw)) * RUN / 60.0
			hero.gait = fposmod(hero.gait + RUN / 60.0 / RigClips.stride("run"), 1.0)
			_show(hero, "run", "loop", hero.gait)
		else:
			_blow = 0
			hero.step = 0
	else:
		_strike(foe, way.normalized())
	for f: Body in foes:
		_foe(f)
	for i in sparks.size():
		if sparks[i].visible:
			sparks[i].position += sparks[i].get_meta("way") as Vector3 / 60.0
			sparks[i].scale *= 0.90
			sparks[i].visible = sparks[i].scale.x > 0.1


## Three blows, one after the other; the third throws the foe down, and he goes on to the other one.
func _strike(foe: Body, way: Vector3) -> void:
	var t: int = hero.step
	var phase: String = "recovery"
	for p: String in ["startup", "active", "recovery"]:
		if t < int(STEPS[p]):
			phase = p
			break
		t -= int(STEPS[p])
	_show(hero, BLOWS[_blow], phase, minf(float(t) / float(STEPS[phase]), 1.0))
	if hero.step == int(STEPS.startup) + 1:
		hits += 1
		foe.clip = "knockdown" if _blow == 2 else "hit_high"
		foe.left = 110 if _blow == 2 else 22
		foe.step = 0
		foe.rig.flash(1.0)
		for i in sparks.size():
			sparks[i].visible = true
			sparks[i].scale = Vector3.ONE
			sparks[i].position = foe.rig.position + Vector3(0, 1.2, 0) - way * 0.3
			sparks[i].set_meta("way", Vector3(cos(i * 2.4) * 2.6, 1.0 + (i % 4), sin(i * 2.4) * 2.6))
	hero.step += 1
	if hero.step > int(STEPS.startup) + int(STEPS.active) + int(STEPS.recovery):
		hero.step = 0
		_blow += 1
		if _blow == BLOWS.size():
			_blow = -1
			_goal = 1 - _goal


func _foe(f: Body) -> void:
	var way: Vector3 = hero.rig.position - f.rig.position
	if f.left > 0:
		f.left -= 1
		f.step += 1
		f.rig.flash(maxf(1.0 - f.step * 0.15, 0.0))
		if f.clip == "knockdown" and f.left < 36:
			_show(f, "get_up", "recovery", 1.0 - f.left / 36.0)
		else:
			_show(f, f.clip, "stun", minf(f.step / (40.0 if f.clip == "knockdown" else 22.0), 1.0))
		return
	f.yaw = lerp_angle(f.yaw, atan2(-way.x, -way.z), 0.08)
	f.gait = fposmod(f.gait + 1.0 / 90.0, 1.0)
	_show(f, "guard_idle", "loop", f.gait)


func _show(b: Body, clip: String, phase: String, at: float) -> void:
	b.rig.rotation.y = b.yaw
	b.rig.pose(clip, phase, at)
	b.trail.lit = phase == "active"
	b.trail.step()
