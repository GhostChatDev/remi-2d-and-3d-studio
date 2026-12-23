class_name GameFoe
extends ActFoe
## The foe. Numbers in GameData.FOE, rules in kit/action/act_foe.gd (st: sleep, move, warn, attack, recover, stun, fly, down, dead),
## looks like foe_body.gd baked into art/foe.


static func make_at(place_: Vector2) -> GameFoe:
	var f := GameFoe.new()
	var small: Dictionary = KINDS[GameData.FOE.kind]
	f.setup(GameData.FOE.kind, small)
	f.scaled(GameData.feel().tall())                       # the kinds are written for small heroes: now for ours
	f.setup(f.kind, f.data.merged(GameData.FOE, true))     # and our own numbers in px of this picture
	SprSkin.wear(f, SprSheet.open("res://art/foe"))
	SndLayers.listen(f, {"as": "foe"})
	f.position = place_
	FxPieces.warm(SprSheet.open("res://art/foe").texture)
	f.moved.connect(func(what: String, how: Dictionary) -> void:
		if what == "die":
			FxPieces.shatter(f, how.at, how.push))     # beaten he flies apart into what he is made of
	f.died.connect(func(_foe: ActFoe) -> void:
		ActStep.freeze(10)
		ActJuice.shake(0.5))
	return f
