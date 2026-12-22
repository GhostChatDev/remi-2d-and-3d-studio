class_name GameHero
extends ActHero
## The hero: moves and fights by GameData (rules in kit/action). Its picture is still the plain box of the kit.


func _init() -> void:
	super()
	feel = GameData.feel()
	hp = feel.max_hp
