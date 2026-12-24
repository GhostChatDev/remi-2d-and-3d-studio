class_name MapRide
extends RefCounted
## The flitters over the ditch. They hang over the water as husks with a light and bite nobody; when he comes with his rotor they fly into it, one after the other, from ahead and at the height where it turns.
##   ride = MapRide.over(stage, foes); ride.step()

signal burst(at: Vector2)

const FIRST: int = 16                    # steps from the beginning of the rotor to the first of them
const APART: int = 28
const AHEAD: float = 720.0               # px before him where one begins its way
const HIGH: float = 1.14                 # body heights over his feet: the middle of the rotor
const FAST: float = 17.0                 # px a step
const WAITS_OVER: Array[float] = [330.0, 450.0, 385.0]          # px over the water
const SPARKS: int = 7

var stage: MapStage
var husks: Array = []
var turns: int = 0                       # steps his rotor has turned
var bursts: int = 0
var _homes: Array[Vector2] = []


static func over(s: MapStage, foes: Array) -> MapRide:
	var r := MapRide.new()
	r.stage = s
	r.husks = foes
	for i in foes.size():
		var f: CmbFoe = foes[i]
		var x := f.position.x + (i / 2) * 170.0
		r._homes.append(Vector2(x, s.water_at(x) - WAITS_OVER[i % WAITS_OVER.size()]))
		f.hp = 1                               # a dry husk
		f.died.connect(r._cracks.unbind(1).bind(f))
		f.set("lane", r._homes[i])
	return r


func step() -> void:
	var remi := stage.remi
	var rides: bool = remi.st == "whirligig" and not stage.place.level.waters.is_empty()
	turns = turns + 1 if rides else 0
	var next := rides and turns >= FIRST and (turns - FIRST) % APART == 0
	for i in husks.size():
		if not is_instance_valid(husks[i]) or husks[i].st == "dead":
			continue
		var f: MapFoe = husks[i]
		if rides and (f.has_meta("comes") or next):
			if not f.has_meta("comes"):
				next = false                          # one at a time
			var way := signf(remi.vel.x) if absf(remi.vel.x) > 0.5 else float(remi.facing)
			var goal := remi.position + Vector2(0, -HIGH * MapStage.TALL)
			if not f.has_meta("comes"):
				f.set_meta("comes", true)
				f.place(Vector2(goal.x + way * AHEAD, goal.y - 30.0))
			f.lane = goal
			f.lane_fast = FAST
		else:
			f.remove_meta("comes")
			f.lane = _homes[i]
			f.lane_fast = 4.0


## A dry crack, a small spark, and bits of husk that the wind takes.
func _cracks(f: CmbFoe) -> void:
	if f.has_meta("cracked"):                # the rotor strikes what is broken once more
		return
	f.set_meta("cracked", true)
	bursts += 1
	MapSounds.play("husk", f.position, 0.10)
	MapHusk.bursts(stage, f.position - Vector2(0, f.size.y * 0.5))
	burst.emit(f.position)
