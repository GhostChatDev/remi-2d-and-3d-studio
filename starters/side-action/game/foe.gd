class_name GameFoe
extends ActFoe
## The foe. Numbers in GameData.FOE, rules in kit/action/act_foe.gd (st: sleep, move, warn, attack, recover, stun, fly, down, dead),
## looks like foe_body.gd baked into art/foe.


var _answer: String = ""               # how it takes the last blow: a picture of moves.gd


## The first blow jolts it, the second one of a row spins it, a heavy one folds it.
func take(hit: Dictionary) -> String:
	var weight := ActWeight.of(hit.get("weight", 1))
	_answer = "hit_fold" if weight >= ActWeight.HEAVY else "hit_spin" if weight == ActWeight.MID else ""
	return super(hit)


func state() -> Dictionary:
	var s := super()
	if st == "stun" and _answer != "" and shows(_answer):
		s.clip = _answer
	elif st == "dizzy" and t < 16:                                  # its blow was turned away: that throws it back first
		s.merge({"clip": picture_of("hit_mid"), "phase": "stun", "t": t / 16.0}, true)
	return s


static func make_at(place_: Vector2) -> GameFoe:
	var f := GameFoe.new()
	var small: Dictionary = KINDS[GameData.FOE.kind]
	f.setup(GameData.FOE.kind, small)
	f.scaled(GameData.feel().tall())                       # the kinds are written for small heroes: now for ours
	f.setup(f.kind, f.data.merged(GameData.FOE, true))     # and our own numbers in px of this picture
	SprSkin.wear(f, SprSheet.open("res://art/foe"))
	SndLayers.listen(f, {"as": "foe"})
	f.position = place_
	f.died.connect(func(_foe: ActFoe) -> void:
		ActStep.freeze(10)
		ActJuice.shake(0.5))
	return f
