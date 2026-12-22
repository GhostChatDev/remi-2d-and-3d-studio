class_name RunCamera
extends ActCamera
## The camera of a run-and-gun: it goes forward and never back, waits at a gate until the fight is won, and keeps both
## players inside. The heroes stay a bit left of the middle, because the danger comes from the right.

const LEAD: int = 138                  # px from the left side to the hero
const REAR: int = 20                   # px that the last player keeps to the left side
const PACE: int = 3                    # px a step at most, so a freed gate glides

var gate: int = 1 << 20                # the camera's x does not pass this
var heroes: Array[RunHero] = []


func start(at: Vector2i) -> void:
	corner = at
	_show()


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		corner = _next()
	_show()


func _next() -> Vector2i:
	var there := heroes.filter(func(h: RunHero) -> bool: return is_instance_valid(h) and h.st != "dead")
	if there.is_empty():
		return corner
	var front := -INF
	var rear := INF
	var high := 0.0
	for h: RunHero in there:
		front = maxf(front, h.position.x)
		rear = minf(rear, h.position.x)
		high = maxf(high, h.position.y)
	var area := _limits()
	var x := mini(int(front) - LEAD, int(rear) - REAR if there.size() > 1 else 1 << 20)
	x = mini(mini(x, gate), area.end.x - SIZE.x)
	return Vector2i(clampi(x, corner.x, corner.x + PACE), corner.y)
