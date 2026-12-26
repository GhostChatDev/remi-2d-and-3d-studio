class_name GameDuelist
extends GameHero
## The hero of the duel: he looks and sounds like every hero, but where he stands and what he does the rules of the ring say (ring.gd, bout.gd).

var figure: GameFigure
var clock: int = 0


func _physics_process(_delta: float) -> void:
	clock += int(ActStep.running())
	show_picture()
	modulate = Color(1.0, 0.86, 0.45) if figure != null and figure.glows() and clock / 2 % 2 == 0 else Color.WHITE


func state() -> Dictionary:
	var s := figure.state(clock) if figure != null else super()
	if get("glad") == true and s.clip in ["idle", "win"] and shows("cheer"):      # in Remi Studio he can dance
		s.merge({"clip": "cheer", "phase": "loop", "t": round_at("cheer", clock, 100.0)}, true)
	return s


## Nothing but the ring can hurt him.
func take(_hit: Dictionary) -> String:
	return "miss"
