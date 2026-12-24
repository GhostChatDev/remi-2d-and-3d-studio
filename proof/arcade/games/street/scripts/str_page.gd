class_name StrPage
extends Node2D
## One page of the game: a title, a list, a fight. StrGame keeps them in a pile; only the top one gets the buttons.

var game: StrGame
var age: int = 0
var covers: bool = true          # false = the page below stays visible


func open() -> void:
	pass


func step() -> void:
	pass


## In every step in which another page lies on top.
func beneath() -> void:
	pass


## The page above this one has gone.
func back_on_top() -> void:
	pass


func _draw() -> void:
	paint()


func paint() -> void:
	pass
