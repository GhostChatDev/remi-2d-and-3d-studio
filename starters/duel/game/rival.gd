class_name GameRival
extends GameFoe
## The other one of the duel. As with the hero, the ring says what he does; how well he fights: GameBout.RIVAL.

var figure: GameFigure
var clock: int = 40                    # he does not breathe in time with the hero


static func enter() -> GameRival:
	var f := GameRival.new()
	f.setup(GameData.FOE.kind, (KINDS[GameData.FOE.kind] as Dictionary).merged(GameData.FOE, true))
	SprSkin.wear(f, SprSheet.open(GameData.PLACE.get_base_dir().path_join("foe")))       # it lies beside the pictures of the place
	SndLayers.listen(f, {"as": "foe", "foe_land_3": "thud_3 | cloth_big"})
	return f


func _physics_process(_delta: float) -> void:
	clock += int(ActStep.running())
	show_picture()


func state() -> Dictionary:
	return figure.state(clock) if figure != null else super()


func take(_hit: Dictionary) -> String:
	return "miss"
