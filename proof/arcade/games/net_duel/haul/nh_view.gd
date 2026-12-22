class_name NhView
extends Node3D
## The camera of the haul.

var game: NhGame
var camera := Camera3D.new()
var sparks := NdSparks.new()
var yaw: float = 0.0


func _ready() -> void:
	add_child(camera)
	add_child(sparks)


func look(turn: float, _nod: float) -> void:
	yaw -= turn


func come_round(_w: NhWalker) -> void:
	pass


func show_step(_own: NhWalker) -> void:
	sparks.step(camera)
