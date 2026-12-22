class_name CasFoe
extends ActFoe
## A foe of the castle: ActFoe with a second attack for close by, and the baked picture.


func setup(which: String, with: Dictionary) -> void:
	super(which, with)
	CasFoeView.dress(self, which)


func _choose() -> Dictionary:
	if data.has("near") and absf(target_feet().x - position.x) < 56.0:
		return data.near
	return data.pattern
