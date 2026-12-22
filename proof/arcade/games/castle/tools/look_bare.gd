extends CasHeroView
## The warden's picture without the trace of his weapon; blow() draws that alone. For look_stage.gd.


func _trace(_h: ActBody, _a: ActAttack, _t: int) -> void:
	pass


func blow(h: ActBody, a: ActAttack, t: int) -> void:
	super._trace(h, a, t)
