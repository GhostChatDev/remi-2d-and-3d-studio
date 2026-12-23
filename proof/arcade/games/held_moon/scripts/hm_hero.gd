class_name HmHero
extends ActHero
## Terce, the winder: the hero "pixel480" in her drawn sheet, with feel and sound. She is hit, but nothing is ever taken from her.

var act: Dictionary = {}               # what she shows instead of what she does, in a scene: {"clip", "phase", "t"}


static func make() -> HmHero:
	var h := HmHero.new()
	h.feel = ActFeel.preset("pixel480")
	h.feel.lock("final")               # the twelfth blow is not hers to choose: the clock gives it (HmClock)
	h.god = true
	h.stands_on = "wet"
	h.add_to_group("look")
	SprSkin.wear(h, SprSheet.open("res://games/held_moon/art/hero"))
	FxFeel.wear(h, FxStyle.from({"signature": ["final"]}))
	SndLayers.listen(h)
	SndBand.listen(h)
	return h


func state() -> Dictionary:
	return super().merged(act, true)
