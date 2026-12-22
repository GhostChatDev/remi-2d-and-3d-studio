class_name ActBox
extends Node
## A hurt box: who can be hit. strike() is the only way to hit in the whole kit, for blades, shots and touch alike.
##   var b := ActBox.make(self, ActBox.HERO, take); add_child(b)      func take(hit: Dictionary) -> String: return "hit"
## The answer of `taker`: "hit", "block", "parry" or "miss".

enum { HERO, FOE, NEUTRAL }

static var all: Array[ActBox] = []

var team: int = FOE
var body: ActBody = null
var taker: Callable = Callable()
var on: bool = true
var safe: int = 0                    # steps in which nothing can hurt it
var trim: Vector2i = Vector2i.ZERO   # px smaller than the body on each side
var part: Rect2i = Rect2i()          # with a size: this box instead, seen from the feet, facing right (a weak point)


static func make(of: ActBody, side: int, take: Callable, smaller: Vector2i = Vector2i.ZERO) -> ActBox:
	var b := ActBox.new()
	b.body = of
	b.team = side
	b.taker = take
	b.trim = smaller
	return b


func _init() -> void:
	process_physics_priority = -10


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func rect() -> Rect2i:
	if part.has_area():
		return ActAttack.turned(part, body.position, body.facing)
	var b := body.box()
	return Rect2i(b.position + trim, b.size - trim * 2)


func _physics_process(_delta: float) -> void:
	if safe > 0 and ActStep.running():
		safe -= 1


## Hits everyone of another team inside r who is not yet in `done` (one attack hits one target once; keep `done` for the whole attack).
## Stops the time and makes the sparks, unless the hit says "quiet" (small shots by the hundred). Returns [{"box": ActBox, "result": String}].
static func strike(from_team: int, r: Rect2i, hit: Dictionary, done: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not r.has_area():
		return out
	for b: ActBox in all.duplicate():
		if not is_instance_valid(b) or b.team == from_team or not b.on or b.safe > 0 or done.has(b.get_instance_id()):
			continue
		var there := b.rect()
		if not there.intersects(r):
			continue
		var result: String = b.taker.call(hit)
		if result == "miss":
			continue
		done[b.get_instance_id()] = true
		out.append({"box": b, "result": result})
		_feel(hit, result, Rect2(there.intersection(r)).get_center())
	return out


static func _feel(hit: Dictionary, result: String, at: Vector2) -> void:
	if hit.get("quiet", false):
		return
	var dir := Vector2(hit.get("dir", 1), -0.4)
	var weight := ActWeight.of(hit.get("weight", hit.get("strength", ActWeight.LIGHT)))
	var stop: int = hit.get("freeze", ActWeight.freeze(weight))
	match result:
		"hit":
			ActStep.freeze(stop)
			ActJuice.hit(at, weight, dir, hit.get("damage", 0))
			ActJuice.shake(hit.get("shake", 0.0))
		"block":
			ActStep.freeze(mini(stop, ActWeight.GUARDED))
			ActJuice.hit(at, 1, -dir, 0, Color("#9fd3ff"))
		"parry":
			ActStep.freeze(ActWeight.PARRIED)
			ActJuice.hit(at, 3, -dir, 0, Color("#fff3b0"))
			ActJuice.flash(0.35)
