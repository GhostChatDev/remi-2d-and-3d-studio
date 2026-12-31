class_name GameCharge
extends Node3D
## The charge: somebody carries it, or it lies there, or it is set and counts down. It beeps faster and faster.

var state: String = "carried"              # carried, lies, set, stopped, gone
var carrier: GameSoldier = null
var place := Vector3.ZERO
var left: float = 0.0
var _beep: float = 0.0
var _light := MeshInstance3D.new()
var _glow := OmniLight3D.new()


func _ready() -> void:
	var box := func(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
		var one := MeshInstance3D.new()
		one.mesh = BoxMesh.new()
		(one.mesh as BoxMesh).size = size
		one.position = at
		one.material_override = m
		add_child(one)
		return one
	var dark := GameFinish.of(Color("#2c3034"), "metal")
	box.call(Vector3(0.36, 0.13, 0.24), Vector3(0, 0.065, 0), GameFinish.of(Color("#7c6a44")))
	for x: float in [-0.12, 0.0, 0.12]:
		box.call(Vector3(0.035, 0.14, 0.25), Vector3(x, 0.066, 0), dark)
	box.call(Vector3(0.18, 0.03, 0.13), Vector3(0, 0.145, 0), dark)
	_light.mesh = SphereMesh.new()
	(_light.mesh as SphereMesh).radius = 0.022
	(_light.mesh as SphereMesh).height = 0.044
	_light.position = Vector3(0.05, 0.17, 0)
	_light.material_override = GameFinish.of(Color("#ff4a36"), "glow")
	add_child(_light)
	_glow.light_color = Color("#ff5a40")
	_glow.omni_range = 3.5
	_glow.light_energy = 0.0
	_glow.position.y = 0.4
	add_child(_glow)


func carried_by(who: GameSoldier) -> void:
	state = "carried"
	carrier = who
	who.charge = true
	visible = false


func dropped() -> void:
	place = Vector3(carrier.global_position.x, 0.0, carrier.global_position.z)
	carrier.charge = false
	carrier = null
	state = "lies"
	position = place
	visible = true


func set_down() -> void:
	dropped()
	state = "set"
	left = GameData.MATCH.fuse
	SndBox.play("loaded", place)


func _physics_process(delta: float) -> void:
	_glow.light_energy = maxf(_glow.light_energy - delta * 9.0, 0.0)
	_light.visible = state != "set" or _glow.light_energy > 0.2
	if state != "set":
		return
	left -= delta
	_beep -= delta
	if _beep <= 0.0:
		_beep = lerpf(0.13, 1.0, clampf(left / GameData.MATCH.fuse, 0.0, 1.0))
		_glow.light_energy = 1.6
		SndBox.play("beep", place, 0.0)
