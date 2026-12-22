class_name NhTalk
extends Node
## Calling and talking.

var game: NhGame
var voice := NetVoice.new()


func _ready() -> void:
	add_child(voice)


func call_out() -> void:
	pass


func step() -> void:
	pass
