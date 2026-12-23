class_name GameHero
extends ActHero
## The hero. Moves and fights by GameData (rules: kit/action), looks like hero_body.gd baked into art/hero. Everything one sees and hears of it is one
## line each: skin, feel, sound, music. They listen to what the hero tells (signal moved) and never change a rule. A rule of your own goes in here.

var there: bool = false               # has reached the goal: nothing hurts any more


func _init() -> void:
	super()
	set_feel(GameData.feel())
	SprSkin.wear(self, SprSheet.open("res://art/hero"))
	FxFeel.wear(self, FxStyle.from(GameData.FEEL))         # light of the blade, sparks, dust, after-images, squash, camera
	SndLayers.listen(self)                                 # steps, jumps, blows, landings
	SndBand.listen(self)                                   # the music rises with the fight


func take(hit: Dictionary) -> String:
	return "miss" if there else super(hit)
