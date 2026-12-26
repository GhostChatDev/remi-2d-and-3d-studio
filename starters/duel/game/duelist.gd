class_name GameDuelist
extends GameHero
## The hero of the duel: he looks and sounds like every hero, but where he stands and what he does the rules of the ring say (ring.gd, bout.gd).

var figure: GameFigure
var clock: int = 0


func _physics_process(_delta: float) -> void:
	clock += int(ActStep.running())
	show_picture()


func state() -> Dictionary:
	return figure.state(clock) if figure != null else super()


## Nothing but the ring can hurt him.
func take(_hit: Dictionary) -> String:
	return "miss"
