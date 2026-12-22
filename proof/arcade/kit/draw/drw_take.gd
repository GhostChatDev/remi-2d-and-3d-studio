class_name DrwTake
extends RefCounted
## A move played by a body: the stance of every step, and which steps get a picture of their own.
##   var take := DrwTake.of(body, move)
##   take.stances[8]      px from the feet, see DrwBody.stance
##   take.shown           the steps with a new picture: where the body has moved on far enough, always the first step and the contact;
##                        or as many as the move says ("pictures"), evenly

const BOW: float = 0.42            # how far a blade hangs back in a fast swing, of the degrees it turns in a step
const FAST: float = 24.0           # degrees a step from which it does
const WEIGHTS: Dictionary = {"pelvis": 1.0, "head": 1.0, "neck": 1.0, "hand_n": 0.9, "hand_f": 0.8, "foot_n": 0.9, "foot_f": 0.8, "tip": 0.35, "cloth": 0.45}
const MOVED: float = 2.0           # px for a body of 72 px: a new picture

var move: DrwMove
var stances: Array[Dictionary] = []
var shown: PackedInt32Array = []


static func of(body: DrwBody, move_: DrwMove, moved: float = MOVED) -> DrwTake:
	var take := DrwTake.new()
	take.move = move_
	for i in move_.length:
		take.stances.append(at(body, move_, i))
	var travel := move_.stride * body.leg_px() / move_.length
	DrwCloth.hang(body, take.stances, {"loop": move_.round_, "travel": travel})
	for i in move_.length:
		var last: Dictionary = take.stances[i - 1] if i > 0 or move_.round_ else take.stances[i]
		take.stances[i].flutter = clampf((last.neck.x - take.stances[i].neck.x) * -0.4 + (travel - take.stances[i].wind.x) * 0.25, 0.0, 3.0)
	if move_.pictures > 0:
		for i in move_.pictures:
			take.shown.append(roundi(float(i) * move_.length / move_.pictures))
	else:
		take._choose(moved * body.tall() / 72.0)
	return take


## The stance at a step, which may lie between two, without cloth.
static func at(body: DrwBody, move_: DrwMove, step: float) -> Dictionary:
	var pose := move_.pose(step)
	var s := body.stance(pose)
	var turned: float = pose.get("blade", 0.0) - move_.pose(step - 1.0).get("blade", 0.0)
	if not is_equal_approx(step, move_.contact) and absf(turned) > FAST and step >= 1.0:
		s.bow = clampf(turned * BOW, -62.0, 62.0)
		s.tip = body.tip(s)
		if s.tip.y > -1.0:                         # not into the floor
			s.bow = 0.0
			s.tip = body.tip(s)
	return s


## First and number of steps of each phase: phase -> [from, how many].
func spans() -> Dictionary:
	var out := {}
	var from := 0
	for phase: String in move.phases:
		out[phase] = [from, int(move.phases[phase])]
		from += int(move.phases[phase])
	return out


func _choose(moved: float) -> void:
	for span: Array in spans().values():
		var last: int = span[0]
		shown.append(last)
		for i in range(span[0] + 1, span[0] + span[1]):
			if _way(stances[last], stances[i]) >= moved:
				shown.append(i)
				last = i


static func _way(a: Dictionary, b: Dictionary) -> float:
	var most := 0.0
	for id: String in WEIGHTS:
		if a.has(id) and a[id] is Vector2:
			most = maxf(most, a[id].distance_to(b[id]) * WEIGHTS[id])
	for name: String in a.cloth:
		most = maxf(most, a.cloth[name][-1].distance_to(b.cloth[name][-1]) * WEIGHTS.cloth)
	return most
