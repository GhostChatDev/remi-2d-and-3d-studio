class_name GameFoe
extends ActFoe
## The foe: numbers in GameData.FOE, rules in kit/action/act_foe.gd. Its picture is still the plain box of the kit.


static func make_at(place: Vector2) -> GameFoe:
	var f := GameFoe.new()
	f.setup(GameData.FOE.kind, (KINDS[GameData.FOE.kind] as Dictionary).merged(GameData.FOE, true))
	f.position = place
	return f
