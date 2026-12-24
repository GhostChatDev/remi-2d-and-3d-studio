extends "res://night.gd"
## The street corner by night, alive. Everything that moves is in life.gd.
var life: Node3D = preload("life.gd").new()


func _ready() -> void:
	super()
	life.start()


func _cars() -> void: life.begin(self)
func _folk() -> void: pass
func _contact() -> void: pass
func _steam(at: Vector3, _n: int, big: float) -> void: life.drift.add_steam(at, big)


func _life() -> void:
	super()
	for o in find_children("*", "GPUParticles3D", false, false):
		o.queue_free()                                       # the leaves of CityDrift fall instead


func _camera() -> void:
	life.finish()
	cam = life.hero.camera
